class PracticalContent {
  const PracticalContent({
    required this.id,
    required this.title,
    required this.subject,
    required this.theory,
    required this.observations,
    required this.result,
    required this.practicalNumber,
    required this.objectives,
    required this.apparatus,
    required this.precautions,
    required this.procedure,
    required this.vivaQuestions,
  });

  final String id;
  final String title;
  final String subject;
  final String theory;
  final String observations;
  final String result;
  final int practicalNumber;

  final List<String> objectives;
  final List<String> apparatus;
  final List<String> precautions;
  final List<String> procedure;
  final List<VivaQuestion> vivaQuestions;

  factory PracticalContent.fromMap({
    required String id,
    required Map<String, dynamic> data,
  }) {
    return PracticalContent(
      id: id,
      title: data['title']?.toString() ?? 'Untitled practical',
      subject: data['subject']?.toString() ?? '',
      theory: data['theory']?.toString() ?? '',
      observations: data['observations']?.toString() ?? '',
      result: data['result']?.toString() ?? '',
      practicalNumber: _readInt(data['practicalNumber']),
      objectives: _readStringList(data['objectives']),
      apparatus: _readStringList(data['apparatus']),
      precautions: _readStringList(data['precautions']),
      procedure: _readStringList(data['procedure']),
      vivaQuestions: _readVivaQuestions(data['vivaQuestions']),
    );
  }

  static int _readInt(dynamic value) {
    if (value is int) {
      return value;
    }

    if (value is num) {
      return value.toInt();
    }

    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static List<String> _readStringList(dynamic value) {
    if (value is! List) {
      return const [];
    }

    return value
        .map((item) => item.toString().trim())
        .where((item) => item.isNotEmpty)
        .toList();
  }

  static List<VivaQuestion> _readVivaQuestions(dynamic value) {
    if (value is! List) {
      return const [];
    }

    return value
        .whereType<Map>()
        .map(
          (item) => VivaQuestion.fromMap(
        Map<String, dynamic>.from(item),
      ),
    )
        .toList();
  }
}

class VivaQuestion {
  const VivaQuestion({
    required this.question,
    required this.answer,
  });

  final String question;
  final String answer;

  factory VivaQuestion.fromMap(Map<String, dynamic> data) {
    return VivaQuestion(
      question: data['question']?.toString() ?? '',
      answer: data['answer']?.toString() ?? '',
    );
  }
}