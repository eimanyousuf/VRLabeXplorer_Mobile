import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/practical.dart';
import '../models/practical_content.dart';
import '../models/practical_result.dart';
import '../models/student_practical.dart';
import '../models/vr_scenario.dart';
import '../services/practical_results_service.dart';
import '../services/practical_translation_service.dart';

class PracticalRepository {
  PracticalRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? firebaseAuth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance,
        _resultsService = PracticalResultsService(
          firestore: firestore,
          auth: firebaseAuth,
        );

  final FirebaseFirestore _firestore;
  final FirebaseAuth _firebaseAuth;
  final PracticalResultsService _resultsService;

  /// Practicals already repaired in this app run (one attempt each).
  static final Set<String> _repairAttempted = <String>{};

  String get _currentUserId {
    final user = _firebaseAuth.currentUser;

    if (user == null) {
      throw const PracticalRepositoryException(
        'You must be signed in to access virtual labs.',
      );
    }

    return user.uid;
  }

  /// The student's practicals, live.
  ///
  /// Each practical's status and marks are reconciled with the student's
  /// saved VR result (`students/{uid}/practicalResults`) — the record both
  /// the website and this app write when a practical is solved. So the
  /// dashboard (completed count, average marks, badges) and the lab lists
  /// always agree with the practical page, even if the follow-up update of
  /// `student_practicals` was missed; a missed update is also written back
  /// so the website's dashboard is corrected too.
  Stream<List<StudentPractical>> watchAssignedPracticals() {
    final userId = _currentUserId;

    late final StreamController<List<StudentPractical>> controller;
    StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? practicalsSub;
    StreamSubscription<Map<String, SavedResult>>? resultsSub;

    List<StudentPractical>? practicals;
    var results = const <String, SavedResult>{};

    // The first list is held back until the saved results have arrived (or
    // failed / taken too long), so the dashboard never flashes a list
    // WITHOUT marks and then replaces it.
    var resultsReady = false;
    Timer? resultsTimeout;

    void emit() {
      final base = practicals;

      if (base == null || !resultsReady || controller.isClosed) return;

      controller.add([
        for (final p in base) _applyResult(p, results[p.practicalId]),
      ]);

      _repairStale(userId, base, results);
    }

    controller = StreamController<List<StudentPractical>>(
      onListen: () {
        practicalsSub = _firestore
            .collection('student_practicals')
            .where('studentId', isEqualTo: userId)
            .snapshots()
            .listen(
              (snapshot) {
            final list = snapshot.docs
                .map(StudentPractical.fromFirestore)
                .toList();

            list.sort(
                  (first, second) => first.practicalTitle
                  .toLowerCase()
                  .compareTo(second.practicalTitle.toLowerCase()),
            );

            practicals = list;
            emit();
          },
          onError: (Object error, StackTrace stack) {
            if (!controller.isClosed) controller.addError(error, stack);
          },
        );

        // The results are an enhancement: if they can't be read the list
        // simply shows what `student_practicals` holds.
        resultsSub = _resultsService.watchAllResults().listen(
              (value) {
            results = value;
            resultsReady = true;
            emit();
          },
          onError: (Object _) {
            resultsReady = true;
            emit();
          },
        );

        // Never wait for the results longer than a moment.
        resultsTimeout = Timer(const Duration(seconds: 3), () {
          resultsReady = true;
          emit();
        });
      },
      onCancel: () async {
        resultsTimeout?.cancel();
        await practicalsSub?.cancel();
        await resultsSub?.cancel();
      },
    );

    return controller.stream;
  }

  /// Website `syncStudentPracticals` semantics, applied on read: a saved
  /// result decides completion (permanent once Unity says so) and the
  /// marks are the BEST score as a percentage.
  StudentPractical _applyResult(StudentPractical p, SavedResult? r) {
    if (r == null || r.maxScore <= 0) return p;

    final completed = p.isCompleted || r.completed;

    return p.copyWith(
      status: completed
          ? 'Completed'
          : (p.isPending ? 'In Progress' : p.status),
      marksObtained: r.scorePercent,
    );
  }

  /// Writes the result back to `student_practicals` when the stored record
  /// disagrees with it (one attempt per practical per app run).
  void _repairStale(
      String userId,
      List<StudentPractical> base,
      Map<String, SavedResult> results,
      ) {
    for (final p in base) {
      final r = results[p.practicalId];

      if (r == null || r.maxScore <= 0) continue;

      final stale = (r.completed && !p.isCompleted) ||
          (!r.completed && p.isPending) ||
          p.marksObtained == null ||
          p.marksObtained!.round() != r.scorePercent;

      if (!stale) continue;

      final key = '$userId:${p.practicalId}:${r.bestScore}:${r.completed}';

      if (_repairAttempted.add(key)) {
        unawaited(_resultsService.repairFromResult(r));
      }
    }
  }

