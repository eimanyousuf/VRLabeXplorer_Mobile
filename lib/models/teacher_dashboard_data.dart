import 'package:cloud_firestore/cloud_firestore.dart';

/// Data models for the Teacher Dashboard.
///
/// Mirrors the website's `TeacherDashboard.tsx`:
///   * `assignments` (filtered by `teacherId`, then by the teacher's
///     organization and teaching subject) feed the stats, the
///     Subject-wise chart and the Recent Student Activity list;
///   * `vr_attempts` (written by the VR viewer with the real marks Unity
///     reports) feed the "VR Practical Results" list.

const List<String> kTeacherSubjects = [
  'Physics',
  'Chemistry',
  'Biology',
];

/// Normalises "biology", " Biology " … to the canonical subject name
/// (website: `canonSubject`). Null when it is not one of the three.
String? canonTeacherSubject(String? value) {
  final wanted = (value ?? '').trim().toLowerCase();
  for (final subject in kTeacherSubjects) {
    if (subject.toLowerCase() == wanted) return subject;
  }
  return null;
}

/// "Biology Virtual Lab" -> "Biology" (website: `subjectFromLabTitle`).
String? subjectFromLabTitle(String? title) {
  final lower = (title ?? '').toLowerCase();
  for (final subject in kTeacherSubjects) {
    if (lower.contains(subject.toLowerCase())) return subject;
  }
  return null;
}

/// Organization id of a user profile (website: `orgOf`).
String? organizationOf(Map<String, dynamic>? user) {
  if (user == null) return null;
  for (final key in const [
    'organizationId',
    'orgId',
    'organisationId',
    'organization',
  ]) {
    final value = user[key]?.toString().trim() ?? '';
    if (value.isNotEmpty) return value;
  }
  return null;
}

/// The subject(s) this teacher teaches, read from the teacher's profile
/// (website: `teacherSubjectsOf`). Empty when the profile names none, in
/// which case nothing is filtered by subject.
List<String> teacherSubjectsOf(Map<String, dynamic>? user) {
  if (user == null) return const [];

  final parts = <String>[];
  for (final key in const [
    'subject',
    'subjects',
    'teachingSubject',
    'teachingSubjects',
    'specialization',
    'department',
  ]) {
    final value = user[key];
    if (value == null) continue;
    if (value is Iterable) {
      parts.addAll(value.map((e) => e.toString()));
    } else {
      parts.add(value.toString());
    }
  }

  final raw = parts.join(' ').toLowerCase();

  return [
    for (final subject in kTeacherSubjects)
      if (raw.contains(subject.toLowerCase())) subject,
  ];
}

// ============================================================
// ASSIGNMENTS
// ============================================================

/// One document from the `assignments` collection.
class TeacherAssignment {
  const TeacherAssignment({
    required this.id,
    required this.practicalId,
    required this.practicalTitle,
    required this.subject,
    required this.studentId,
    required this.studentName,
    required this.status,
  });

  final String id;
  final String practicalId;
  final String practicalTitle;
  final String subject;
  final String studentId;
  final String studentName;
  final String status;

  bool get isCompleted => status.trim().toLowerCase() == 'completed';

  factory TeacherAssignment.fromFirestore(
      QueryDocumentSnapshot<Map<String, dynamic>> document,
      ) {
    final data = document.data();

    return TeacherAssignment(
      id: document.id,
      practicalId: data['practicalId']?.toString() ?? '',
      practicalTitle: data['practicalTitle']?.toString() ?? '',
      subject: data['subject']?.toString() ?? '',
      studentId: data['studentId']?.toString() ?? '',
      studentName: data['studentName']?.toString() ?? '',
      status: data['status']?.toString() ?? 'Pending',
    );
  }
}

// ============================================================
// DASHBOARD STATS
// ============================================================

