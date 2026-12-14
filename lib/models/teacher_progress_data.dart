import 'package:cloud_firestore/cloud_firestore.dart';

import 'teacher_dashboard_data.dart'
    show canonTeacherSubject;

/// Data models + calculations for the Teacher "Track Progress" screen.
///
/// A line-for-line port of the website's `TeacherTrackProgress.tsx`
/// calculations, so every number matches the website:
///  * practical progress comes from the teacher's `assignments`, plus the
///    Unity results saved at `students/{id}/practicalResults/{practicalId}`;
///  * quiz analytics come from `quizzes` + `student_quizzes`;
///  * activity comes from `activity_logs`.
/// Everything is limited to the subject(s) the teacher teaches.

// ============================================================
// RAW FIRESTORE ROWS
// ============================================================

class ProgressAssignment {
  const ProgressAssignment({
    required this.id,
    required this.practicalId,
    required this.studentId,
    required this.subject,
    required this.status,
    this.marksObtained,
  });

  final String id;
  final String practicalId;
  final String studentId;
  final String subject;
  final String status;
  final num? marksObtained;

  factory ProgressAssignment.fromDoc(
      QueryDocumentSnapshot<Map<String, dynamic>> doc,
      ) {
    final data = doc.data();

    final marks = data['marksObtained'];

    return ProgressAssignment(
      id: doc.id,
      practicalId: data['practicalId']?.toString() ?? '',
      studentId: data['studentId']?.toString() ?? '',
      subject: data['subject']?.toString() ?? '',
      status: data['status']?.toString() ?? '',
      // Website: only a real number counts (`typeof marks === 'number'`).
      marksObtained: marks is num ? marks : null,
    );
  }
}

/// `students/{studentId}/practicalResults/{practicalId}` (saved by Unity).
class ProgressUnityResult {
  const ProgressUnityResult({
    required this.bestScore,
    required this.maxScore,
    required this.completed,
  });

  final num bestScore;
  final num maxScore;
  final bool completed;

  factory ProgressUnityResult.fromMap(Map<String, dynamic> data) {
    final best = data['bestScore'];
    final max = data['maxScore'];

    return ProgressUnityResult(
      bestScore: best is num ? best : 0,
      maxScore: max is num ? max : 0,
      completed: data['completed'] == true,
    );
  }
}

class ProgressStudentProfile {
  const ProgressStudentProfile({
    required this.id,
    required this.name,
    required this.email,
    required this.rollNumber,
    required this.studentClass,
  });

  final String id;
  final String name;
  final String email;
  final String rollNumber;
  final String studentClass;

  factory ProgressStudentProfile.fromDoc(
      DocumentSnapshot<Map<String, dynamic>> doc,
      ) {
    final data = doc.data() ?? const <String, dynamic>{};

    String text(String key) => data[key]?.toString().trim() ?? '';

    return ProgressStudentProfile(
      id: doc.id,
      name: text('name'),
      email: text('email'),
      rollNumber: text('rollNumber'),
      studentClass: text('class'),
    );
  }
}

class ProgressQuiz {
  const ProgressQuiz({
    required this.id,
    required this.title,
    required this.subject,
    required this.totalMarks,
    required this.assignedCount,
  });

  final String id;
  final String title;
  final String subject;
  final num totalMarks;
  final int assignedCount;

  factory ProgressQuiz.fromDoc(
      QueryDocumentSnapshot<Map<String, dynamic>> doc,
      ) {
    final data = doc.data();
    final assigned = data['assignedTo'];
    final marks = data['totalMarks'];

    return ProgressQuiz(
      id: doc.id,
      title: data['title']?.toString() ?? '',
      subject: data['subject']?.toString() ?? '',
      totalMarks: marks is num ? marks : 0,
      assignedCount: assigned is List ? assigned.length : 0,
    );
  }
}

class ProgressQuizAttempt {
  const ProgressQuizAttempt({
    required this.quizId,
    required this.status,
    required this.percentage,
  });

  final String quizId;
  final String status;
  final num percentage;

  factory ProgressQuizAttempt.fromDoc(
      QueryDocumentSnapshot<Map<String, dynamic>> doc,
      ) {
    final data = doc.data();
    final pct = data['percentage'];

    return ProgressQuizAttempt(
      quizId: data['quizId']?.toString() ?? '',
      status: data['status']?.toString() ?? '',
      percentage: pct is num ? pct : 0,
    );
  }
}