  /// Live copy of one of the student's `student_practicals` documents, so a
  /// screen shows status / marks changes the moment they happen — whether
  /// the student finished the practical on the website or in the app.
  Stream<StudentPractical?> watchStudentPractical(String studentPracticalId) {
    final cleanId = studentPracticalId.trim();

    if (cleanId.isEmpty) return Stream<StudentPractical?>.value(null);

    return _firestore
        .collection('student_practicals')
        .doc(cleanId)
        .snapshots()
        .map(
          (snapshot) => snapshot.exists
          ? StudentPractical.fromFirestore(snapshot)
          : null,
    );
  }

  Future<Practical?> getPractical(
      String practicalId,
      ) async {
    final cleanPracticalId = practicalId.trim();

    if (cleanPracticalId.isEmpty) {
      return null;
    }

    final document = await _firestore
        .collection('practicals')
        .doc(cleanPracticalId)
        .get();

    if (!document.exists) {
      return null;
    }

    return Practical.fromFirestore(document);
  }

  // Reads directly from the `practicals` collection — the SAME
  // document the website's admin/teacher "Practical Management" form
  // writes to, and the SAME one the website's own
  // StudentPracticalDetail.tsx reads via getPracticalWithUrdu(). There
  // is no separate "practical_content" collection on the backend; a
  // previous version of this method pointed at one that doesn't exist,
  // which is why every read here came back permission-denied (no
  // Firestore rule was ever written for a collection that was never
  // real) and the detail screen always looked empty.
  Future<PracticalContent?> getPracticalContent({
    required String practicalId,
    required String title,
  }) async {
    final cleanPracticalId = practicalId.trim();
    final cleanTitle = title.trim();

    if (cleanPracticalId.isNotEmpty) {
      final directDocument = await _firestore
          .collection('practicals')
          .doc(cleanPracticalId)
          .get();

      if (directDocument.exists) {
        return PracticalContent.fromMap(
          id: directDocument.id,
          data: directDocument.data() ?? {},
        );
      }
    }

    if (cleanTitle.isEmpty) {
      return null;
    }

    final titleQuery = await _firestore
        .collection('practicals')
        .where(
      'title',
      isEqualTo: cleanTitle,
    )
        .limit(1)
        .get();

    if (titleQuery.docs.isEmpty) {
      return null;
    }

    final document = titleQuery.docs.first;

    return PracticalContent.fromMap(
      id: document.id,
      data: document.data(),
    );
  }

  /// The practical's raw `practicals` document (English + any cached Urdu
  /// `*_ur` fields), found by id and falling back to the title — the same
  /// lookup [getPracticalContent] does. Null when there is no such
  /// practical.
  Future<PracticalDocument?> loadPracticalDocument({
    required String practicalId,
    required String title,
  }) async {
    final cleanPracticalId = practicalId.trim();
    final cleanTitle = title.trim();

    if (cleanPracticalId.isNotEmpty) {
      final document = await _firestore
          .collection('practicals')
          .doc(cleanPracticalId)
          .get();

      if (document.exists) {
        return PracticalDocument(
          id: document.id,
          data: document.data() ?? {},
        );
      }
    }

    if (cleanTitle.isEmpty) return null;

    final query = await _firestore
        .collection('practicals')
        .where('title', isEqualTo: cleanTitle)
        .limit(1)
        .get();

    if (query.docs.isEmpty) return null;

    return PracticalDocument(
      id: query.docs.first.id,
      data: query.docs.first.data(),
    );
  }

  /// Adds the Urdu `*_ur` fields to [document] (translating and caching
  /// them on first use) — website: `getPracticalWithUrdu`.
  Future<PracticalDocument> withUrdu(PracticalDocument document) async {
    final data = await PracticalTranslationService(firestore: _firestore)
        .ensureUrdu(document.id, document.data);

    return PracticalDocument(id: document.id, data: data);
  }

  /// Builds the content the detail screen shows, in English or Urdu.
  /// Urdu reads each field's `*_ur` twin and falls back to the English
  /// field when it isn't there yet — website: `mapPracticalDocToContent`.
  static PracticalContent contentFromDocument(
      PracticalDocument document, {
        required bool urdu,
      }) {
    final data = Map<String, dynamic>.from(document.data);

    if (urdu) {
      for (final field in PracticalTranslationService.translatableFields) {
        final translated = data['${field}_ur']?.toString().trim() ?? '';
        if (translated.isNotEmpty) data[field] = translated;
      }
    }

    return PracticalContent.fromMap(id: document.id, data: data);
  }