class TeacherStats {
  const TeacherStats({
    required this.totalStudents,
    required this.avgCompletion,
    required this.avgPerformance,
    required this.topPerformers,
  });

  static const TeacherStats empty = TeacherStats(
    totalStudents: 0,
    avgCompletion: 0,
    avgPerformance: 0,
    topPerformers: 0,
  );

  /// Students with at least one assigned practical.
  final int totalStudents;

  /// Completed assignments as a percentage of all assignments.
  final int avgCompletion;

  /// Mean of every student's own completion percentage.
  final int avgPerformance;

  /// Students at or above 80% completion.
  final int topPerformers;
}

class TeacherStudentRow {
  const TeacherStudentRow({
    required this.id,
    required this.name,
    required this.rollNo,
    required this.assigned,
    required this.completed,
  });

  final String id;
  final String name;
  final String rollNo;
  final int assigned;
  final int completed;

  int get average =>
      assigned > 0 ? (completed / assigned * 100).round() : 0;
}

class TeacherSubjectStat {
  const TeacherSubjectStat({
    required this.subject,
    required this.assigned,
    required this.completed,
  });

  final String subject;
  final int assigned;
  final int completed;
}

class TeacherDashboardData {
  const TeacherDashboardData({
    required this.stats,
    required this.studentRows,
    required this.subjectData,
  });

  static const TeacherDashboardData empty = TeacherDashboardData(
    stats: TeacherStats.empty,
    studentRows: [],
    subjectData: [
      TeacherSubjectStat(subject: 'Physics', assigned: 0, completed: 0),
      TeacherSubjectStat(subject: 'Chemistry', assigned: 0, completed: 0),
      TeacherSubjectStat(subject: 'Biology', assigned: 0, completed: 0),
    ],
  );

  final TeacherStats stats;
  final List<TeacherStudentRow> studentRows;
  final List<TeacherSubjectStat> subjectData;

  bool get hasSubjectData => subjectData.any((d) => d.assigned > 0);

  /// Same calculations as the website's `TeacherDashboard.tsx`.
  ///
  /// [assignments] must already be limited to the teacher's organization
  /// and subject(s). [chartSubjects] is the teacher's own subject(s) —
  /// the chart shows only those — or all three when the profile names none.
  factory TeacherDashboardData.fromAssignments(
      List<TeacherAssignment> assignments,
      Map<String, String> rollNumbers, {
        List<String> chartSubjects = kTeacherSubjects,
      }) {
    final order = <String>[];
    final names = <String, String>{};
    final assigned = <String, int>{};
    final completed = <String, int>{};

    for (final assignment in assignments) {
      final id = assignment.studentId;
      if (id.isEmpty) continue;

      if (!assigned.containsKey(id)) {
        order.add(id);
        final name = assignment.studentName.trim();
        names[id] = name.isEmpty ? 'Student' : name;
      }

      assigned[id] = (assigned[id] ?? 0) + 1;
      if (assignment.isCompleted) {
        completed[id] = (completed[id] ?? 0) + 1;
      }
    }

    final rows = <TeacherStudentRow>[
      for (final id in order)
        TeacherStudentRow(
          id: id,
          name: names[id] ?? 'Student',
          rollNo: (rollNumbers[id]?.trim().isNotEmpty ?? false)
              ? rollNumbers[id]!.trim()
              : (id.length > 8 ? id.substring(0, 8) : id),
          assigned: assigned[id] ?? 0,
          completed: completed[id] ?? 0,
        ),
    ];

    final totalCompleted = assignments.where((a) => a.isCompleted).length;

    final avgCompletion = assignments.isNotEmpty
        ? (totalCompleted / assignments.length * 100).round()
        : 0;

    final avgPerformance = rows.isNotEmpty
        ? (rows.fold<int>(0, (total, r) => total + r.average) / rows.length)
        .round()
        : 0;

    final topPerformers = rows.where((r) => r.average >= 80).length;

    final subjectData = <TeacherSubjectStat>[
      for (final subject in chartSubjects)
        TeacherSubjectStat(
          subject: subject,
          assigned: assignments
              .where((a) =>
          a.subject.trim().toLowerCase() == subject.toLowerCase())
              .length,
          completed: assignments
              .where((a) =>
          a.subject.trim().toLowerCase() == subject.toLowerCase() &&
              a.isCompleted)
              .length,
        ),
    ];

    return TeacherDashboardData(
      stats: TeacherStats(
        totalStudents: rows.length,
        avgCompletion: avgCompletion,
        avgPerformance: avgPerformance,
        topPerformers: topPerformers,
      ),
      studentRows: rows,
      subjectData: subjectData,
    );
  }
}