class ProgressActivityLog {
  const ProgressActivityLog({
    required this.id,
    required this.studentId,
    required this.studentName,
    required this.action,
    required this.practicalTitle,
    required this.subject,
    required this.timestamp,
  });

  final String id;
  final String studentId;
  final String studentName;
  final String action;
  final String practicalTitle;
  final String subject;
  final DateTime? timestamp;

  factory ProgressActivityLog.fromDoc(
      QueryDocumentSnapshot<Map<String, dynamic>> doc,
      ) {
    final data = doc.data();
    final ts = data['timestamp'];

    return ProgressActivityLog(
      id: doc.id,
      studentId: data['studentId']?.toString() ?? '',
      studentName: data['studentName']?.toString() ?? '',
      action: data['action']?.toString() ?? '',
      practicalTitle: data['practicalTitle']?.toString() ?? '',
      subject: data['subject']?.toString() ?? '',
      timestamp: ts is Timestamp ? ts.toDate() : null,
    );
  }
}

// ============================================================
// CALCULATED ROWS
// ============================================================

class StudentProgress {
  const StudentProgress({
    required this.studentId,
    required this.studentName,
    required this.studentEmail,
    required this.rollNumber,
    required this.studentClass,
    required this.totalAssigned,
    required this.completed,
    required this.inProgress,
    required this.pending,
    required this.averageMarks,
    required this.completionRate,
  });

  final String studentId;
  final String studentName;
  final String studentEmail;
  final String rollNumber;
  final String studentClass;
  final int totalAssigned;
  final int completed;
  final int inProgress;
  final int pending;
  final int averageMarks;
  final int completionRate;

  /// Website chart label: the student's first name.
  String get firstName {
    final parts = studentName.trim().split(RegExp(r'\s+'));
    return parts.isEmpty || parts.first.isEmpty ? studentName : parts.first;
  }
}

class QuizStat {
  const QuizStat({
    required this.quizId,
    required this.title,
    required this.subject,
    required this.totalMarks,
    required this.assignedCount,
    required this.attempted,
    required this.pending,
    required this.avgScore,
    required this.highScorers,
    required this.midScorers,
    required this.lowScorers,
  });

  final String quizId;
  final String title;
  final String subject;
  final num totalMarks;
  final int assignedCount;
  final int attempted;
  final int pending;
  final int avgScore;

  /// >= 85 %
  final int highScorers;

  /// 70 – 84 %
  final int midScorers;

  /// < 70 %
  final int lowScorers;
}

class ActivityEntry {
  const ActivityEntry({
    required this.id,
    required this.studentName,
    required this.completed,
    required this.practicalTitle,
    required this.subject,
    required this.timestamp,
  });

  final String id;
  final String studentName;

  /// true = "Completed", false = "Started".
  final bool completed;
  final String practicalTitle;
  final String subject;
  final DateTime? timestamp;
}

class ActivityTrendDay {
  const ActivityTrendDay({
    required this.label,
    required this.started,
    required this.completed,
  });

  final String label;
  final int started;
  final int completed;
}

// ============================================================
// SCREEN STATE
// ============================================================

class TeacherProgressState {
  const TeacherProgressState({
    required this.data,
    required this.isLoading,
    required this.isQuizLoading,
    required this.isActivityLoading,
  });

  final TeacherProgressData data;
  final bool isLoading;
  final bool isQuizLoading;
  final bool isActivityLoading;
}

// ============================================================
// THE CALCULATED DATA
// ============================================================

bool progressInScope(List<String> subjects, String? subject) {
  if (subjects.isEmpty) return true;
  final canon = canonTeacherSubject(subject);
  return canon != null && subjects.contains(canon);
}

class TeacherProgressData {
  const TeacherProgressData({
    this.subjects = const [],
    this.students = const [],
    this.quizStats = const [],
    this.activity = const [],
    this.totalQuizAttempts = 0,
    this.overallAvgQuizScore = 0,
  });

