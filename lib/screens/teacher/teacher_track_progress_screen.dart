import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../core/navigation/student_tab_controller.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/app_snackbar.dart';
import '../../core/widgets/progress_charts.dart';
import '../../core/widgets/student_bottom_nav.dart';
import '../../core/widgets/website_floating_doodles.dart';
import '../../models/teacher_progress_data.dart';
import '../../repositories/teacher_progress_repository.dart';
import '../../services/report_file_saver.dart';
import '../../services/teacher_progress_excel.dart';

/// Track Student Progress — opened from the Teacher Dashboard's
/// "Track Progress" quick action.
///
/// Ported from the website's `TeacherTrackProgress.tsx` with every tab,
/// chart, table, progress bar and the Export Report button, rearranged
/// for a phone:
///   * Overview — completion chart, average-marks chart, status pie and
///     quick statistics;
///   * Detailed — student-wise practical progress (one card per student);
///   * Students — the students assigned to the teacher;
///   * Quizzes — quiz analytics (summary, charts and quiz-wise breakdown);
///   * Activity — 14-day trend and the live activity feed.
///
/// Everything is live (Firestore listeners) and limited to the subject(s)
/// the signed-in teacher teaches.
class TeacherTrackProgressScreen extends StatefulWidget {
  const TeacherTrackProgressScreen({super.key});

  @override
  State<TeacherTrackProgressScreen> createState() =>
      _TeacherTrackProgressScreenState();
}

