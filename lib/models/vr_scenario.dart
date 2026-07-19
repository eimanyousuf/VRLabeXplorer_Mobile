import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants/app_urls.dart';

class VrScenario {
  const VrScenario({
    required this.id,
    required this.title,
    required this.link,
    required this.practicalId,
    required this.subject,
    required this.status,
    required this.description,
    required this.unlockedFor,
  });

  final String id;
  final String title;
  final String link;
  final String practicalId;
  final String subject;
  final String status;
  final String description;
  final List<String> unlockedFor;

  /// Returns the complete website URL for the VR experiment.
  ///
  /// Example:
  /// /vr-scenarios/chemistry-lab/index.html
  ///
  /// becomes
  ///
  /// https://vr-labexplorer-e6f8d.web.app/vr-scenarios/chemistry-lab/index.html
  String get resolvedUrl {
    return AppUrls.resolveWebsiteUrl(link);
  }

  bool get isActive {
    return status.trim().toLowerCase() == 'active';
  }

  bool isUnlockedFor(String userId) {
    return unlockedFor.contains(userId);
  }

  factory VrScenario.fromFirestore(
      DocumentSnapshot<Map<String, dynamic>> document,
      ) {
    final data = document.data() ?? {};

    return VrScenario(
      id: document.id,
      title: (data['title'] ?? '').toString(),
      link: (data['link'] ?? '').toString(),
      practicalId: (data['practicalId'] ?? '').toString(),
      subject: (data['subject'] ?? '').toString(),
      status: (data['status'] ?? '').toString(),
      description: (data['description'] ?? '').toString(),
      unlockedFor: _stringList(data['unlockedFor']),
    );
  }

  static List<String> _stringList(dynamic value) {
    if (value is! List) {
      return [];
    }

    return value
        .map((item) => item.toString())
        .where((item) => item.trim().isNotEmpty)
        .toList();
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'link': link,
      'practicalId': practicalId,
      'subject': subject,
      'status': status,
      'description': description,
      'unlockedFor': unlockedFor,
    };
  }
}