import 'package:cloud_firestore/cloud_firestore.dart';

class Practical {
  const Practical({
    required this.id,
    required this.title,
    required this.subject,
    required this.gradeLevel,
    required this.status,
    this.createdAt,
  });

  final String id;
  final String title;
  final String subject;
  final String gradeLevel;
  final String status;
  final DateTime? createdAt;

  bool get isActive => status.toLowerCase() == 'active';

  factory Practical.fromFirestore(
      DocumentSnapshot<Map<String, dynamic>> document,
      ) {
    final data = document.data() ?? {};

    return Practical(
      id: document.id,
      title: data['title']?.toString() ?? 'Untitled practical',
      subject: data['subject']?.toString() ?? '',
      gradeLevel: data['gradeLevel']?.toString() ?? '',
      status: data['status']?.toString() ?? '',
      createdAt: _readDate(data['createdAt']),
    );
  }

  static DateTime? _readDate(dynamic value) {
    if (value is Timestamp) {
      return value.toDate();
    }

    if (value is String) {
      return DateTime.tryParse(value);
    }

    return null;
  }
}