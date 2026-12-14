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

  String get normalizedStatus =>
      status.trim().toLowerCase();

  bool get isPending =>
      normalizedStatus == 'pending';

  bool get isInProgress =>
      normalizedStatus == 'in progress';

  bool get isCompleted =>
      normalizedStatus == 'completed';

  bool get hasStarted =>
      startedAt != null;

  bool get hasMarks =>
      marksObtained != null;

  double get progress {
    if (isCompleted) return 1;
    if (isInProgress) return 0.5;
    return 0;
  }

  String get marksText {
    if (marksObtained == null) {
      return '-- / $totalMarks';
    }

    return '${marksObtained!.toStringAsFixed(0)} / $totalMarks';
  }

  factory StudentPractical.fromFirestore(
      DocumentSnapshot<Map<String, dynamic>> document,
      ) {
    final data = document.data() ?? {};

    return StudentPractical(
      id: document.id,
      assignmentId:
      data['assignmentId']?.toString() ?? '',
      practicalId:
      data['practicalId']?.toString() ?? '',
      practicalTitle:
      data['practicalTitle']?.toString() ??
          'Untitled Practical',
      subject:
      data['subject']?.toString() ?? '',
      studentId:
      data['studentId']?.toString() ?? '',
      teacherId:
      data['teacherId']?.toString() ?? '',
      status:
      data['status']?.toString() ??
          'Pending',
      totalMarks:
      _readInt(data['totalMarks']),
      dueDate:
      data['dueDate']?.toString() ?? '',
      marksObtained:
      _readNum(data['marksObtained']),
      startedAt:
      _readDate(data['startedAt']),
      completedAt:
      _readDate(data['completedAt']),
      vrScenarioId:
      data['vrScenarioId']?.toString(),
    );
  }

  StudentPractical copyWith({
    String? id,
    String? assignmentId,
    String? practicalId,
    String? practicalTitle,
    String? subject,
    String? studentId,
    String? teacherId,
    String? status,
    int? totalMarks,
    String? dueDate,
    num? marksObtained,
    DateTime? startedAt,
    DateTime? completedAt,
    String? vrScenarioId,
  }) {
    return StudentPractical(
      id: id ?? this.id,
      assignmentId:
      assignmentId ?? this.assignmentId,
      practicalId:
      practicalId ?? this.practicalId,
      practicalTitle:
      practicalTitle ??
          this.practicalTitle,
      subject:
      subject ?? this.subject,
      studentId:
      studentId ?? this.studentId,
      teacherId:
      teacherId ?? this.teacherId,
      status:
      status ?? this.status,
      totalMarks:
      totalMarks ?? this.totalMarks,
      dueDate:
      dueDate ?? this.dueDate,
      marksObtained:
      marksObtained ??
          this.marksObtained,
      startedAt:
      startedAt ?? this.startedAt,
      completedAt:
      completedAt ??
          this.completedAt,
      vrScenarioId:
      vrScenarioId ??
          this.vrScenarioId,
    );
  }

  static int _readInt(dynamic value) {
    if (value is int) {
      return value;
    }

    if (value is num) {
      return value.toInt();
    }

    return int.tryParse(
      value?.toString() ?? '',
    ) ??
        100;
  }

  static num? _readNum(dynamic value) {
    if (value is num) {
      return value;
    }

    return num.tryParse(
      value?.toString() ?? '',
    );
  }

  static DateTime? _readDate(dynamic value) {
    if (value is Timestamp) {
      return value.toDate();
    }

    if (value is String &&
        value.isNotEmpty) {
      return DateTime.tryParse(value);
    }

    return null;
  }

  Map<String, dynamic> toMap() {
    return {
      'assignmentId': assignmentId,
      'practicalId': practicalId,
      'practicalTitle': practicalTitle,
      'subject': subject,
      'studentId': studentId,
      'teacherId': teacherId,
      'status': status,
      'totalMarks': totalMarks,
      'dueDate': dueDate,
      'marksObtained': marksObtained,
      'startedAt': startedAt,
      'completedAt': completedAt,
      'vrScenarioId': vrScenarioId,
    };
  }
}