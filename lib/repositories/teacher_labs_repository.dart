import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../core/constants/app_urls.dart';
import '../models/teacher_dashboard_data.dart';
import '../models/teacher_practical_detail.dart';

/// One practical the teacher has assigned to students — the card data
/// for the Virtual Labs "Teacher View" screen.
class TeacherAssignedPractical {
  const TeacherAssignedPractical({
    required this.practicalId,
    required this.title,
    required this.subject,
  });

  final String practicalId;
  final String title;
  final String subject;
}

/// Firestore access for the teacher's Virtual Labs screens — the mobile
/// equivalent of `getTeacherAssignments()` in the website's
/// `TeacherBiologyLab.tsx` (as a live stream, so a newly assigned
/// practical appears without reopening the screen), plus the practical
/// detail / VR scenario lookups from `TeacherPracticalDetail.tsx`.
class TeacherLabsRepository {
  TeacherLabsRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  /// The teacher's assigned practicals for [subject] only (matched
  /// case-insensitively, so other subjects never show up), one entry per
  /// practical no matter how many students it was assigned to.
  Stream<List<TeacherAssignedPractical>> watchAssignedPracticals({
    required String subject,
  }) {
    final user = _auth.currentUser;

    if (user == null) {
      return Stream<List<TeacherAssignedPractical>>.error(
        StateError('You must be signed in as a teacher.'),
      );
    }

    final wanted = subject.trim().toLowerCase();

    return _firestore
        .collection('assignments')
        .where('teacherId', isEqualTo: user.uid)
        .snapshots()
        .map((snapshot) {
      final seen = <String>{};
      final practicals = <TeacherAssignedPractical>[];

      for (final document in snapshot.docs) {
        final data = document.data();

        final assignmentSubject =
        (data['subject']?.toString() ?? '').trim().toLowerCase();

        if (assignmentSubject != wanted) {
          continue;
        }

        final practicalId = data['practicalId']?.toString() ?? '';

        if (practicalId.isEmpty || !seen.add(practicalId)) {
          continue;
        }

        final title = (data['practicalTitle']?.toString() ?? '').trim();

        practicals.add(
          TeacherAssignedPractical(
            practicalId: practicalId,
            title: title.isEmpty ? practicalId : title,
            subject: subject,
          ),
        );
      }

      return practicals;
    });
  }

  /// The subject(s) this teacher teaches, from their own `users/{uid}`
  /// profile (the website's `getCurrentUserProfile().subject`). Empty when
  /// the profile names none. The Virtual Labs hub uses it to show only the
  /// teacher's own lab.
  Future<List<String>> loadTeacherSubjects() async {
    final user = _auth.currentUser;

    if (user == null) {
      throw StateError('You must be signed in as a teacher.');
    }

    final snapshot =
    await _firestore.collection('users').doc(user.uid).get();

    return teacherSubjectsOf(snapshot.data());
  }

  /// The practical's own document (title, subject, aim, apparatus,
  /// procedure …) — the website's `getPracticalDetailsById()` /
  /// `getPracticalWithUrdu()`. Returns null if it doesn't exist.
  Future<TeacherPracticalDetail?> loadPracticalDetail(
      String practicalId,
      ) async {
    final document =
    await _firestore.collection('practicals').doc(practicalId).get();

    final data = document.data();

    if (!document.exists || data == null) {
      return null;
    }

    return TeacherPracticalDetail.fromMap(document.id, data);
  }

  /// Full URL of the VR scenario linked to this practical, or null when
  /// there isn't one (the website's `getVRScenariosForTeacher()` — it
  /// uses the first scenario found for the practical).
  Future<String?> findVrScenarioUrl(String practicalId) async {
    final snapshot = await _firestore
        .collection('vr_scenarios')
        .where('practicalId', isEqualTo: practicalId)
        .get();

    if (snapshot.docs.isEmpty) {
      return null;
    }

    final link = (snapshot.docs.first.data()['link'] ?? '').toString().trim();

    if (link.isEmpty) {
      return null;
    }

    return AppUrls.resolveWebsiteUrl(link);
  }
}