  Future<PracticalContent?> loadContent(
      StudentPractical practical,
      ) async {
    return getPracticalContent(
      practicalId: practical.practicalId,
      title: practical.practicalTitle,
    );
  }

  Future<VrScenario?> getVrScenario(
      StudentPractical practical,
      ) async {
    final cleanPracticalId = practical.practicalId.trim();

    if (cleanPracticalId.isEmpty) {
      return null;
    }

    final snapshot = await _firestore
        .collection('vr_scenarios')
        .where(
      'practicalId',
      isEqualTo: cleanPracticalId,
    )
        .limit(1)
        .get();

    if (snapshot.docs.isEmpty) {
      return null;
    }

    final scenario = VrScenario.fromFirestore(
      snapshot.docs.first,
    );

    if (!scenario.isActive) {
      return null;
    }

    return scenario;
  }

  Future<void> startPractical(
      StudentPractical practical,
      ) async {
    if (!practical.isPending) {
      return;
    }

    await _firestore
        .collection('student_practicals')
        .doc(practical.id)
        .update({
      'status': 'In Progress',
      'startedAt': FieldValue.serverTimestamp(),
    });

    await _writeActivityLog(
      practical: practical,
      action: 'started',
    );
  }

  Future<void> completePractical(
      StudentPractical practical,
      ) async {
    final batch = _firestore.batch();

    final studentPracticalReference = _firestore
        .collection('student_practicals')
        .doc(practical.id);

    batch.update(
      studentPracticalReference,
      {
        'status': 'Completed',
        'completedAt': FieldValue.serverTimestamp(),
      },
    );

    final cleanAssignmentId =
    practical.assignmentId.trim();

    if (cleanAssignmentId.isNotEmpty) {
      final assignmentReference = _firestore
          .collection('assignments')
          .doc(cleanAssignmentId);

      batch.update(
        assignmentReference,
        {
          'status': 'Completed',
        },
      );
    }

    await batch.commit();

    await _writeActivityLog(
      practical: practical,
      action: 'completed',
    );
  }

  /// Lets the student self-mark a practical as done directly from the
  /// practical detail screen — mirrors the website's "Mark as
  /// Completed" button exactly (`markPracticalComplete` /
  /// `completePractical` in firestoreService.ts). Deliberately writes
  /// `marksObtained: 0` because the real score always lives inside the
  /// Unity VR scenario itself; this path exists only so the teacher can
  /// see the practical is done even if the student marks it complete
  /// without going through the VR scenario. Kept separate from
  /// [completePractical] (used by the VR flow) so this never overwrites
  /// a real score written elsewhere.
  Future<void> markPracticalCompleteByStudent(
      StudentPractical practical,
      ) async {
    final batch = _firestore.batch();

    final studentPracticalReference = _firestore
        .collection('student_practicals')
        .doc(practical.id);

    batch.update(
      studentPracticalReference,
      {
        'status': 'Completed',
        'marksObtained': 0,
        'completedAt': FieldValue.serverTimestamp(),
      },
    );

    final cleanAssignmentId =
    practical.assignmentId.trim();

    if (cleanAssignmentId.isNotEmpty) {
      final assignmentReference = _firestore
          .collection('assignments')
          .doc(cleanAssignmentId);

      batch.update(
        assignmentReference,
        {
          'status': 'Completed',
        },
      );
    }

    await batch.commit();

    await _writeActivityLog(
      practical: practical,
      action: 'completed',
    );
  }

  Future<void> _writeActivityLog({
    required StudentPractical practical,
    required String action,
  }) async {
    final user = _firebaseAuth.currentUser;

    await _firestore.collection('activity_logs').add({
      'studentId': _currentUserId,
      'studentName': user?.displayName ?? '',
      'action': action,
      'practicalId': practical.practicalId,
      'practicalTitle': practical.practicalTitle,
      'subject': practical.subject,
      'timestamp': FieldValue.serverTimestamp(),
    });
  }
}

/// A raw `practicals` document.
class PracticalDocument {
  const PracticalDocument({required this.id, required this.data});

  final String id;
  final Map<String, dynamic> data;
}

class PracticalRepositoryException implements Exception {
  const PracticalRepositoryException(
      this.message,
      );

  final String message;

  @override
  String toString() {
    return message;
  }
}