class _TeacherTrackProgressScreenState
    extends State<TeacherTrackProgressScreen> {
  final TeacherProgressRepository _repository = TeacherProgressRepository();

  late Stream<TeacherProgressState> _stream = _repository.watch();

  static const List<String> _tabTitles = [
    'Overview',
    'Detailed',
    'Students',
    'Quizzes',
    'Activity',
  ];

  int _tab = 0;
  bool _exporting = false;

  Future<void> _refresh() async {
    setState(() {
      _stream = _repository.watch();
    });
    await Future<void>.delayed(const Duration(milliseconds: 700));
  }

  void _selectTab(int index) => setState(() => _tab = index);

  /// Export Report — the same styled Excel workbook the website
  /// downloads (Student Progress, Summary and Quiz Analytics sheets),
  /// saved into the phone's Downloads folder.
  Future<void> _exportReport(TeacherProgressData data) async {
    if (_exporting) return;

    setState(() => _exporting = true);

    try {
      // Let the "Exporting..." state paint before the workbook is built.
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final bytes = TeacherProgressExcel.build(data);

      final saved = await ReportFileSaver.save(
        fileName: TeacherProgressExcel.fileName(),
        bytes: bytes,
        mimeType: TeacherProgressExcel.mimeType,
      );

      if (!mounted) return;
      _showSavedMessage(saved);
    } on FileSaveException catch (error) {
      if (!mounted || error.cancelled) return;
      AppSnackbar.showError(context, error.message);
    } catch (_) {
      if (!mounted) return;
      AppSnackbar.showError(context, 'Could not export the report.');
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  void _showSavedMessage(SavedFile saved) {
    final messenger = ScaffoldMessenger.of(context);

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 110),
          duration: const Duration(seconds: 8),
          backgroundColor: _kEmerald700,
          content: Text('Report saved to ${saved.location}'),
          action: saved.uri == null
              ? null
              : SnackBarAction(
            label: 'Open',
            textColor: Colors.white,
            onPressed: () async {
              final opened = await ReportFileSaver.open(
                uri: saved.uri!,
                mimeType: TeacherProgressExcel.mimeType,
              );

              if (!opened && mounted) {
                AppSnackbar.showInfo(
                  context,
                  'No app found to open Excel files. '
                      'Find the report in your Downloads folder.',
                );
              }
            },
          ),
        ),
      );
  }

  void _websiteOnly(String what) {
    AppSnackbar.showInfo(context, '$what is available on the website.');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      extendBody: true,
      backgroundColor: _kEmerald50,
      body: Stack(
        children: [
          Positioned.fill(
            child: WebsiteFloatingDoodles(
              layout: kWebsiteDoodleLayout.take(11).toList(),
              isDark: isDark,
              baseOpacity: kDoodleBaseOpacityVisible,
              mascotColor: kMascotColorEmerald,
              // Website: from-green-50 via-emerald-50/30 to-lime-50.
              lightGradientColors: const [
                Color(0xFFF0FDF4),
                Color(0xFFF3FCF7),
                Color(0xFFF7FEE7),
              ],
            ),
          ),
          SafeArea(
            bottom: false,
            child: StreamBuilder<TeacherProgressState>(
              stream: _stream,
              builder: (context, snapshot) {
                final state = snapshot.data;
                final failed = snapshot.hasError && state == null;

                return RefreshIndicator(
                  color: _kEmerald600,
                  onRefresh: _refresh,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(
                      parent: BouncingScrollPhysics(),
                    ),
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 130),
                    children: [
                      const _BackButton(),
                      const SizedBox(height: 14),
                      _Hero(
                        subjects: state?.data.subjects ?? const [],
                        exporting: _exporting,
                        canExport:
                        state != null && !state.isLoading && !_exporting,
                        onExport: state == null
                            ? null
                            : () => _exportReport(state.data),
                      ),
                      const SizedBox(height: 18),
                      if (failed)
                        _ErrorBlock(
                          message: '${snapshot.error}',
                          onRetry: _refresh,
                        )
                      else if (state == null || state.isLoading)
                        const _LoadingBlock(text: 'Loading student data...')
                      else
                        ..._content(state),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
      // Same floating bottom bar as the rest of the portal (Home is the
      // tab Track Progress belongs to).
      bottomNavigationBar: StudentBottomNav(
        selectedIndex: 0,
        onSelected: (index) {
          StudentTabController.instance.requestTab(index);
          Navigator.of(context).popUntil((route) => route.isFirst);
        },
      ),
    );
  }

  List<Widget> _content(TeacherProgressState state) {
    final data = state.data;

    return [
      _SummaryGrid(data: data),
      const SizedBox(height: 18),
      if (data.students.isEmpty)
        _NoStudentsCard(
          onAssign: () => _websiteOnly('Assigning practicals'),
        )
      else ...[
        _TabBar(
          titles: _tabTitles,
          selected: _tab,
          onSelected: _selectTab,
        ),
        const SizedBox(height: 16),
        KeyedSubtree(
          key: ValueKey(_tab),
          child: switch (_tab) {
            0 => _OverviewTab(data: data),
            1 => _DetailedTab(data: data),
            2 => _StudentsTab(data: data),
            3 => _QuizzesTab(
              state: state,
              onCreateQuiz: () => _websiteOnly('Creating quizzes'),
            ),
            _ => _ActivityTab(state: state),
          },
        ),
      ],
    ];
  }
}

// ============================================================
// SHARED STYLE
// ============================================================

const Color _kEmerald50 = Color(0xFFECFDF5);
const Color _kEmerald100 = Color(0xFFD1FAE5);
const Color _kEmerald300 = Color(0xFF6EE7B7);
const Color _kEmerald500 = Color(0xFF10B981);
const Color _kEmerald600 = Color(0xFF059669);
const Color _kEmerald700 = Color(0xFF047857);

const Color _kAmber500 = Color(0xFFF59E0B);
const Color _kRed500 = Color(0xFFEF4444);
const Color _kBlue500 = Color(0xFF3B82F6);
const Color _kBlue600 = Color(0xFF2563EB);
const Color _kPurple500 = Color(0xFFA855F7);
const Color _kOrange600 = Color(0xFFEA580C);

TextStyle _text(
    BuildContext context, {
      double size = 14,
      FontWeight weight = FontWeight.w500,
      Color? color,
      double? height,
    }) {
  return AppTextStyles.bodyMedium.copyWith(
    fontSize: size,
    fontWeight: weight,
    height: height,
    color: color ?? Theme.of(context).colorScheme.onSurface,
  );
}

Color _muted(BuildContext context) =>
    Theme.of(context).colorScheme.onSurfaceVariant;

/// Website colours for an average mark / score.
Color _scoreColor(int value) {
  if (value >= 85) return _kEmerald600;
  if (value >= 70) return _kBlue600;
  return _kOrange600;
}

// ============================================================
// PANELS, BADGES
// ============================================================

class _Panel extends StatelessWidget {
  const _Panel({
    required this.title,
    required this.child,
    this.subtitle,
    this.icon,
    this.iconColor = _kEmerald500,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final Color iconColor;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _kEmerald100),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (icon != null) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: Icon(icon, size: 20, color: iconColor),
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Text(
                  title,
                  style: _text(context, size: 16, weight: FontWeight.w700),
                ),
              ),
            ],
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 3),
            Text(
              subtitle!,
              style: _text(
                context,
                size: 12.5,
                color: _muted(context),
              ),
            ),
          ],
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(
      this.text, {
        required this.background,
        required this.foreground,
        this.icon,
        this.outlined = false,
      });

  final String text;
  final Color background;
  final Color foreground;
  final IconData? icon;
  final bool outlined;

  /// Website `variant="outline"` badge (class / subject).
  factory _Badge.outline(BuildContext context, String text) {
    return _Badge(
      text,
      background: Colors.transparent,
      foreground: Theme.of(context).colorScheme.onSurface,
      outlined: true,
    );
  }

  factory _Badge.emerald(String text, {IconData? icon}) => _Badge(
    text,
    background: const Color(0xFFD1FAE5),
    foreground: const Color(0xFF047857),
    icon: icon,
  );

  factory _Badge.amber(String text, {IconData? icon}) => _Badge(
    text,
    background: const Color(0xFFFEF3C7),
    foreground: const Color(0xFFB45309),
    icon: icon,
  );

  factory _Badge.red(String text) => _Badge(
    text,
    background: const Color(0xFFFEE2E2),
    foreground: const Color(0xFFB91C1C),
  );

  factory _Badge.gray(String text) => _Badge(
    text,
    background: const Color(0xFFF3F4F6),
    foreground: const Color(0xFF4B5563),
  );

  factory _Badge.blue(String text) => _Badge(
    text,
    background: const Color(0xFFDBEAFE),
    foreground: const Color(0xFF1D4ED8),
  );

  factory _Badge.orange(String text) => _Badge(
    text,
    background: const Color(0xFFFFEDD5),
    foreground: const Color(0xFFC2410C),
  );

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
        border: outlined
            ? Border.all(color: Theme.of(context).dividerColor)
            : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: foreground),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              text,
              style: _text(
                context,
                size: 12,
                weight: FontWeight.w700,
                color: foreground,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LabeledValue extends StatelessWidget {
  const _LabeledValue({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: _text(context, size: 11, color: _muted(context)),
        ),
        const SizedBox(height: 5),
        child,
      ],
    );
  }
}

