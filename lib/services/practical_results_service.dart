import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../core/constants/practical_config.dart';
import '../models/practical_result.dart';

/// Saves and reads a student's VR practical results — the mobile twin of
/// the website's `practicalResultsService.ts` (its direct-Firestore path),
/// writing the SAME documents so a score earned on either platform shows
/// up on both, live:
///
///  * `students/{uid}/practicalResults/{practicalId}` — the BEST result
///    (it only ever goes up);
///  * `student_practicals` — status / marksObtained / completedAt, which
///    drives the dashboard, badges and the teacher's progress screens.
class PracticalResultsService {
  PracticalResultsService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  DocumentReference<Map<String, dynamic>> _resultReference(
      String uid,
      String practicalId,
      ) {
    return _firestore
        .collection('students')
        .doc(uid)
        .collection('practicalResults')
        .doc(practicalId);
  }

  /// Live saved result of the signed-in student (null = never attempted).
  Stream<SavedResult?> watchResult(String practicalId) {
    final user = _auth.currentUser;
    final cleanId = practicalId.trim();

    if (user == null || cleanId.isEmpty) {
      return Stream<SavedResult?>.value(null);
    }

    return _resultReference(user.uid, cleanId).snapshots().map((snapshot) {
      final data = snapshot.data();
      if (!snapshot.exists || data == null) return null;
      return SavedResult.fromMap(cleanId, data);
    });
  }

  /// Live saved results of ALL the signed-in student's practicals, keyed
  /// by practical id. This is the source of truth for marks: it lets the
  /// dashboard and lab lists show the right marks / completion even if the
  /// follow-up write to `student_practicals` was ever missed.
  Stream<Map<String, SavedResult>> watchAllResults() {
    final user = _auth.currentUser;

    if (user == null) {
      return Stream<Map<String, SavedResult>>.value(const {});
    }

    return _firestore
        .collection('students')
        .doc(user.uid)
        .collection('practicalResults')
        .snapshots()
        .map(
          (snapshot) => {
        for (final doc in snapshot.docs)
          doc.id: SavedResult.fromMap(doc.id, doc.data()),
      },
    );
  }

  /// Re-applies a saved result to the student's `student_practicals`
  /// documents (status / marks / completion) — used to repair a practical
  /// whose first sync didn't go through, so the website's dashboard is
  /// corrected as well.
  Future<void> repairFromResult(SavedResult saved) async {
    final user = _auth.currentUser;

    if (user == null) return;

    await _syncStudentPracticals(user, saved.practicalId, saved);
  }

  /// Website: `validateResult` — rejects anything Unity shouldn't send.
  void _validate(int tasks, PracticalResult r) {
    final valid = r.stars >= 0 &&
        r.stars <= tasks &&
        r.totalTasks == tasks &&
        r.score == r.stars * kPointsPerTask &&
        r.maxScore == tasks * kPointsPerTask &&
        r.completed == (r.stars == tasks);

    if (!valid) {
      throw const PracticalResultException(
        'Invalid result received from the practical.',
      );
    }
  }

  /// End Practical -> Quit. Completes only after the result is really
  /// saved. [unityUrl] is the VR scenario link (tells us which lab, and
  /// how many tasks it has).
  Future<SavedResult> submit({
    required String practicalId,
    required PracticalResult result,
    required String unityUrl,
  }) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw const PracticalResultException('Please sign in again.');
    }

    final config = getLabConfig(unityUrl);

    if (config == null || !config.scoring) {
      throw const PracticalResultException(
        'Scoring is not set up for this practical yet.',
      );
    }

    _validate(config.tasks, result);

    final reference = _resultReference(user.uid, practicalId);

    final saved = await _firestore.runTransaction<SavedResult>(
          (transaction) async {
        final snapshot = await transaction.get(reference);
        final previous = snapshot.data();

        final previousBest = previous?['bestScore'];
        final bestScore = math.max(
          previousBest is num ? previousBest.round() : 0,
          result.score,
        );
        final bestStars = bestScore ~/ kPointsPerTask;
        final completed =
            previous?['completed'] == true || bestStars == config.tasks;

        final data = SavedResult(
          practicalId: practicalId,
          bestScore: bestScore,
          bestStars: bestStars,
          totalTasks: config.tasks,
          maxScore: config.tasks * kPointsPerTask,
          completed: completed,
          lastSubmittedScore: result.score,
        );

        transaction.set(
          reference,
          {
            'practicalId': data.practicalId,
            'bestScore': data.bestScore,
            'bestStars': data.bestStars,
            'totalTasks': data.totalTasks,
            'maxScore': data.maxScore,
            'completed': data.completed,
            'lastSubmittedScore': data.lastSubmittedScore,
            'updatedAt': FieldValue.serverTimestamp(),
          },
          SetOptions(merge: true),
        );

        return data;
      },
    );

    // The dashboard's marks come from `student_practicals`, so this write
    // matters. One retry covers a brief network hiccup; if it still fails
    // the saved result is safe and the app repairs the record the next
    // time it sees the mismatch (see `PracticalRepository`).
    final synced = await _syncStudentPracticals(user, practicalId, saved);

    if (!synced) {
      await Future<void>.delayed(const Duration(milliseconds: 800));
      await _syncStudentPracticals(user, practicalId, saved);
    }

    return saved;
  }

  /// Keeps the dashboard, badges and the teacher's side in sync: the
  /// practical is "Completed" only when Unity's result says so (website:
  /// `syncStudentPracticals`). Failing here never loses the result itself.
  /// Returns false when a write failed.
  Future<bool> _syncStudentPracticals(
      User user,
      String practicalId,
      SavedResult saved,
      ) async {
    try {
      final snapshot = await _firestore
          .collection('student_practicals')
          .where('studentId', isEqualTo: user.uid)
          .where('practicalId', isEqualTo: practicalId)
          .get();

      for (final document in snapshot.docs) {
        final data = document.data();
        final alreadyDone = data['status'] == 'Completed';
        final newlyDone = saved.completed && !alreadyDone;

        await document.reference.update({
          'status': saved.completed || alreadyDone ? 'Completed' : 'In Progress',
          'marksObtained': saved.scorePercent,
          if (newlyDone) 'completedAt': FieldValue.serverTimestamp(),
        });

        if (newlyDone) {
          await _announceCompletion(user, document, data);
        }
      }

      return true;
    } catch (_) {
      // The saved result is already safe; the next result re-syncs.
      return false;
    }
  }

  /// First completion: mirror it on the teacher's assignment and in the
  /// activity feed (what the mobile app always did on completion).
  Future<void> _announceCompletion(
      User user,
      QueryDocumentSnapshot<Map<String, dynamic>> document,
      Map<String, dynamic> data,
      ) async {
    final assignmentId = data['assignmentId']?.toString().trim() ?? '';

    if (assignmentId.isNotEmpty) {
      try {
        await _firestore
            .collection('assignments')
            .doc(assignmentId)
            .update({'status': 'Completed'});
      } catch (_) {}
    }

    try {
      await _firestore.collection('activity_logs').add({
        'studentId': user.uid,
        'studentName': data['studentName']?.toString() ??
            user.displayName ??
            '',
        'action': 'completed',
        'practicalId': data['practicalId']?.toString() ?? '',
        'practicalTitle': data['practicalTitle']?.toString() ?? '',
        'subject': data['subject']?.toString() ?? '',
        'timestamp': FieldValue.serverTimestamp(),
      });
    } catch (_) {}
  }
}

class PracticalResultException implements Exception {
  const PracticalResultException(this.message);

  final String message;

  @override
  String toString() => message;
}
