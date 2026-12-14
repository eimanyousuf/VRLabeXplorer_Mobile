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

  static const String _studentPracticalsCollection =
      'student_practicals';

  static const String _assignmentsCollection =
      'assignments';

  static const String _activityLogsCollection =
      'activity_logs';

  String get _currentStudentId {
    final user = _firebaseAuth.currentUser;

    if (user == null) {
      throw const StudentPracticalException(
        'You must be signed in to view your practicals.',
      );
    }

    return user.uid;
  }

  Stream<List<StudentPractical>>
  watchStudentPracticals() {
    return _firestore
        .collection(_studentPracticalsCollection)
        .where(
      'studentId',
      isEqualTo: _currentStudentId,
    )
        .snapshots()
        .map((snapshot) {
      final practicals = snapshot.docs
          .map(StudentPractical.fromFirestore)
          .toList();

      practicals.sort(
            (first, second) =>
            first.practicalTitle
                .toLowerCase()
                .compareTo(
              second.practicalTitle
                  .toLowerCase(),
            ),
      );

      return practicals;
    });
  }

  Future<List<StudentPractical>>
  getStudentPracticals() async {
    final snapshot = await _firestore
        .collection(_studentPracticalsCollection)
        .where(
      'studentId',
      isEqualTo: _currentStudentId,
    )
        .get();

    final practicals = snapshot.docs
        .map(StudentPractical.fromFirestore)
        .toList();

    practicals.sort(
          (first, second) =>
          first.practicalTitle
              .toLowerCase()
              .compareTo(
            second.practicalTitle
                .toLowerCase(),
          ),
    );

    return practicals;
  }

  Future<void> startPractical(
      StudentPractical practical,
      ) async {
    if (!practical.isPending) {
      return;
    }

    _validatePracticalOwnership(practical);

    final studentPracticalReference =
    _firestore
        .collection(
      _studentPracticalsCollection,
    )
        .doc(practical.id);

    final activityLogReference = _firestore
        .collection(_activityLogsCollection)
        .doc();

    final batch = _firestore.batch();

    batch.update(
      studentPracticalReference,
      {
        'status': 'In Progress',
        'startedAt':
        FieldValue.serverTimestamp(),
        'updatedAt':
        FieldValue.serverTimestamp(),
      },
    );

    batch.set(
      activityLogReference,
      _buildActivityLogData(
        practical: practical,
        action: 'started',
      ),
    );

    await batch.commit();
  }

  Future<void> markPracticalComplete(
      StudentPractical practical,
      ) async {
    if (practical.isCompleted) {
      return;
    }

    _validatePracticalOwnership(practical);

    final studentPracticalReference =
    _firestore
        .collection(
      _studentPracticalsCollection,
    )
        .doc(practical.id);

    final activityLogReference = _firestore
        .collection(_activityLogsCollection)
        .doc();

    final batch = _firestore.batch();

    batch.update(
      studentPracticalReference,
      {
        'status': 'Completed',
        'completedAt':
        FieldValue.serverTimestamp(),
        'updatedAt':
        FieldValue.serverTimestamp(),
      },
    );

    if (practical.assignmentId
        .trim()
        .isNotEmpty) {
      final assignmentReference = _firestore
          .collection(_assignmentsCollection)
          .doc(practical.assignmentId);

      batch.update(
        assignmentReference,
        {
          'status': 'Completed',
          'updatedAt':
          FieldValue.serverTimestamp(),
        },
      );
    }

    batch.set(
      activityLogReference,
      _buildActivityLogData(
        practical: practical,
        action: 'completed',
      ),
    );

    await batch.commit();
  }

  Future<void> recordPracticalOpened(
      StudentPractical practical,
      ) async {
    _validatePracticalOwnership(practical);

    await _firestore
        .collection(_activityLogsCollection)
        .add(
      _buildActivityLogData(
        practical: practical,
        action: 'opened',
      ),
    );
  }

  Future<void> recordPracticalResumed(
      StudentPractical practical,
      ) async {
    _validatePracticalOwnership(practical);

    await _firestore
        .collection(_activityLogsCollection)
        .add(
      _buildActivityLogData(
        practical: practical,
        action: 'resumed',
      ),
    );
  }

  void _validatePracticalOwnership(
      StudentPractical practical,
      ) {
    final currentStudentId =
        _currentStudentId;

    if (practical.studentId
        .trim()
        .isNotEmpty &&
        practical.studentId !=
            currentStudentId) {
      throw const StudentPracticalException(
        'You are not allowed to update this practical.',
      );
    }
  }

  Map<String, dynamic> _buildActivityLogData({
    required StudentPractical practical,
    required String action,
  }) {
    final user = _firebaseAuth.currentUser;

    return {
      'studentId': _currentStudentId,
      'studentName':
      user?.displayName?.trim() ?? '',
      'studentEmail':
      user?.email?.trim() ?? '',
      'action': action,
      'practicalId':
      practical.practicalId,
      'studentPracticalId':
      practical.id,
      'assignmentId':
      practical.assignmentId,
      'practicalTitle':
      practical.practicalTitle,
      'subject': practical.subject,
      'timestamp':
      FieldValue.serverTimestamp(),
    };
  }
}

class StudentPracticalException
    implements Exception {
  const StudentPracticalException(
      this.message,
      );

  final String message;

  @override
  String toString() => message;
}