  /// The subject(s) the teacher teaches (empty = not set = no filter).
  final List<String> subjects;
  final List<StudentProgress> students;
  final List<QuizStat> quizStats;
  final List<ActivityEntry> activity;
  final int totalQuizAttempts;
  final int overallAvgQuizScore;

  // ---------- overall practical stats (website: overallStats) ----------

  int get totalAssigned =>
      students.fold(0, (total, s) => total + s.totalAssigned);
  int get completed => students.fold(0, (total, s) => total + s.completed);
  int get inProgress => students.fold(0, (total, s) => total + s.inProgress);
  int get pending => students.fold(0, (total, s) => total + s.pending);

  int get avgCompletionRate => students.isEmpty
      ? 0
      : (students.fold<int>(0, (total, s) => total + s.completionRate) /
      students.length)
      .round();

  int get avgMarks => students.isEmpty
      ? 0
      : (students.fold<int>(0, (total, s) => total + s.averageMarks) /
      students.length)
      .round();

  // ---------- quiz totals ----------

  int get highScorers => quizStats.fold(0, (total, q) => total + q.highScorers);
  int get midScorers => quizStats.fold(0, (total, q) => total + q.midScorers);
  int get lowScorers => quizStats.fold(0, (total, q) => total + q.lowScorers);

  // ---------- activity trend: last 14 days (website: activityTrendData) ----

  List<ActivityTrendDay> get activityTrend {
    final today = DateTime.now();
    final days = <DateTime>[
      for (var i = 13; i >= 0; i--)
        DateTime(today.year, today.month, today.day - i),
    ];

    final started = List<int>.filled(14, 0);
    final completedCounts = List<int>.filled(14, 0);

    for (final entry in activity) {
      final ts = entry.timestamp;
      if (ts == null) continue;

      final index = days.indexWhere(
            (d) => d.year == ts.year && d.month == ts.month && d.day == ts.day,
      );
      if (index < 0) continue;

      if (entry.completed) {
        completedCounts[index]++;
      } else {
        started[index]++;
      }
    }

    return [
      for (var i = 0; i < days.length; i++)
        ActivityTrendDay(
          label: '${days[i].day} ${_months[days[i].month - 1]}',
          started: started[i],
          completed: completedCounts[i],
        ),
    ];
  }

  // ============================================================
  // BUILD — same maths as the website
  // ============================================================

