import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/student_practical.dart';

class StudentPracticalService {
  StudentPracticalService({
    FirebaseFirestore? firestore,
    FirebaseAuth? firebaseAuth,
  })  : _firestore =
      firestore ?? FirebaseFirestore.instance,
        _firebaseAuth =
            firebaseAuth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _firebaseAuth;

  String get _currentStudentId {
    final user = _firebaseAuth.currentUser;

    if (user == null) {
      throw const StudentPracticalException(
        'You must be signed in to view your practicals.',
      );
    }

    return user.uid;
  }

  Stream<List<StudentPractical>> watchStudentPracticals() {
    return _firestore
        .collection('student_practicals')
        .where(
      'studentId',
      isEqualTo: _currentStudentId,
    )
        .snapshots()
        .map((snapshot) {
      final practicals = snapshot.docs
          .map(StudentPractical.fromFirestore)
          .toList();

      practicals.sort((first, second) {
        return first.practicalTitle
            .toLowerCase()
            .compareTo(
          second.practicalTitle.toLowerCase(),
        );
      });

      return practicals;
    });
  }

  Future<void> startPractical(
      StudentPractical practical,
      ) async {
    if (!practical.isPending) {
      return;
    }

    final reference = _firestore
        .collection('student_practicals')
        .doc(practical.id);

    await reference.update({
      'status': 'In Progress',
      'startedAt': DateTime.now().toIso8601String(),
    });

    await _writeActivityLog(
      practical: practical,
      action: 'started',
    );
  }

  Future<void> markPracticalComplete(
      StudentPractical practical,
      ) async {
    final batch = _firestore.batch();

    final studentPracticalReference = _firestore
        .collection('student_practicals')
        .doc(practical.id);

    batch.update(studentPracticalReference, {
      'status': 'Completed',
      'completedAt': DateTime.now().toIso8601String(),
    });

    if (practical.assignmentId.isNotEmpty) {
      final assignmentReference = _firestore
          .collection('assignments')
          .doc(practical.assignmentId);

      batch.update(assignmentReference, {
        'status': 'Completed',
      });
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
      'studentId': practical.studentId,
      'studentName': user?.displayName ?? '',
      'action': action,
      'practicalId': practical.practicalId,
      'practicalTitle': practical.practicalTitle,
      'subject': practical.subject,
      'timestamp': FieldValue.serverTimestamp(),
    });
  }
}

class StudentPracticalException implements Exception {
  const StudentPracticalException(this.message);

  final String message;

  @override
  String toString() => message;
}