// ============================================================
// VR PRACTICAL RESULTS
// ============================================================

/// One step of a VR practical, as Unity reports it
/// (`vr_attempts.steps[]`: id, name, marks, maxMarks, correct).
class TeacherVrStep {
  const TeacherVrStep({
    required this.id,
    required this.name,
    required this.marks,
    required this.maxMarks,
    required this.correct,
  });

  final String id;
  final String name;
  final num marks;
  final num maxMarks;

  /// Green tick when true, red cross when false — exactly what Unity
  /// reported, as on the website.
  final bool correct;

  String get displayName => name.trim().isNotEmpty ? name : id;
}

/// One row of the website's "VR Practical Results" table: a student's
/// best completed attempt at a VR scenario.
///
/// Read from `vr_attempts`. Anything Unity didn't report is left null
/// and shown as "-", exactly like the website.
class TeacherVrResult {
  const TeacherVrResult({
    required this.id,
    required this.studentId,
    required this.studentName,
    required this.rollNo,
    required this.scenarioId,
    required this.scenarioTitle,
    required this.labTitle,
    required this.percentage,
    required this.attempts,
    this.score,
    this.maxScore,
    this.mistakes,
    this.durationSec,
    this.completedAt,
    this.steps = const [],
  });

  final String id;
  final String studentId;
  final String studentName;
  final String rollNo;
  final String scenarioId;
  final String scenarioTitle;

  /// e.g. "Biology Virtual Lab".
  final String labTitle;

  final int percentage;

  /// How many times the student completed this scenario.
  final int attempts;

  final num? score;
  final num? maxScore;
  final int? mistakes;
  final int? durationSec;
  final DateTime? completedAt;
  final List<TeacherVrStep> steps;

  /// The subject this scenario belongs to, taken from the lab title.
  String? get subject => subjectFromLabTitle(labTitle);

  /// "8/10 (80%)" — website: `fmtNum(score)/fmtNum(maxScore) (pct%)`.
  String get marksText =>
      '${_formatNum(score)}/${_formatNum(maxScore)} ($percentage%)';