class _ProgressBar extends StatelessWidget {
  const _ProgressBar({required this.value, required this.color});

  /// 0 – 100
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: LinearProgressIndicator(
        value: (value / 100).clamp(0.0, 1.0),
        minHeight: 8,
        color: color,
        backgroundColor: color.withValues(alpha: 0.16),
      ),
    );
  }
}

class _LoadingBlock extends StatelessWidget {
  const _LoadingBlock({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 44),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(
            width: 26,
            height: 26,
            child: CircularProgressIndicator(
              strokeWidth: 3,
              color: _kEmerald600,
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              text,
              style: _text(context, color: _muted(context)),
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorBlock extends StatelessWidget {
  const _ErrorBlock({required this.message, required this.onRetry});

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      title: 'Unable to load progress',
      icon: Icons.cloud_off_rounded,
      iconColor: _kRed500,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            message,
            style: _text(context, size: 12.5, color: _muted(context)),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: onRetry,
            style: FilledButton.styleFrom(backgroundColor: _kEmerald600),
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Try again'),
          ),
        ],
      ),
    );
  }
}

class _EmptyBlock extends StatelessWidget {
  const _EmptyBlock({
    required this.icon,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 18),
      child: Column(
        children: [
          Icon(icon, size: 44, color: _muted(context).withValues(alpha: 0.45)),
          const SizedBox(height: 10),
          Text(
            title,
            textAlign: TextAlign.center,
            style: _text(context, size: 15, weight: FontWeight.w700),
          ),
          if (message != null) ...[
            const SizedBox(height: 5),
            Text(
              message!,
              textAlign: TextAlign.center,
              style: _text(context, size: 12.5, color: _muted(context)),
            ),
          ],
          if (actionLabel != null) ...[
            const SizedBox(height: 14),
            FilledButton(
              onPressed: onAction,
              style: FilledButton.styleFrom(backgroundColor: _kEmerald600),
              child: Text(actionLabel!),
            ),
          ],
        ],
      ),
    );
  }
}

// ============================================================
// TOP: back button, hero, summary cards, tab bar
// ============================================================

