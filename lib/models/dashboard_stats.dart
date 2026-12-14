import '../core/widgets/lucide_doodle_icons.dart';
import 'student_practical.dart';

/// All figures on this screen are derived client-side from the same
/// real-time [StudentPractical] list the rest of the app already
/// streams from Firestore (`student_practicals`, filtered by
/// `studentId`) — no separate/duplicated data source, matching the
/// website's `StudentDashboard.tsx`, which computes every one of these
/// numbers the same way from the same collection.

const int kXpPerCompletion = 100;
const int kXpPerLevel = 500;
const int kDailyChallengeXp = 50;

const List<String> kTrackedSubjects = [
  'Physics',
  'Chemistry',
  'Biology',
];

const List<String> kMotivationalQuotes = [
  'Great scientists never stop experimenting.',
  'Every experiment is a step closer to discovery.',
  'Curiosity is the engine of achievement.',
  'Mistakes in the lab are just data in disguise.',
  'Small steps every day add up to big discoveries.',
  'Keep exploring — the universe is patient.',
  "Today's practical is tomorrow's expertise.",
  "You don't need to know everything, just the next step.",
];

/// Picks the same quote-of-the-day for everyone, all day, the same way
/// the website does — a day-index into the quote list.
String quoteOfTheDay() {
  final dayIndex = DateTime.now().millisecondsSinceEpoch ~/ 86400000;
  return kMotivationalQuotes[dayIndex % kMotivationalQuotes.length];
}

class WeeklyPoint {
  const WeeklyPoint({required this.label, required this.completed});

  final String label;
  final int completed;
}

class SubjectProgress {
  const SubjectProgress({
    required this.subject,
    required this.completed,
    required this.pending,
  });

  final String subject;
  final int completed;
  final int pending;
}

class BadgeInfo {
  const BadgeInfo({
    required this.id,
    required this.label,
    required this.icon,
    required this.earned,
  });

  final String id;
  final String label;

  /// Raw Lucide SVG source (one of the [LucideDoodleSvg] constants) —
  /// matches the website's lucide-react icon for this badge exactly,
  /// rather than approximating it with a Material icon.
  final String icon;
  final bool earned;
}

class DashboardStats {
  const DashboardStats({
    required this.totalAssigned,
    required this.completedCount,
    required this.pendingCount,
    required this.inProgressCount,
    required this.avgMarks,
    required this.completionRate,
    required this.recentPracticals,
    required this.subjectData,
    required this.completedForPie,
    required this.pendingForPie,
    required this.weeklyTrend,
    required this.streak,
    required this.totalXp,
    required this.badges,
    required this.dailyChallengeDone,
    required this.recentAchievement,
  });

  final int totalAssigned;
  final int completedCount;
  final int pendingCount;
  final int inProgressCount;
  final int avgMarks;
  final int completionRate;

  final List<StudentPractical> recentPracticals;
  final List<SubjectProgress> subjectData;

  final int completedForPie;
  final int pendingForPie;

  final List<WeeklyPoint> weeklyTrend;

  final int streak;
  final int totalXp;
  final List<BadgeInfo> badges;
  final bool dailyChallengeDone;
  final StudentPractical? recentAchievement;

  int get level => (totalXp ~/ kXpPerLevel) + 1;

  int get xpIntoLevel => totalXp % kXpPerLevel;

  int get levelProgressPct =>
      ((xpIntoLevel / kXpPerLevel) * 100).round();

  int get xpToNextLevel => kXpPerLevel - xpIntoLevel;

  bool get subjectChartHasData =>
      subjectData.any((d) => d.completed > 0 || d.pending > 0);

  bool get weeklyTrendHasData =>
      weeklyTrend.any((w) => w.completed > 0);

