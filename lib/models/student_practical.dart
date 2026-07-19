import 'package:cloud_firestore/cloud_firestore.dart';

class StudentPractical {
  const StudentPractical({
    required this.id,
    required this.assignmentId,
    required this.practicalId,
    required this.practicalTitle,
    required this.subject,
    required this.studentId,
    required this.teacherId,
    required this.status,
    required this.totalMarks,
    required this.dueDate,
    this.marksObtained,
    this.startedAt,
    this.completedAt,
    this.vrScenarioId,
  });

  final String id;
  final String assignmentId;
  final String practicalId;
  final String practicalTitle;
  final String subject;
  final String studentId;
  final String teacherId;
  final String status;
  final int totalMarks;
  final String dueDate;

  final num? marksObtained;
  final DateTime? startedAt;
  final DateTime? completedAt;
  final String? vrScenarioId;

  bool get isPending => status.toLowerCase() == 'pending';

  bool get isInProgress =>
      status.toLowerCase() == 'in progress';

  bool get isCompleted =>
      status.toLowerCase() == 'completed';

  factory StudentPractical.fromFirestore(
      DocumentSnapshot<Map<String, dynamic>> document,
      ) {
    final data = document.data() ?? {};

    return StudentPractical(
      id: document.id,
      assignmentId: data['assignmentId']?.toString() ?? '',
      practicalId: data['practicalId']?.toString() ?? '',
      practicalTitle:
      data['practicalTitle']?.toString() ?? 'Untitled practical',
      subject: data['subject']?.toString() ?? '',
      studentId: data['studentId']?.toString() ?? '',
      teacherId: data['teacherId']?.toString() ?? '',
      status: data['status']?.toString() ?? 'Pending',
      totalMarks: _readInt(data['totalMarks'], fallback: 100),
      dueDate: data['dueDate']?.toString() ?? '',
      marksObtained: data['marksObtained'] as num?,
      startedAt: _readDate(data['startedAt']),
      completedAt: _readDate(data['completedAt']),
      vrScenarioId: data['vrScenarioId']?.toString(),
    );
  }

  static int _readInt(
      dynamic value, {
        required int fallback,
      }) {
    if (value is int) {
      return value;
    }

    if (value is num) {
      return value.toInt();
    }

    return int.tryParse(value?.toString() ?? '') ?? fallback;
  }

  static DateTime? _readDate(dynamic value) {
    if (value is Timestamp) {
      return value.toDate();
    }

    if (value is String && value.isNotEmpty) {
      return DateTime.tryParse(value);
    }

    return null;
  }
}