class _BackButton extends StatelessWidget {
  const _BackButton();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Material(
        color: Colors.white.withValues(alpha: 0.75),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: _kEmerald300),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => Navigator.of(context).maybePop(),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.arrow_back_rounded,
                  size: 18,
                  color: _kEmerald700,
                ),
                const SizedBox(width: 8),
                Text(
                  'Back to Dashboard',
                  style: _text(
                    context,
                    size: 13.5,
                    weight: FontWeight.w700,
                    color: _kEmerald700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({
    required this.subjects,
    required this.exporting,
    required this.canExport,
    required this.onExport,
  });

  final List<String> subjects;
  final bool exporting;
  final bool canExport;
  final VoidCallback? onExport;

  /// Website: from-green-600 via-emerald-600 to-teal-600.
  static const List<Color> _gradient = [
    Color(0xFF16A34A),
    Color(0xFF059669),
    Color(0xFF0D9488),
  ];

  @override
  Widget build(BuildContext context) {
    final subtitle = 'Monitor practical completions, quiz performance, and '
        'activity${subjects.isNotEmpty ? ' — ${subjects.join(', ')}' : ''}';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: _gradient,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: _gradient.last.withValues(alpha: 0.35),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 2),
                child: Icon(Icons.trending_up_rounded,
                    size: 28, color: Colors.white),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Track Student Progress',
                  style: _text(
                    context,
                    size: 23,
                    weight: FontWeight.w800,
                    color: Colors.white,
                    height: 1.2,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: _text(
              context,
              size: 13.5,
              color: Colors.white.withValues(alpha: 0.88),
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: canExport ? onExport : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: _kEmerald700,
              disabledBackgroundColor: Colors.white,
              disabledForegroundColor: _kEmerald700.withValues(alpha: 0.7),
              elevation: 3,
              padding:
              const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              textStyle: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
            ),
            icon: exporting
                ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: _kEmerald700,
              ),
            )
                : const Icon(Icons.download_rounded, size: 18),
            label: Text(exporting ? 'Exporting...' : 'Export Report'),
          ),
        ],
      ),
    );
  }
}

class _SummaryGrid extends StatelessWidget {
  const _SummaryGrid({required this.data});

  final TeacherProgressData data;

  @override
  Widget build(BuildContext context) {
    final cards = [
      _SummaryCard(
        label: 'Total Students',
        value: '${data.students.length}',
        sub: 'Assigned to you',
        icon: Icons.groups_2_outlined,
        color: _kEmerald500,
      ),
      _SummaryCard(
        label: 'Avg Completion',
        value: '${data.avgCompletionRate}%',
        sub: '${data.completed}/${data.totalAssigned} practicals',
        icon: Icons.check_circle_outline_rounded,
        color: _kBlue500,
      ),
      _SummaryCard(
        label: 'Avg Score',
        value: '${data.avgMarks}%',
        sub: 'Overall performance',
        icon: Icons.workspace_premium_outlined,
        color: _kAmber500,
      ),
      _SummaryCard(
        label: 'Quiz Avg Score',
        value: '${data.overallAvgQuizScore}%',
        sub: '${data.totalQuizAttempts} quiz attempts',
        icon: Icons.psychology_outlined,
        color: _kPurple500,
      ),
    ];

    return Column(
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: cards[0]),
              const SizedBox(width: 12),
              Expanded(child: cards[1]),
            ],
          ),
        ),
        const SizedBox(height: 12),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: cards[2]),
              const SizedBox(width: 12),
              Expanded(child: cards[3]),
            ],
          ),
        ),
      ],
    );
  }
}

