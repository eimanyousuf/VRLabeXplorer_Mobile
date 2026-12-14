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

  bool get hasTheory {
    return theory.trim().isNotEmpty;
  }

  bool get hasObjectives {
    return objectives.isNotEmpty;
  }

  bool get hasApparatus {
    return apparatus.isNotEmpty;
  }

  bool get hasProcedure {
    return procedure.isNotEmpty;
  }

  bool get hasPrecautions {
    return precautions.isNotEmpty;
  }

  bool get hasObservations {
    return observations.trim().isNotEmpty;
  }

  bool get hasResult {
    return result.trim().isNotEmpty;
  }

  bool get hasVivaQuestions {
    return vivaQuestions.isNotEmpty;
  }

  factory PracticalContent.fromMap({
    required String id,
    required Map<String, dynamic> data,
  }) {
    return PracticalContent(
      id: id,
      title: _readString(
        data,
        const ['title', 'practicalTitle', 'name'],
        fallback: 'Untitled practical',
      ),
      subject: _readString(
        data,
        const ['subject'],
      ),
      // The website's own field for this is `description`, not
      // `theory` (see mapPracticalDocToContent in
      // StudentPracticalDetail.tsx) — checked first so real data is
      // never missed; `theory` stays as a harmless fallback.
      theory: _readString(
        data,
        const ['description', 'theory'],
      ),
      observations: _readString(
        data,
        const ['observations', 'observation'],
      ),
      // Website field is `conclusion`, not `result`.
      result: _readString(
        data,
        const ['conclusion', 'result', 'expectedResult'],
      ),
      practicalNumber: _readInt(
        data['practicalNumber'],
      ),
      // Website field is `aim`, not `objectives`.
      objectives: _readStringList(
        data,
        const ['aim', 'objectives'],
      ),
      apparatus: _readStringList(
        data,
        const ['apparatus'],
      ),
      precautions: _readStringList(
        data,
        const ['precautions'],
      ),
      procedure: _readStringList(
        data,
        const ['procedure'],
      ),
      vivaQuestions: _readVivaQuestions(
        data['vivaQuestions'],
      ),
    );
  }

  PracticalContent copyWith({
    String? id,
    String? title,
    String? subject,
    String? theory,
    String? observations,
    String? result,
    int? practicalNumber,
    List<String>? objectives,
    List<String>? apparatus,
    List<String>? precautions,
    List<String>? procedure,
    List<VivaQuestion>? vivaQuestions,
  }) {
    return PracticalContent(
      id: id ?? this.id,
      title: title ?? this.title,
      subject: subject ?? this.subject,
      theory: theory ?? this.theory,
      observations: observations ?? this.observations,
      result: result ?? this.result,
      practicalNumber:
      practicalNumber ?? this.practicalNumber,
      objectives: objectives ?? this.objectives,
      apparatus: apparatus ?? this.apparatus,
      precautions: precautions ?? this.precautions,
      procedure: procedure ?? this.procedure,
      vivaQuestions:
      vivaQuestions ?? this.vivaQuestions,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'subject': subject,
      'theory': theory,
      'observations': observations,
      'result': result,
      'practicalNumber': practicalNumber,
      'objectives': objectives,
      'apparatus': apparatus,
      'precautions': precautions,
      'procedure': procedure,
      'vivaQuestions': vivaQuestions
          .map((question) => question.toMap())
          .toList(),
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
        0;
  }

  static List<String> _readStringList(
      Map<String, dynamic> data,
      List<String> keys,
      ) {
    for (final key in keys) {
      final value = data[key];
      final list = _stringListFromValue(value);

      if (list.isNotEmpty) {
        return list;
      }
    }

    return const [];
  }

  static List<String> _stringListFromValue(
      dynamic value,
      ) {
    // The website stores these as plain newline-separated text on the
    // practical doc (e.g. `aim`, `apparatus`, `procedure`,
    // `precautions`), split into a list with its own `linesToList()`
    // helper — matched here so the same field works whether it comes
    // through as a raw string or, for any doc already saved as a real
    // array, a list.
    if (value is String) {
      return value
          .split(RegExp(r'\r?\n|,'))
          .map((item) => item.trim())
          .where((item) => item.isNotEmpty)
          .toList();
    }

    if (value is! List) {
      return const [];
    }

    return value
        .map((item) => item.toString().trim())
        .where((item) => item.isNotEmpty)
        .toList();
  }

  static List<VivaQuestion> _readVivaQuestions(
      dynamic value,
      ) {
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
        .where(
          (item) => item.question.isNotEmpty,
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

  bool get hasAnswer {
    return answer.trim().isNotEmpty;
  }

  factory VivaQuestion.fromMap(
      Map<String, dynamic> data,
      ) {
    return VivaQuestion(
      question:
      data['question']?.toString().trim() ?? '',
      answer:
      data['answer']?.toString().trim() ?? '',
    );
  }

  VivaQuestion copyWith({
    String? question,
    String? answer,
  }) {
    return VivaQuestion(
      question: question ?? this.question,
      answer: answer ?? this.answer,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'question': question,
      'answer': answer,
    };
  }
}