  factory DashboardStats.fromPracticals(
      List<StudentPractical> all,
      ) {
    final completed =
    all.where((p) => p.isCompleted).toList();
    final pending =
    all.where((p) => p.isPending).toList();
    final inProgress =
    all.where((p) => p.isInProgress).toList();

    // XP keeps using the marks of COMPLETED practicals only.
    final totalMarks = completed.fold<num>(
      0,
          (total, p) => total + (p.marksObtained ?? 0),
    );

    // Average marks = the average of the best score on every practical the
    // student has SCORED on: completed ones, plus practicals still in
    // progress that already have a saved score (e.g. 3 of 5 tasks done).
    // Previously only completed practicals counted, so a practical solved
    // partly showed marks on its own page but left the dashboard at 0.
    final scored = all
        .where(
          (p) =>
      p.isCompleted ||
          (p.isInProgress && p.marksObtained != null),
    )
        .toList();
    final scoredTotal = scored.fold<num>(
      0,
          (total, p) => total + (p.marksObtained ?? 0),
    );
    final avgMarks =
    scored.isNotEmpty ? (scoredTotal / scored.length).round() : 0;

    final completionRate = all.isNotEmpty
        ? ((completed.length / all.length) * 100).round()
        : 0;

    final recentPracticals = all.take(6).toList();

    final weeklyTrend = _buildWeeklyTrend(all);

    final subjectCounts = <String, _MutableSubjectCount>{
      for (final subject in kTrackedSubjects)
        subject: _MutableSubjectCount(),
    };
    for (final p in all) {
      final bucket = subjectCounts[p.subject];
      if (bucket == null) continue;
      if (p.isCompleted) {
        bucket.completed++;
      } else {
        bucket.pending++;
      }
    }
    final subjectData = kTrackedSubjects
        .map(
          (subject) => SubjectProgress(
        subject: subject,
        completed: subjectCounts[subject]!.completed,
        pending: subjectCounts[subject]!.pending,
      ),
    )
        .toList();

    final streak = _computeStreak(all);

    final today = _dayKey(DateTime.now());
    final dailyChallengeDone = completed.any(
          (p) =>
      p.completedAt != null &&
          _dayKey(p.completedAt!) == today,
    );

    final totalXp = completed.length * kXpPerCompletion +
        totalMarks.round() +
        (dailyChallengeDone ? kDailyChallengeXp : 0);

    // Badge rules — exactly the website's `badgeStatuses`
    // (StudentDashboard.tsx), so a badge is earned / locked identically on
    // both platforms and changes the moment a practical is completed on
    // either one:
    //  * First Experiment — any completed practical;
    //  * a subject badge — the student has practicals in that subject and
    //    EVERY one of them is completed;
    //  * Science Star — something is assigned and everything is completed.
    bool subjectMastered(String subject) {
      final inSubject = all.where((p) => p.subject == subject).toList();
      return inSubject.isNotEmpty && inSubject.every((p) => p.isCompleted);
    }

    final badges = <BadgeInfo>[
      BadgeInfo(
        id: 'first',
        label: 'First Experiment',
        icon: LucideDoodleSvg.award,
        earned: completed.isNotEmpty,
      ),
      BadgeInfo(
        id: 'chem',
        label: 'Chemistry Master',
        icon: LucideDoodleSvg.flaskConical,
        earned: subjectMastered('Chemistry'),
      ),
      BadgeInfo(
        id: 'phys',
        label: 'Physics Explorer',
        icon: LucideDoodleSvg.atom,
        earned: subjectMastered('Physics'),
      ),
      BadgeInfo(
        id: 'bio',
        label: 'Biology Genius',
        icon: LucideDoodleSvg.dna,
        earned: subjectMastered('Biology'),
      ),
      BadgeInfo(
        id: 'star',
        label: 'Science Star',
        icon: LucideDoodleSvg.star,
        earned: all.isNotEmpty && completionRate == 100,
      ),
    ];

    StudentPractical? recentAchievement;
    final sortedCompleted = [...completed]
        .where((p) => p.completedAt != null)
        .toList()
      ..sort(
            (a, b) => b.completedAt!.compareTo(a.completedAt!),
      );
    if (sortedCompleted.isNotEmpty) {
      final latest = sortedCompleted.first;
      final minutesAgo = DateTime.now()
          .difference(latest.completedAt!)
          .inMinutes;
      if (minutesAgo < 30) {
        recentAchievement = latest;
      }
    }

    return DashboardStats(
      totalAssigned: all.length,
      completedCount: completed.length,
      pendingCount: pending.length,
      inProgressCount: inProgress.length,
      avgMarks: avgMarks,
      completionRate: completionRate,
      recentPracticals: recentPracticals,
      subjectData: subjectData,
      completedForPie: completed.length,
      pendingForPie: pending.length + inProgress.length,
      weeklyTrend: weeklyTrend,
      streak: streak,
      totalXp: totalXp,
      badges: badges,
      dailyChallengeDone: dailyChallengeDone,
      recentAchievement: recentAchievement,
    );
  }

  static List<WeeklyPoint> _buildWeeklyTrend(
      List<StudentPractical> practicals,
      ) {
    final now = DateTime.now();
    final points = <WeeklyPoint>[];

    for (var i = 5; i >= 0; i--) {
      final weekStart = _weekStartFor(now, i);
      final weekEnd = weekStart.add(const Duration(days: 7));
      final label = 'Wk ${6 - i}';

      final count = practicals.where((p) {
        if (!p.isCompleted || p.completedAt == null) {
          return false;
        }
        final date = p.completedAt!;
        return !date.isBefore(weekStart) && date.isBefore(weekEnd);
      }).length;

      points.add(WeeklyPoint(label: label, completed: count));
    }

    return points;
  }

  /// Most recent Sunday on/before [now], minus [i] more full weeks —
  /// same week-boundary math as the website's
  /// `now.getDate() - i*7 - now.getDay()`.
  static DateTime _weekStartFor(DateTime now, int i) {
    final daysSinceSunday = now.weekday % 7;
    final base = DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: daysSinceSunday));
    return base.subtract(Duration(days: i * 7));
  }

  static String _dayKey(DateTime d) {
    return '${d.year}-${d.month}-${d.day}';
  }

  static int _computeStreak(List<StudentPractical> practicals) {
    final days = <String>{};
    for (final p in practicals) {
      if (p.isCompleted && p.completedAt != null) {
        days.add(_dayKey(p.completedAt!));
      }
    }
    if (days.isEmpty) return 0;

    var cursor = DateTime.now();
    if (!days.contains(_dayKey(cursor))) {
      cursor = cursor.subtract(const Duration(days: 1));
      if (!days.contains(_dayKey(cursor))) {
        return 0;
      }
    }

    var streak = 0;
    while (days.contains(_dayKey(cursor))) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }
}

class _MutableSubjectCount {
  int completed = 0;
  int pending = 0;
}
