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

  String get normalizedStatus {
    return status.trim().toLowerCase();
  }

  bool get isActive {
    return normalizedStatus == 'active';
  }

  bool get isInactive {
    return normalizedStatus == 'inactive';
  }

  factory Practical.fromFirestore(
      DocumentSnapshot<Map<String, dynamic>> document,
      ) {
    final data = document.data() ?? const <String, dynamic>{};

    return Practical(
      id: document.id,
      title: _readString(
        data,
        const ['title', 'practicalTitle', 'name'],
        fallback: 'Untitled practical',
      ),
      subject: _readString(
        data,
        const ['subject'],
      ),
      gradeLevel: _readString(
        data,
        const ['gradeLevel', 'grade', 'class'],
      ),
      status: _readString(
        data,
        const ['status'],
        fallback: 'Inactive',
      ),
      createdAt: _readDate(
        data['createdAt'],
      ),
    );
  }

  Practical copyWith({
    String? id,
    String? title,
    String? subject,
    String? gradeLevel,
    String? status,
    DateTime? createdAt,
  }) {
    return Practical(
      id: id ?? this.id,
      title: title ?? this.title,
      subject: subject ?? this.subject,
      gradeLevel: gradeLevel ?? this.gradeLevel,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'subject': subject,
      'gradeLevel': gradeLevel,
      'status': status,
      if (createdAt != null)
        'createdAt': Timestamp.fromDate(createdAt!),
    };
  }

  static String _readString(
      Map<String, dynamic> data,
      List<String> keys, {
        String fallback = '',
      }) {
    for (final key in keys) {
      final value = data[key]?.toString().trim() ?? '';

      if (value.isNotEmpty) {
        return value;
      }
    }

    return fallback;
  }

  static DateTime? _readDate(dynamic value) {
    if (value is Timestamp) {
      return value.toDate();
    }

    if (value is DateTime) {
      return value;
    }

    if (value is String && value.trim().isNotEmpty) {
      return DateTime.tryParse(
        value.trim(),
      );
    }

    return null;
  }
}