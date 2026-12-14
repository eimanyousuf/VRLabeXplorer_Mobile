import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/teacher_dashboard_data.dart';

/// Everything the Teacher Dashboard shows, computed in one go.
class TeacherDashboardSnapshot {
  const TeacherDashboardSnapshot({
    required this.data,
    required this.vrResults,
  });

  final TeacherDashboardData data;
  final List<TeacherVrResult> vrResults;
}

/// What the dashboard needs to know about the signed-in teacher.
class _TeacherScope {
  const _TeacherScope({this.organizationId, this.subjects = const []});

  final String? organizationId;

  /// Subject(s) the teacher teaches. Empty = the profile names none, so
  /// nothing is filtered by subject (same as the website).
  final List<String> subjects;

  bool get hasSubjectScope => subjects.isNotEmpty;
}

/// Firestore access for the Teacher Dashboard — the mobile equivalent of
/// the website's `TeacherDashboard.tsx` data loading, as a live stream:
/// whenever one of the teacher's assignments changes (e.g. a student
/// completes a practical) the dashboard recalculates automatically.
///
/// Same rules as the website:
///  * only students of THIS teacher's organization are counted;
///  * only practicals of the subject(s) THIS teacher teaches;
///  * VR results come from `vr_attempts` (real marks reported by Unity).
class TeacherDashboardRepository {
  TeacherDashboardRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  /// Student profiles already looked up (roll number + organization), so
  /// a refresh only fetches students it hasn't seen before.
  final Map<String, Map<String, dynamic>> _studentProfiles = {};
  final Set<String> _profileLookups = {};

  _TeacherScope? _scope;

  /// VR results from the previous load, shown immediately while the
  /// fresh ones are fetched.
  List<TeacherVrResult> _lastVrResults = const [];

  String get _teacherId {
    final user = _auth.currentUser;

    if (user == null) {
      throw StateError('You must be signed in as a teacher.');
    }

    return user.uid;
  }

  Stream<List<TeacherAssignment>> _watchAssignments() {
    return _firestore
        .collection('assignments')
        .where('teacherId', isEqualTo: _teacherId)
        .snapshots()
        .map(
          (snapshot) =>
          snapshot.docs.map(TeacherAssignment.fromFirestore).toList(),
    );
  }

  Stream<TeacherDashboardSnapshot> watchDashboard() async* {
    // Re-read the teacher's organization / subject on every (re)start so
    // a pull-to-refresh also picks up a changed profile.
    _scope = null;

    await for (final rawAssignments in _watchAssignments()) {
      final scope = await _loadTeacherScope();

      final studentIds = rawAssignments
          .map((a) => a.studentId)
          .where((id) => id.isNotEmpty)
          .toSet();

      await _loadStudentProfiles(studentIds);

      final assignments = _scopeAssignments(rawAssignments, scope);
      final rollNumbers = _rollNumbers();

      TeacherDashboardData buildData() {
        return TeacherDashboardData.fromAssignments(
          assignments,
          rollNumbers,
          chartSubjects:
          scope.hasSubjectScope ? scope.subjects : kTeacherSubjects,
        );
      }

      // Stats first: the numbers update the moment an assignment
      // changes, without waiting for the (slower) VR results query.
      yield TeacherDashboardSnapshot(
        data: buildData(),
        vrResults: _lastVrResults,
      );

      _lastVrResults = await _loadVrResults(assignments, scope, rollNumbers);

      yield TeacherDashboardSnapshot(
        data: buildData(),
        vrResults: _lastVrResults,
      );
    }
  }

  /// The teacher's organization and teaching subject(s), from their own
  /// `users/{uid}` profile. Non-critical: if it can't be read nothing is
  /// filtered, same as the website when the profile has no subject.
  Future<_TeacherScope> _loadTeacherScope() async {
    final cached = _scope;
    if (cached != null) return cached;

    try {
      final snapshot =
      await _firestore.collection('users').doc(_teacherId).get();
      final data = snapshot.data();

      final scope = _TeacherScope(
        organizationId: organizationOf(data),
        subjects: teacherSubjectsOf(data),
      );

      _scope = scope;
      return scope;
    } catch (_) {
      return const _TeacherScope();
    }
  }