  /// "m:ss" — website: `fmtTime(durationSec)`.
  String get timeText {
    final sec = durationSec;
    if (sec == null) return '-';
    final minutes = sec ~/ 60;
    final seconds = (sec % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  /// Builds a result from a `vr_attempts` document. Returns null for an
  /// attempt that isn't `completed` (those never reach the table).
  static TeacherVrResult? tryParse(
      String id,
      Map<String, dynamic> data, {
        required Map<String, String> studentNames,
        required Map<String, String> rollNumbers,
        int attempts = 1,
      }) {
    final status = data['status']?.toString().trim().toLowerCase();
    if (status != 'completed') return null;

    final studentId = data['studentId']?.toString() ?? '';
    final score = _asNum(data['score']);
    final maxScore = _asNum(data['maxScore']);

    // Website: `attempt.percentage ?? 0`.
    final percentage = _asNum(data['percentage'])?.round() ?? 0;

    final stepsRaw = data['steps'];
    final steps = <TeacherVrStep>[];
    if (stepsRaw is List) {
      for (final item in stepsRaw) {
        if (item is! Map) continue;
        final map = Map<String, dynamic>.from(item);
        steps.add(
          TeacherVrStep(
            id: map['id']?.toString() ?? '',
            name: map['name']?.toString() ?? '',
            marks: _asNum(map['marks']) ?? 0,
            maxMarks: _asNum(map['maxMarks']) ?? 0,
            correct: map['correct'] == true,
          ),
        );
      }
    }

    final fallbackName = data['studentName']?.toString().trim() ?? '';
    final rollNo = rollNumbers[studentId]?.trim() ?? '';

    return TeacherVrResult(
      id: id,
      studentId: studentId,
      studentName: (studentNames[studentId]?.trim().isNotEmpty ?? false)
          ? studentNames[studentId]!.trim()
          : (fallbackName.isNotEmpty ? fallbackName : 'Student'),
      rollNo: rollNo.isNotEmpty ? rollNo : '-',
      scenarioId: data['scenarioId']?.toString() ?? '',
      scenarioTitle: data['scenarioTitle']?.toString() ?? '',
      labTitle: data['labTitle']?.toString() ?? '',
      percentage: percentage,
      attempts: attempts,
      score: score,
      maxScore: maxScore,
      mistakes: _asNum(data['mistakes'])?.toInt(),
      durationSec: _asNum(data['durationSec'])?.round(),
      completedAt: _asDate(data['completedAt']),
      steps: steps,
    );
  }

  /// Keeps each student's BEST completed attempt per scenario (highest
  /// percentage; the newest wins a tie — website:
  /// `pickBestCompletedAttempts`), then sorts newest first.
  ///
  /// [all] must already contain completed attempts only. The
  /// "Attempts" column is how many completed attempts the student has
  /// at that scenario.
  static List<TeacherVrResult> bestAttempts(List<TeacherVrResult> all) {
    final best = <String, TeacherVrResult>{};
    final counts = <String, int>{};

    for (final result in all) {
      final key = '${result.studentId}__${result.scenarioId}';
      counts[key] = (counts[key] ?? 0) + 1;

      final current = best[key];
      final newer = (result.completedAt ?? DateTime(0))
          .isAfter(current?.completedAt ?? DateTime(0));

      if (current == null ||
          result.percentage > current.percentage ||
          (result.percentage == current.percentage && newer)) {
        best[key] = result;
      }
    }

    final rows = <TeacherVrResult>[
      for (final entry in best.entries)
        TeacherVrResult(
          id: entry.value.id,
          studentId: entry.value.studentId,
          studentName: entry.value.studentName,
          rollNo: entry.value.rollNo,
          scenarioId: entry.value.scenarioId,
          scenarioTitle: entry.value.scenarioTitle,
          labTitle: entry.value.labTitle,
          percentage: entry.value.percentage,
          attempts: counts[entry.key] ?? 1,
          score: entry.value.score,
          maxScore: entry.value.maxScore,
          mistakes: entry.value.mistakes,
          durationSec: entry.value.durationSec,
          completedAt: entry.value.completedAt,
          steps: entry.value.steps,
        ),
    ];

    rows.sort(
          (a, b) => (b.completedAt ?? DateTime(0))
          .compareTo(a.completedAt ?? DateTime(0)),
    );

    return rows;
  }
}

// ============================================================
// HELPERS
// ============================================================

num? _asNum(dynamic value) {
  if (value is num) return value;
  if (value == null) return null;
  return num.tryParse(value.toString().trim());
}

DateTime? _asDate(dynamic value) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  if (value is String && value.trim().isNotEmpty) {
    return DateTime.tryParse(value.trim());
  }
  return null;
}

/// Website: `fmtNum` — "-" when missing, whole numbers without decimals.
String _formatNum(num? value) {
  if (value == null) return '-';
  return value % 1 == 0 ? value.toInt().toString() : value.toStringAsFixed(1);
}