  static TeacherProgressData build({
    required List<String> subjects,
    required List<ProgressAssignment> assignments,
    required Map<String, ProgressStudentProfile> profiles,
    required Map<String, Map<String, ProgressUnityResult>> unityByStudent,
    required List<ProgressQuiz> quizzes,
    required Map<String, List<ProgressQuizAttempt>> attemptsByQuiz,
    required List<ProgressActivityLog> logs,
  }) {
    bool inScope(String? subject) => progressInScope(subjects, subject);

    // ---------- practical progress ----------
    final scoped = assignments.where((a) => inScope(a.subject)).toList();

    final stats = <String, _Counter>{};

    for (final a in scoped) {
      final s = stats.putIfAbsent(a.studentId, _Counter.new);
      s.assigned++;

      final unity = a.practicalId.isEmpty
          ? null
          : unityByStudent[a.studentId]?[a.practicalId];

      final isCompleted = a.status == 'Completed' || unity?.completed == true;

      // A saved Unity result (even 0 marks) means the student attempted it.
      final isInProgress =
          !isCompleted && (a.status == 'In Progress' || unity != null);

      if (isCompleted) {
        s.completed++;

        int? pct;
        if (unity != null && unity.maxScore > 0) {
          pct = (unity.bestScore / unity.maxScore * 100).round();
        } else if (a.marksObtained != null) {
          pct = a.marksObtained!.round();
        }

        if (pct != null) {
          s.totalMarks += pct;
          s.marksCount++;
        }
      } else if (isInProgress) {
        s.inProgress++;
      }
    }

    final assignedIds = scoped.map((a) => a.studentId).toSet();

    final students = <StudentProgress>[];

    for (final profile in profiles.values) {
      if (!assignedIds.contains(profile.id)) continue;

      final s = stats[profile.id] ?? _Counter();
      final pending = (s.assigned - s.completed - s.inProgress)
          .clamp(0, 1 << 30)
          .toInt();
      final averageMarks =
      s.marksCount > 0 ? (s.totalMarks / s.marksCount).round() : 0;
      final completionRate =
      s.assigned > 0 ? (s.completed / s.assigned * 100).round() : 0;

      students.add(
        StudentProgress(
          studentId: profile.id,
          studentName: profile.name.isNotEmpty ? profile.name : 'Unknown',
          studentEmail: profile.email,
          rollNumber: profile.rollNumber.isNotEmpty
              ? profile.rollNumber
              : (profile.id.length > 8
              ? profile.id.substring(0, 8)
              : profile.id),
          studentClass:
          profile.studentClass.isNotEmpty ? profile.studentClass : 'Class 9',
          totalAssigned: s.assigned,
          completed: s.completed,
          inProgress: s.inProgress,
          pending: pending,
          averageMarks: averageMarks,
          completionRate: completionRate,
        ),
      );
    }

    students.sort(
          (a, b) =>
          a.studentName.toLowerCase().compareTo(b.studentName.toLowerCase()),
    );

    // ---------- quiz analytics ----------
    final quizStats = <QuizStat>[];

    for (final quiz in quizzes.where((q) => inScope(q.subject))) {
      final submitted = (attemptsByQuiz[quiz.id] ?? const [])
          .where((r) => r.status == 'Submitted')
          .toList();

      final attempted = submitted.length;
      final pending =
      (quiz.assignedCount - attempted).clamp(0, 1 << 30).toInt();

      final avgScore = attempted > 0
          ? (submitted.fold<num>(0, (total, r) => total + r.percentage) /
          attempted)
          .round()
          : 0;

      quizStats.add(
        QuizStat(
          quizId: quiz.id,
          title: quiz.title,
          subject: quiz.subject,
          totalMarks: quiz.totalMarks,
          assignedCount: quiz.assignedCount,
          attempted: attempted,
          pending: pending,
          avgScore: avgScore,
          highScorers: submitted.where((r) => r.percentage >= 85).length,
          midScorers: submitted
              .where((r) => r.percentage >= 70 && r.percentage < 85)
              .length,
          lowScorers: submitted.where((r) => r.percentage < 70).length,
        ),
      );
    }

    final totalAttempts = quizStats.fold<int>(0, (s, q) => s + q.attempted);
    final withAttempts = quizStats.where((q) => q.attempted > 0).toList();
    final overallAvg = withAttempts.isEmpty
        ? 0
        : (withAttempts.fold<int>(0, (s, q) => s + q.avgScore) /
        withAttempts.length)
        .round();

    // ---------- activity ----------
    final entries = <ActivityEntry>[];

    final sortedLogs = logs.where((l) => inScope(l.subject)).toList()
      ..sort((a, b) {
        final at = a.timestamp?.millisecondsSinceEpoch ?? 0;
        final bt = b.timestamp?.millisecondsSinceEpoch ?? 0;
        return bt.compareTo(at);
      });

    for (final log in sortedLogs) {
      // Website: fall back to the roster when a log has no studentName.
      var name = log.studentName.trim();
      if (name.isEmpty) {
        name = profiles[log.studentId]?.name ?? '';
      }

      entries.add(
        ActivityEntry(
          id: log.id,
          studentName: name.isNotEmpty ? name : 'Unknown',
          completed: log.action == 'completed',
          practicalTitle: log.practicalTitle,
          subject: log.subject,
          timestamp: log.timestamp,
        ),
      );
    }

    return TeacherProgressData(
      subjects: subjects,
      students: students,
      quizStats: quizStats,
      activity: entries,
      totalQuizAttempts: totalAttempts,
      overallAvgQuizScore: overallAvg,
    );
  }
}

class _Counter {
  int assigned = 0;
  int completed = 0;
  int inProgress = 0;
  int totalMarks = 0;
  int marksCount = 0;
}

const List<String> _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// "25 Oct, 3:24 PM" — the website's `day / month / time` format.
String formatProgressWhen(DateTime time) {
  final hour12 = time.hour % 12 == 0 ? 12 : time.hour % 12;
  final minute = time.minute.toString().padLeft(2, '0');
  final suffix = time.hour >= 12 ? 'PM' : 'AM';

  return '${time.day} ${_months[time.month - 1]}, $hour12:$minute $suffix';
}