  /// Website: keep only assignments of the teacher's organization, then
  /// only those of the subject(s) the teacher teaches.
  ///
  /// A student is excluded for organization only when both the teacher
  /// and the student have one and they differ.
  List<TeacherAssignment> _scopeAssignments(
      List<TeacherAssignment> assignments,
      _TeacherScope scope,
      ) {
    final teacherOrg = scope.organizationId;

    bool isSameOrg(String studentId) {
      if (teacherOrg == null) return true;
      final studentOrg = organizationOf(_studentProfiles[studentId]);
      return studentOrg == null || studentOrg == teacherOrg;
    }

    var result = assignments.where((a) => isSameOrg(a.studentId));

    if (scope.hasSubjectScope) {
      result = result.where((a) {
        final subject = canonTeacherSubject(a.subject);
        return subject != null && scope.subjects.contains(subject);
      });
    }

    return result.toList();
  }

  /// Roll number per student: the profile's `rollNumber`, else the
  /// first 8 characters of the id (website: `s.rollNumber || s.id.slice(0, 8)`).
  Map<String, String> _rollNumbers() {
    final rolls = <String, String>{};

    _studentProfiles.forEach((id, profile) {
      final roll = profile['rollNumber']?.toString().trim() ?? '';
      rolls[id] = roll.isNotEmpty ? roll : (id.length > 8 ? id.substring(0, 8) : id);
    });

    return rolls;
  }

  /// Student profiles live in `users/{uid}`. Only the teacher's own
  /// students are fetched (in chunks of 30, the Firestore `whereIn`
  /// limit). Non-critical: if this fails, rows fall back to a short
  /// student id and no organization filtering is applied.
  Future<void> _loadStudentProfiles(Set<String> studentIds) async {
    final pending =
    studentIds.where((id) => !_profileLookups.contains(id)).toList();

    for (var i = 0; i < pending.length; i += 30) {
      final chunk = pending.sublist(i, math.min(i + 30, pending.length));

      try {
        final snapshot = await _firestore
            .collection('users')
            .where(FieldPath.documentId, whereIn: chunk)
            .get();

        _profileLookups.addAll(chunk);

        for (final document in snapshot.docs) {
          _studentProfiles[document.id] = document.data();
        }
      } catch (_) {
        // Non-critical — try again on the next refresh.
      }
    }
  }

  /// VR results come from `vr_attempts` — the real marks Unity reported
  /// for this teacher's students (website: `getVRAttemptsForStudents`).
  /// Non-critical too: if this fails the rest of the dashboard still
  /// loads and the VR Results tab simply shows its empty state.
  Future<List<TeacherVrResult>> _loadVrResults(
      List<TeacherAssignment> assignments,
      _TeacherScope scope,
      Map<String, String> rollNumbers,
      ) async {
    try {
      final studentIds = assignments
          .map((a) => a.studentId)
          .where((id) => id.isNotEmpty)
          .toSet()
          .toList();

      if (studentIds.isEmpty) return const [];

      final studentNames = <String, String>{};

      // Which subjects has THIS teacher assigned to each student?
      final assignedSubjects = <String, Set<String>>{};

      for (final assignment in assignments) {
        final name = assignment.studentName.trim();
        if (assignment.studentId.isNotEmpty && name.isNotEmpty) {
          studentNames.putIfAbsent(assignment.studentId, () => name);
        }

        final subject = canonTeacherSubject(assignment.subject) ??
            assignment.subject.trim();
        assignedSubjects
            .putIfAbsent(assignment.studentId, () => <String>{})
            .add(subject);
      }

      // Firestore `whereIn` takes a limited number of values, so query
      // in chunks of 10 (same as the website).
      final documents = <QueryDocumentSnapshot<Map<String, dynamic>>>[];

      for (var i = 0; i < studentIds.length; i += 10) {
        final chunk =
        studentIds.sublist(i, math.min(i + 10, studentIds.length));

        final snapshot = await _firestore
            .collection('vr_attempts')
            .where('studentId', whereIn: chunk)
            .get();

        documents.addAll(snapshot.docs);
      }

      final results = <TeacherVrResult>[];

      for (final document in documents) {
        final data = document.data();

        // Only this teacher's VR practicals: of the teacher's own
        // subject(s), and of a subject this teacher assigned to the
        // student.
        final subject = subjectFromLabTitle(data['labTitle']?.toString());

        if (scope.hasSubjectScope &&
            subject != null &&
            !scope.subjects.contains(subject)) {
          continue;
        }

        if (subject != null) {
          final studentId = data['studentId']?.toString() ?? '';
          if (!(assignedSubjects[studentId]?.contains(subject) ?? false)) {
            continue;
          }
        }

        final result = TeacherVrResult.tryParse(
          document.id,
          data,
          studentNames: studentNames,
          rollNumbers: rollNumbers,
        );

        if (result != null) {
          results.add(result);
        }
      }

      return TeacherVrResult.bestAttempts(results);
    } catch (_) {
      return const [];
    }
  }
}
