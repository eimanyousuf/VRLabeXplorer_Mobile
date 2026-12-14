import 'dart:async';
import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/teacher_dashboard_data.dart' show teacherSubjectsOf;
import '../models/teacher_progress_data.dart';

/// Live Firestore access for the Teacher "Track Progress" screen — the
/// mobile equivalent of the website's `TeacherTrackProgress.tsx` data
/// loading, but real-time: whenever an assignment, a Unity practical
/// result, an activity log, a quiz or a quiz attempt changes, a freshly
/// calculated [TeacherProgressState] is emitted.
///
/// Same rules as the website: only the teacher's own `assignments`, and
/// only the subject(s) named in the teacher's profile.
class TeacherProgressRepository {
  TeacherProgressRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  /// Starts a fresh live session. Cancelling the stream's subscription
  /// tears down every Firestore listener it opened.
  Stream<TeacherProgressState> watch() {
    return _ProgressSession(_firestore, _auth).stream;
  }
}

/// Firestore `whereIn` accepts at most 30 values.
const int _kWhereInLimit = 30;

class _ProgressSession {
  _ProgressSession(this._db, this._auth) {
    _controller = StreamController<TeacherProgressState>(
      onListen: _start,
      onCancel: _stop,
    );
  }

  final FirebaseFirestore _db;
  final FirebaseAuth _auth;

  late final StreamController<TeacherProgressState> _controller;

  Stream<TeacherProgressState> get stream => _controller.stream;

  bool _stopped = false;
  bool _forceReady = false;

  Timer? _emitTimer;
  Timer? _readyTimer;

  // ---------- teacher ----------
  List<String> _subjects = const [];
  bool _scopeReady = false;

  // ---------- assignments / students ----------
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _assignSub;
  List<ProgressAssignment> _assignments = const [];
  bool _assignmentsLoaded = false;

  final Map<String, ProgressStudentProfile> _profiles = {};
  final Set<String> _profileDone = {};
  final Set<String> _profileInFlight = {};

  // ---------- Unity results (one live listener per student) ----------
  final Map<String, StreamSubscription<QuerySnapshot<Map<String, dynamic>>>>
  _unitySubs = {};
  final Map<String, Map<String, ProgressUnityResult>> _unity = {};
  final Set<String> _unityReady = {};

  // ---------- activity logs (chunks of 30 students) ----------
  final Map<String, StreamSubscription<QuerySnapshot<Map<String, dynamic>>>>
  _logSubs = {};
  final Map<String, List<ProgressActivityLog>> _logChunks = {};
  final Set<String> _logReady = {};

  // ---------- quizzes ----------
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _quizSub;
  List<ProgressQuiz> _quizzes = const [];
  bool _quizzesLoaded = false;

  final Map<String, StreamSubscription<QuerySnapshot<Map<String, dynamic>>>>
  _attemptSubs = {};
  final Map<String, List<ProgressQuizAttempt>> _attemptChunks = {};
  final Set<String> _attemptReady = {};

  // ============================================================
  // LIFECYCLE
  // ============================================================

  Future<void> _start() async {
    final user = _auth.currentUser;

    if (user == null) {
      _controller.addError(StateError('You must be signed in as a teacher.'));
      return;
    }

    // Never leave the screen on a spinner if one source is slow or denied.
    _readyTimer = Timer(const Duration(seconds: 10), () {
      _forceReady = true;
      _emitNow();
    });

    // 1. The teacher's own subject(s) — everything is limited to them.
    try {
      final snapshot = await _db.collection('users').doc(user.uid).get();
      _subjects = teacherSubjectsOf(snapshot.data());
    } catch (_) {
      // Non-critical: no subject means no subject filter (as on the web).
    }

    if (_stopped) return;
    _scopeReady = true;

    // 2. Live assignments of this teacher.
    _assignSub = _db
        .collection('assignments')
        .where('teacherId', isEqualTo: user.uid)
        .snapshots()
        .listen(
      _onAssignments,
      onError: (Object error, StackTrace stack) {
        if (!_controller.isClosed) _controller.addError(error, stack);
      },
    );

    // 3. Live quizzes of this teacher.
    _quizSub = _db
        .collection('quizzes')
        .where('teacherId', isEqualTo: user.uid)
        .snapshots()
        .listen(
      _onQuizzes,
      onError: (Object _) {
        _quizzes = const [];
        _quizzesLoaded = true;
        _scheduleEmit();
      },
    );
  }

