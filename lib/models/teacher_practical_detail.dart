/// A practical's detail content for the Teacher "Preview Lab" screen.
///
/// Same source of truth as the website's `TeacherPracticalDetail.tsx`
/// and the student view: the practical's own `practicals/{id}`
/// document, filled in through the Practical Management form. Nothing
/// is invented — every section is just that document's text turned
/// into the lists / paragraphs the cards render.
class TeacherPracticalDetail {
  const TeacherPracticalDetail({
    required this.id,
    required this.title,
    required this.subject,
    required Map<String, dynamic> data,
  }) : _data = data;

  final String id;
  final String title;
  final String subject;

  /// The raw Firestore document: English fields plus any cached Urdu
  /// `*_ur` fields. Kept whole so switching language is instant and
  /// needs no extra network call (the website does the same).
  final Map<String, dynamic> _data;

  factory TeacherPracticalDetail.fromMap(
      String id,
      Map<String, dynamic> data,
      ) {
    return TeacherPracticalDetail(
      id: id,
      title: _text(data['title']),
      subject: _text(data['subject']),
      data: data,
    );
  }

  /// Maps the document to display content for the chosen language.
  /// Mirrors the website's `mapPracticalDocToContent()`: when Urdu is
  /// selected, a field's `_ur` version is used, falling back to the
  /// English field if no translation has been saved for it yet.
  TeacherPracticalContent contentFor({required bool urdu}) {
    String get(String key) {
      if (urdu) {
        final translated = _text(_data['${key}_ur']);
        if (translated.trim().isNotEmpty) {
          return translated;
        }
      }
      return _text(_data[key]);
    }

    return TeacherPracticalContent(
      title: get('title'),
      objectives: _linesToList(get('aim')),
      apparatus: _linesToList(get('apparatus')),
      theory: get('description'),
      procedure: _linesToList(get('procedure')),
      observations: get('observations'),
      result: get('conclusion'),
      precautions: _linesToList(get('precautions')),
    );
  }

  static String _text(dynamic value) {
    if (value == null) return '';
    if (value is List) {
      return value.map((item) => item.toString()).join('\n');
    }
    return value.toString();
  }

  /// One entry per non-empty line — the website's `linesToList()`.
  static List<String> _linesToList(String value) {
    return value
        .split(RegExp(r'\r?\n'))
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();
  }
}

class TeacherPracticalContent {
  const TeacherPracticalContent({
    required this.title,
    required this.objectives,
    required this.apparatus,
    required this.theory,
    required this.procedure,
    required this.observations,
    required this.result,
    required this.precautions,
  });

  final String title;
  final List<String> objectives;
  final List<String> apparatus;
  final String theory;
  final List<String> procedure;
  final String observations;
  final String result;
  final List<String> precautions;

  /// Same test the website uses to decide whether to show the
  /// "content hasn't been added yet" notice.
  bool get hasAnyContent {
    return objectives.isNotEmpty ||
        apparatus.isNotEmpty ||
        theory.trim().isNotEmpty ||
        procedure.isNotEmpty ||
        observations.trim().isNotEmpty ||
        result.trim().isNotEmpty ||
        precautions.isNotEmpty;
  }
}
