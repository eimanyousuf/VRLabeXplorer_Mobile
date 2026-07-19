import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/practical.dart';
import '../models/practical_content.dart';
import '../models/student_practical.dart';
import '../models/vr_scenario.dart';

class PracticalRepository {
  PracticalRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? firebaseAuth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _firebaseAuth;

  String get _currentUserId {
    final user = _firebaseAuth.currentUser;

    if (user == null) {
      throw const PracticalRepositoryException(
        'You must be signed in to access virtual labs.',
      );
    }

    return user.uid;
  }

  Stream<List<StudentPractical>> watchAssignedPracticals() {
    return _firestore
        .collection('student_practicals')
        .where(
      'studentId',
      isEqualTo: _currentUserId,
    )
        .snapshots()
        .map((snapshot) {
      final practicals = snapshot.docs
          .map(StudentPractical.fromFirestore)
          .toList();

      practicals.sort(
            (first, second) => first.practicalTitle
            .toLowerCase()
            .compareTo(
          second.practicalTitle.toLowerCase(),
        ),
      );

      return practicals;
    });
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

  Future<PracticalContent?> getPracticalContent({
    required String practicalId,
    required String title,
  }) async {
    final cleanPracticalId = practicalId.trim();
    final cleanTitle = title.trim();

    if (cleanPracticalId.isNotEmpty) {
      final directDocument = await _firestore
          .collection('practical_content')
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
        .collection('practical_content')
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