  Future<void> _stop() async {
    _stopped = true;
    _emitTimer?.cancel();
    _readyTimer?.cancel();

    await _assignSub?.cancel();
    await _quizSub?.cancel();

    for (final sub in [
      ..._unitySubs.values,
      ..._logSubs.values,
      ..._attemptSubs.values,
    ]) {
      await sub.cancel();
    }

    _unitySubs.clear();
    _logSubs.clear();
    _attemptSubs.clear();
  }

  // ============================================================
  // ASSIGNMENTS -> students, Unity results, activity logs
  // ============================================================

  void _onAssignments(QuerySnapshot<Map<String, dynamic>> snapshot) {
    _assignments = snapshot.docs.map(ProgressAssignment.fromDoc).toList();
    _assignmentsLoaded = true;

    _syncDependents();
    _scheduleEmit();
  }

  Set<String> get _scopedStudentIds => {
    for (final a in _assignments)
      if (a.studentId.isNotEmpty && progressInScope(_subjects, a.subject))
        a.studentId,
  };

  Set<String> get _allStudentIds => {
    for (final a in _assignments)
      if (a.studentId.isNotEmpty) a.studentId,
  };

  void _syncDependents() {
    final scopedIds = _scopedStudentIds;
    final allIds = _allStudentIds;

    _fetchProfiles(allIds);
    _syncUnity(scopedIds);
    _syncLogs(allIds);
  }

  // ---------- student profiles (users/{id}), read once ----------

  void _fetchProfiles(Set<String> ids) {
    final missing = ids
        .where((id) => !_profileDone.contains(id) && !_profileInFlight.contains(id))
        .toList();

    for (var i = 0; i < missing.length; i += _kWhereInLimit) {
      final chunk = missing.sublist(
        i,
        math.min(i + _kWhereInLimit, missing.length),
      );

      _profileInFlight.addAll(chunk);

      _db
          .collection('users')
          .where(FieldPath.documentId, whereIn: chunk)
          .get()
          .then((snapshot) {
        for (final doc in snapshot.docs) {
          _profiles[doc.id] = ProgressStudentProfile.fromDoc(doc);
        }
      }).catchError((Object _) {
        // Non-critical — those students simply won't be listed.
      }).whenComplete(() {
        _profileInFlight.removeAll(chunk);
        _profileDone.addAll(chunk);
        _scheduleEmit();
      });
    }
  }

  // ---------- Unity results: students/{id}/practicalResults ----------

  void _syncUnity(Set<String> scopedIds) {
    for (final id in _unitySubs.keys.toList()) {
      if (scopedIds.contains(id)) continue;
      _unitySubs.remove(id)?.cancel();
      _unity.remove(id);
      _unityReady.remove(id);
    }

    for (final id in scopedIds) {
      if (_unitySubs.containsKey(id)) continue;

      _unitySubs[id] = _db
          .collection('students')
          .doc(id)
          .collection('practicalResults')
          .snapshots()
          .listen(
            (snapshot) {
          _unity[id] = {
            for (final doc in snapshot.docs)
              doc.id: ProgressUnityResult.fromMap(doc.data()),
          };
          _unityReady.add(id);
          _scheduleEmit();
        },
        // Website: if the read fails, treat the student as having no
        // Unity results.
        onError: (Object _) {
          _unity[id] = const {};
          _unityReady.add(id);
          _scheduleEmit();
        },
      );
    }
  }

  // ---------- activity logs ----------