/// Website summary card: white card with a coloured left border.
class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.label,
    required this.value,
    required this.sub,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final String sub;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: theme.colorScheme.surface.withValues(alpha: 0.95),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 12,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(width: 4, color: color),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            label,
                            style: _text(
                              context,
                              size: 12.5,
                              color: _muted(context),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Icon(icon, size: 20, color: color),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      value,
                      style: _text(
                        context,
                        size: 25,
                        weight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      sub,
                      style: _text(
                        context,
                        size: 11.5,
                        color: _muted(context),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A white card with no header (website: the plain empty-state Card).
class _PlainCard extends StatelessWidget {
  const _PlainCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _kEmerald100),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _NoStudentsCard extends StatelessWidget {
  const _NoStudentsCard({required this.onAssign});

  final VoidCallback onAssign;

  @override
  Widget build(BuildContext context) {
    return _PlainCard(
      child: _EmptyBlock(
        icon: Icons.groups_2_outlined,
        title: 'No Students Found',
        message: 'No practicals have been assigned to any students yet.',
        actionLabel: 'Assign First Practical',
        onAction: onAssign,
      ),
    );
  }
}

class _TabBar extends StatefulWidget {
  const _TabBar({
    required this.titles,
    required this.selected,
    required this.onSelected,
  });

  final List<String> titles;
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  State<_TabBar> createState() => _TabBarState();
}

class _TabBarState extends State<_TabBar> {
  final ScrollController _controller = ScrollController();
  late final List<GlobalKey> _keys =
  List.generate(widget.titles.length, (_) => GlobalKey());

  @override
  void didUpdateWidget(covariant _TabBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selected != widget.selected) _revealSelected();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Slides the tab strip so the chosen tab is fully visible — only the
  /// strip itself scrolls, never the page.
  void _revealSelected() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_controller.hasClients) return;

      final object = _keys[widget.selected].currentContext?.findRenderObject();
      if (object == null) return;

      final viewport = RenderAbstractViewport.maybeOf(object);
      if (viewport == null) return;

      final target = viewport.getOffsetToReveal(object, 0.5).offset;
      final position = _controller.position;

      _controller.animateTo(
        math.max(
          position.minScrollExtent,
          math.min(position.maxScrollExtent, target),
        ),
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final titles = widget.titles;
    final selected = widget.selected;

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _kEmerald100),
      ),
      child: SingleChildScrollView(
        controller: _controller,
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        child: Row(
          children: [
            for (var i = 0; i < titles.length; i++)
              Padding(
                padding: EdgeInsets.only(right: i == titles.length - 1 ? 0 : 4),
                child: GestureDetector(
                  key: _keys[i],
                  behavior: HitTestBehavior.opaque,
                  onTap: () => widget.onSelected(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: selected == i ? _kEmerald600 : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (titles[i] == 'Quizzes') ...[
                          Icon(
                            Icons.psychology_outlined,
                            size: 17,
                            color: selected == i
                                ? Colors.white
                                : theme.colorScheme.onSurface,
                          ),
                          const SizedBox(width: 5),
                        ],
                        Text(
                          titles[i],
                          style: _text(
                            context,
                            size: 13.5,
                            weight: FontWeight.w700,
                            color: selected == i
                                ? Colors.white
                                : theme.colorScheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// OVERVIEW TAB
// ============================================================

class _OverviewTab extends StatelessWidget {
  const _OverviewTab({required this.data});

  final TeacherProgressData data;

  @override
  Widget build(BuildContext context) {
    final students = data.students;
    final names = [for (final s in students) s.firstName];

    final pieSlices = [
      ProgressSlice(
        name: 'Completed',
        value: data.completed,
        color: _kEmerald500,
      ),
      ProgressSlice(
        name: 'In Progress',
        value: data.inProgress,
        color: _kAmber500,
      ),
      ProgressSlice(
        name: 'Pending',
        value: data.pending,
        color: _kRed500,
      ),
    ];

    return Column(
      children: [
        _Panel(
          title: 'Practical Completion per Student',
          subtitle: 'Completed vs Pending vs In Progress',
          child: GroupedBarChart(
            categories: names,
            series: [
              ProgressSeries(
                name: 'Completed',
                color: _kEmerald500,
                values: [for (final s in students) s.completed],
              ),
              ProgressSeries(
                name: 'In Progress',
                color: _kAmber500,
                values: [for (final s in students) s.inProgress],
              ),
              ProgressSeries(
                name: 'Pending',
                color: _kRed500,
                values: [for (final s in students) s.pending],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _Panel(
          title: 'Average Marks per Student',
          subtitle: 'Marks from completed practicals',
          child: ProgressLineChart(
            categories: names,
            fixedMax: 100,
            series: [
              ProgressSeries(
                name: 'Avg Marks (%)',
                color: _kBlue500,
                values: [for (final s in students) s.averageMarks],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _Panel(
          title: 'Overall Status Distribution',
          subtitle: 'All practical assignments',
          child: ProgressPieChart(slices: pieSlices),
        ),
        const SizedBox(height: 16),
        _Panel(
          title: 'Quick Statistics',
          subtitle: 'Key performance indicators',
          child: Column(
            children: [
              _StatBar(
                label: 'Completion Rate',
                value: data.avgCompletionRate,
                color: _kEmerald600,
              ),
              const SizedBox(height: 16),
              _StatBar(
                label: 'Avg Performance',
                value: data.avgMarks,
                color: _kBlue600,
              ),
              const SizedBox(height: 16),
              Divider(color: Theme.of(context).dividerColor, height: 1),
              const SizedBox(height: 12),
              _StatLine(
                label: 'Total Assigned',
                value: data.totalAssigned,
                color: Theme.of(context).colorScheme.onSurface,
              ),
              _StatLine(
                label: 'Completed',
                value: data.completed,
                color: _kEmerald600,
              ),
              _StatLine(
                label: 'In Progress',
                value: data.inProgress,
                color: const Color(0xFFD97706),
              ),
              _StatLine(
                label: 'Pending',
                value: data.pending,
                color: const Color(0xFFDC2626),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StatBar extends StatelessWidget {
  const _StatBar({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: _text(context, weight: FontWeight.w600)),
            Text(
              '$value%',
              style: _text(
                context,
                weight: FontWeight.w800,
                color: color,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        _ProgressBar(value: value, color: color),
      ],
    );
  }
}

class _StatLine extends StatelessWidget {
  const _StatLine({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: _text(context, color: _muted(context))),
          Text(
            '$value',
            style: _text(context, weight: FontWeight.w700, color: color),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// DETAILED TAB — Student-Wise Practical Progress
// ============================================================

class _DetailedTab extends StatelessWidget {
  const _DetailedTab({required this.data});

  final TeacherProgressData data;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      title: 'Student-Wise Practical Progress',
      subtitle: 'Practical assignments given by you',
      child: Column(
        children: [
          for (var i = 0; i < data.students.length; i++) ...[
            if (i > 0) const SizedBox(height: 12),
            _StudentDetailCard(student: data.students[i], index: i),
          ],
        ],
      ),
    );
  }
}

class _StudentDetailCard extends StatelessWidget {
  const _StudentDetailCard({required this.student, required this.index});

  final StudentProgress student;
  final int index;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final marksText =
    student.averageMarks > 0 ? '${student.averageMarks}%' : '—';

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 280 + math.min(index, 6) * 50),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset((1 - t) * -14, 0),
          child: child,
        ),
      ),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: _kEmerald50.withValues(
            alpha: theme.brightness == Brightness.dark ? 0.06 : 0.55,
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _kEmerald100),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        student.studentName,
                        style: _text(
                          context,
                          size: 15,
                          weight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Roll No: ${student.rollNumber}',
                        style: _text(
                          context,
                          size: 12.5,
                          color: _muted(context),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _Badge.outline(context, student.studentClass),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _LabeledValue(
                    label: 'Assigned',
                    child: Text(
                      '${student.totalAssigned}',
                      style: _text(context, size: 15, weight: FontWeight.w700),
                    ),
                  ),
                ),
                Expanded(
                  child: _LabeledValue(
                    label: 'Completed',
                    child: _Badge.emerald('${student.completed}'),
                  ),
                ),
                Expanded(
                  child: _LabeledValue(
                    label: 'In Progress',
                    child: _Badge.amber('${student.inProgress}'),
                  ),
                ),
                Expanded(
                  child: _LabeledValue(
                    label: 'Pending',
                    child: _Badge.red('${student.pending}'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  'Avg Marks',
                  style: _text(context, size: 12, color: _muted(context)),
                ),
                const SizedBox(width: 8),
                Text(
                  marksText,
                  style: _text(
                    context,
                    size: 14,
                    weight: FontWeight.w800,
                    color: student.averageMarks > 0
                        ? _scoreColor(student.averageMarks)
                        : _muted(context),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _ProgressBar(
                    value: student.completionRate,
                    color: _kEmerald600,
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  width: 44,
                  child: Text(
                    '${student.completionRate}%',
                    textAlign: TextAlign.right,
                    style: _text(context, size: 13, weight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              'Completion',
              style: _text(context, size: 11, color: _muted(context)),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// STUDENTS TAB — Students Assigned to You
// ============================================================

class _StudentsTab extends StatelessWidget {
  const _StudentsTab({required this.data});

  final TeacherProgressData data;

  @override
  Widget build(BuildContext context) {
    final students = data.students;

    return _Panel(
      title: 'Students Assigned to You',
      subtitle: '${students.length} students',
      child: Column(
        children: [
          for (var i = 0; i < students.length; i++) ...[
            if (i > 0) const SizedBox(height: 12),
            _StudentRowCard(student: students[i], number: i + 1),
          ],
        ],
      ),
    );
  }
}

class _StudentRowCard extends StatelessWidget {
  const _StudentRowCard({required this.student, required this.number});

  final StudentProgress student;
  final int number;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _kEmerald50.withValues(
          alpha: theme.brightness == Brightness.dark ? 0.06 : 0.55,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _kEmerald100),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 30,
                height: 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _kEmerald100,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$number',
                  style: _text(
                    context,
                    size: 13,
                    weight: FontWeight.w800,
                    color: _kEmerald700,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      student.studentName,
                      style: _text(context, size: 15, weight: FontWeight.w700),
                    ),
                    if (student.studentEmail.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        student.studentEmail,
                        style: _text(
                          context,
                          size: 12.5,
                          color: _muted(context),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                flex: 5,
                child: _LabeledValue(
                  label: 'Roll Number',
                  child: Text(
                    student.rollNumber,
                    style: _text(context, size: 13.5, weight: FontWeight.w600),
                  ),
                ),
              ),
              Expanded(
                flex: 4,
                child: _LabeledValue(
                  label: 'Class',
                  child: _Badge.outline(context, student.studentClass),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _LabeledValue(
                  label: 'Practicals',
                  child: Text(
                    '${student.totalAssigned}',
                    style: _text(context, size: 15, weight: FontWeight.w700),
                  ),
                ),
              ),
              Expanded(
                child: _LabeledValue(
                  label: 'In Progress',
                  child: student.inProgress > 0
                      ? _Badge.amber('${student.inProgress}')
                      : _Badge.gray('${student.inProgress}'),
                ),
              ),
              Expanded(
                child: _LabeledValue(
                  label: 'Done',
                  child: student.completed > 0
                      ? _Badge.emerald('${student.completed}')
                      : _Badge.gray('${student.completed}'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ============================================================
// QUIZZES TAB — quiz analytics
// ============================================================

class _QuizzesTab extends StatelessWidget {
  const _QuizzesTab({required this.state, required this.onCreateQuiz});

  final TeacherProgressState state;
  final VoidCallback onCreateQuiz;

  @override
  Widget build(BuildContext context) {
    final data = state.data;

    if (state.isQuizLoading) {
      return const _LoadingBlock(text: 'Loading quiz analytics...');
    }

    if (data.quizStats.isEmpty) {
      return _PlainCard(
        child: _EmptyBlock(
          icon: Icons.psychology_outlined,
          title: 'No quizzes created yet',
          message: 'Create quizzes and assign them to see analytics here',
          actionLabel: 'Create First Quiz',
          onAction: onCreateQuiz,
        ),
      );
    }

    final scoreSlices = [
      ProgressSlice(
        name: 'High (≥85%)',
        value: data.highScorers,
        color: _kEmerald500,
      ),
      ProgressSlice(
        name: 'Mid (70–84%)',
        value: data.midScorers,
        color: _kAmber500,
      ),
      ProgressSlice(
        name: 'Low (<70%)',
        value: data.lowScorers,
        color: _kRed500,
      ),
    ];
    final noSubmissions = scoreSlices.every((s) => s.value == 0);

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _MiniStat(
                label: 'Total Quizzes',
                value: '${data.quizStats.length}',
                color: _kBlue500,
                textColor: _kBlue600,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _MiniStat(
                label: 'Total Attempts',
                value: '${data.totalQuizAttempts}',
                color: _kEmerald500,
                textColor: _kEmerald600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _MiniStat(
                label: 'Avg Quiz Score',
                value: '${data.overallAvgQuizScore}%',
                color: _kAmber500,
                textColor: const Color(0xFFD97706),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _MiniStat(
                label: 'High Scorers ≥85%',
                value: '${data.highScorers}',
                color: const Color(0xFF22C55E),
                textColor: const Color(0xFF16A34A),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _Panel(
          title: 'Attempts per Quiz',
          subtitle: 'Attempted vs pending across all quizzes',
          child: PairBarList(
            items: [
              for (final q in data.quizStats)
                PairBarItem(
                  label: q.title,
                  first: q.attempted,
                  second: q.pending,
                ),
            ],
            firstName: 'Attempted',
            firstColor: _kEmerald500,
            secondName: 'Pending',
            secondColor: _kAmber500,
          ),
        ),
        const SizedBox(height: 16),
        _Panel(
          title: 'Score Distribution',
          subtitle: 'All submitted quiz attempts',
          child: noSubmissions
              ? const _EmptyBlock(
            icon: Icons.description_outlined,
            title: 'No quiz submissions yet',
          )
              : ProgressPieChart(
            slices: scoreSlices,
            showValuesOnSlices: true,
          ),
        ),
        const SizedBox(height: 16),
        _Panel(
          title: 'Quiz-wise Breakdown',
          subtitle: 'Detailed stats for each quiz',
          child: Column(
            children: [
              for (var i = 0; i < data.quizStats.length; i++) ...[
                if (i > 0) const SizedBox(height: 12),
                _QuizCard(stat: data.quizStats[i]),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({
    required this.label,
    required this.value,
    required this.color,
    required this.textColor,
  });

  final String label;
  final String value;
  final Color color;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: theme.colorScheme.surface.withValues(alpha: 0.95),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(width: 4, color: color),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: _text(
                          context,
                          size: 12,
                          color: _muted(context),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        value,
                        style: _text(
                          context,
                          size: 24,
                          weight: FontWeight.w800,
                          color: textColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuizCard extends StatelessWidget {
  const _QuizCard({required this.stat});

  final QuizStat stat;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final avgColor = stat.avgScore >= 85
        ? _kEmerald600
        : stat.avgScore >= 70
        ? _kBlue600
        : stat.avgScore > 0
        ? _kOrange600
        : _muted(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _kEmerald50.withValues(
          alpha: theme.brightness == Brightness.dark ? 0.06 : 0.55,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _kEmerald100),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  stat.title,
                  style: _text(context, size: 15, weight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 8),
              _Badge.outline(context, stat.subject),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _LabeledValue(
                  label: 'Assigned',
                  child: Text(
                    '${stat.assignedCount}',
                    style: _text(context, size: 15, weight: FontWeight.w700),
                  ),
                ),
              ),
              Expanded(
                child: _LabeledValue(
                  label: 'Attempted',
                  child: _Badge.blue('${stat.attempted}'),
                ),
              ),
              Expanded(
                child: _LabeledValue(
                  label: 'Pending',
                  child: _Badge.orange('${stat.pending}'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _LabeledValue(
                  label: 'Avg Score',
                  child: Text(
                    stat.avgScore > 0 ? '${stat.avgScore}%' : '—',
                    style: _text(
                      context,
                      size: 15,
                      weight: FontWeight.w800,
                      color: avgColor,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: _LabeledValue(
                  label: 'High ≥85%',
                  child: _Badge.emerald('${stat.highScorers}'),
                ),
              ),
              Expanded(
                child: _LabeledValue(
                  label: 'Low <70%',
                  child: _Badge.red('${stat.lowScorers}'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ============================================================
// ACTIVITY TAB
// ============================================================

class _ActivityTab extends StatelessWidget {
  const _ActivityTab({required this.state});

  final TeacherProgressState state;

  @override
  Widget build(BuildContext context) {
    final data = state.data;
    final trend = data.activityTrend;

    return Column(
      children: [
        _Panel(
          title: 'Activity Trend — Last 14 Days',
          subtitle: 'Practicals started vs completed per day',
          icon: Icons.trending_up_rounded,
          iconColor: _kEmerald500,
          child: ProgressLineChart(
            categories: [for (final d in trend) d.label],
            pointSpacing: 46,
            series: [
              ProgressSeries(
                name: 'Started',
                color: _kAmber500,
                values: [for (final d in trend) d.started],
              ),
              ProgressSeries(
                name: 'Completed',
                color: _kEmerald500,
                values: [for (final d in trend) d.completed],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _Panel(
          title: 'Recent Student Activity',
          subtitle: 'Live feed from your students',
          icon: Icons.show_chart_rounded,
          iconColor: _kBlue500,
          child: state.isActivityLoading
              ? const _LoadingBlock(text: 'Loading activity...')
              : data.activity.isEmpty
              ? const _EmptyBlock(
            icon: Icons.show_chart_rounded,
            title: 'No activity recorded yet.',
          )
              : Column(
            children: [
              for (var i = 0;
              i < data.activity.length && i < 50;
              i++) ...[
                if (i > 0) const SizedBox(height: 10),
                _ActivityCard(entry: data.activity[i]),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _ActivityCard extends StatelessWidget {
  const _ActivityCard({required this.entry});

  final ActivityEntry entry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final when = entry.timestamp == null
        ? '—'
        : formatProgressWhen(entry.timestamp!);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _kEmerald50.withValues(
          alpha: theme.brightness == Brightness.dark ? 0.06 : 0.55,
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _kEmerald100),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  entry.studentName,
                  style: _text(context, size: 14.5, weight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                when,
                style: _text(context, size: 11.5, color: _muted(context)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              entry.completed
                  ? _Badge.emerald(
                'Completed',
                icon: Icons.check_circle_outline_rounded,
              )
                  : _Badge.amber(
                'Started',
                icon: Icons.play_circle_outline_rounded,
              ),
              _Badge.outline(
                context,
                entry.subject.isEmpty ? '—' : entry.subject,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            entry.practicalTitle.isEmpty ? '—' : entry.practicalTitle,
            style: _text(context, size: 13, color: _muted(context)),
          ),
        ],
      ),
    );
  }
}