  void _syncLogs(Set<String> allIds) {
    final sorted = allIds.toList()..sort();

    final wanted = <String, List<String>>{};
    for (var i = 0; i < sorted.length; i += _kWhereInLimit) {
      final chunk = sorted.sublist(
        i,
        math.min(i + _kWhereInLimit, sorted.length),
      );
      wanted[chunk.join(',')] = chunk;
    }

    for (final key in _logSubs.keys.toList()) {
      if (wanted.containsKey(key)) continue;
      _logSubs.remove(key)?.cancel();
      _logChunks.remove(key);
      _logReady.remove(key);
    }

    wanted.forEach((key, chunk) {
      if (_logSubs.containsKey(key)) return;

      _logSubs[key] = _db
          .collection('activity_logs')
          .where('studentId', whereIn: chunk)
          .snapshots()
          .listen(
            (snapshot) {
          _logChunks[key] =
              snapshot.docs.map(ProgressActivityLog.fromDoc).toList();
          _logReady.add(key);
          _scheduleEmit();
        },
        onError: (Object _) {
          _logChunks[key] = const [];
          _logReady.add(key);
          _scheduleEmit();
        },
      );
    });
  }

  // ============================================================
  // QUIZZES -> attempts
  // ============================================================

  void _onQuizzes(QuerySnapshot<Map<String, dynamic>> snapshot) {
    _quizzes = snapshot.docs.map(ProgressQuiz.fromDoc).toList();
    _quizzesLoaded = true;

    _syncAttempts();
    _scheduleEmit();
  }

  void _syncAttempts() {
    final ids = _quizzes
        .where((q) => progressInScope(_subjects, q.subject))
        .map((q) => q.id)
        .toList()
      ..sort();

    final wanted = <String, List<String>>{};
    for (var i = 0; i < ids.length; i += _kWhereInLimit) {
      final chunk = ids.sublist(i, math.min(i + _kWhereInLimit, ids.length));
      wanted[chunk.join(',')] = chunk;
    }

    for (final key in _attemptSubs.keys.toList()) {
      if (wanted.containsKey(key)) continue;
      _attemptSubs.remove(key)?.cancel();
      _attemptChunks.remove(key);
      _attemptReady.remove(key);
    }

    wanted.forEach((key, chunk) {
      if (_attemptSubs.containsKey(key)) return;

      _attemptSubs[key] = _db
          .collection('student_quizzes')
          .where('quizId', whereIn: chunk)
          .snapshots()
          .listen(
            (snapshot) {
          _attemptChunks[key] =
              snapshot.docs.map(ProgressQuizAttempt.fromDoc).toList();
          _attemptReady.add(key);
          _scheduleEmit();
        },
        onError: (Object _) {
          _attemptChunks[key] = const [];
          _attemptReady.add(key);
          _scheduleEmit();
        },
      );
    });
  }

  // ============================================================
  // EMIT
  // ============================================================

  /// Several listeners often fire together; calculate once.
  void _scheduleEmit() {
    if (_stopped) return;
    _emitTimer?.cancel();
    _emitTimer = Timer(const Duration(milliseconds: 80), _emitNow);
  }

  void _emitNow() {
    if (_stopped || _controller.isClosed) return;

    final scopedIds = _scopedStudentIds;
    final allIds = _allStudentIds;

    final profilesReady = allIds.every(_profileDone.contains);
    final unityReady = scopedIds.every(_unityReady.contains);

    final isLoading = !_scopeReady ||
        !_assignmentsLoaded ||
        (!_forceReady && (!profilesReady || !unityReady));

    final isActivityLoading = !_assignmentsLoaded ||
        (!_forceReady && !_logSubs.keys.every(_logReady.contains));

    final isQuizLoading = !_quizzesLoaded ||
        (!_forceReady && !_attemptSubs.keys.every(_attemptReady.contains));

    final attemptsByQuiz = <String, List<ProgressQuizAttempt>>{};
    for (final attempt in _attemptChunks.values.expand((list) => list)) {
      attemptsByQuiz.putIfAbsent(attempt.quizId, () => []).add(attempt);
    }

    final data = TeacherProgressData.build(
      subjects: _subjects,
      assignments: _assignments,
      profiles: _profiles,
      unityByStudent: _unity,
      quizzes: _quizzes,
      attemptsByQuiz: attemptsByQuiz,
      logs: _logChunks.values.expand((list) => list).toList(),
    );

    _controller.add(
      TeacherProgressState(
        data: data,
        isLoading: isLoading,
        isQuizLoading: isQuizLoading,
        isActivityLoading: isActivityLoading,
      ),
    );
  }
}
