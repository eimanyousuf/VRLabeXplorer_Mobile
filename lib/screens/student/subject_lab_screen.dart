import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../core/constants/app_colors.dart';
import '../../core/navigation/student_tab_controller.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/lucide_doodle_icons.dart';
import '../../core/widgets/practical_illustration.dart';
import '../../core/widgets/student_bottom_nav.dart';
import '../../models/student_practical.dart';
import '../../repositories/practical_repository.dart';
import 'lab_details_screen.dart';

/// Which of the three lab "worlds" this screen shows — mirrors the
/// website's three near-identical pages (StudentPhysicsLab.tsx /
/// StudentChemistryLab.tsx / StudentBiologyLab.tsx), each with its own
/// color identity, copy and ambient animation, kept together here as one
/// parameterized screen instead of three duplicated files.
enum LabSubject { physics, chemistry, biology }

/// Maps a practical's `subject` string (as stored in Firestore, e.g.
/// `'Biology'`) to the matching [LabSubject], so screens elsewhere in
/// the app (like the dashboard's practicals list) can jump straight
/// into that subject's lab screen. Returns null for anything that
/// isn't one of the three known subjects.
LabSubject? labSubjectFromString(String subject) {
  switch (subject.trim().toLowerCase()) {
    case 'physics':
      return LabSubject.physics;
    case 'chemistry':
      return LabSubject.chemistry;
    case 'biology':
      return LabSubject.biology;
    default:
      return null;
  }
}

class _SubjectConfig {
  const _SubjectConfig({
    required this.subject,
    required this.title,
    required this.tagline,
    required this.icon,
    required this.pageBgGradient,
    required this.heroGradient,
    required this.miniIconColor,
    required this.backLinkColor,
    required this.badgeBorder,
    required this.badgeText,
    required this.badgeBg,
    required this.primaryButton,
    required this.primaryButtonPressed,
    required this.outlineBorder,
    required this.outlineText,
    required this.loadingColor,
    required this.loadingText,
    required this.emptyIconColor,
    required this.emptyText,
    required this.ambient,
  });

  final String subject;
  final String title;
  final String tagline;
  final IconData icon;
  final List<Color> pageBgGradient;
  final List<Color> heroGradient;
  final Color miniIconColor;
  final Color backLinkColor;
  final Color badgeBorder;
  final Color badgeText;
  final Color badgeBg;
  final Color primaryButton;
  final Color primaryButtonPressed;
  final Color outlineBorder;
  final Color outlineText;
  final Color loadingColor;
  final String loadingText;
  final Color emptyIconColor;
  final String emptyText;
  final _AmbientKind ambient;
}

enum _AmbientKind { sparks, bubbles, leaves }

const Map<LabSubject, _SubjectConfig> _kSubjectConfigs = {
  LabSubject.physics: _SubjectConfig(
    subject: 'Physics',
    title: 'Physics Lab',
    tagline: "Forces, motion & energy — bend the rules of reality.",
    icon: Icons.bolt_rounded,
    pageBgGradient: [
      Color(0xFFEFF6FF), // blue-50
      Color(0xFFEEF2FF), // indigo-50
      Color(0xFFF5F3FF), // violet-50
    ],
    heroGradient: [
      Color(0xFF2563EB), // blue-600
      Color(0xFF4F46E5), // indigo-600
      Color(0xFF6D28D9), // violet-700
    ],
    miniIconColor: Color(0xFFFDE68A), // yellow-200
    backLinkColor: Color(0xFF2563EB), // blue-600
    badgeBorder: Color(0xFF93C5FD), // blue-300
    badgeText: Color(0xFF1D4ED8), // blue-700
    badgeBg: Color(0xFFEFF6FF), // blue-50
    primaryButton: Color(0xFF3B82F6), // blue-500
    primaryButtonPressed: Color(0xFF60A5FA), // blue-400
    outlineBorder: Color(0xFFBFDBFE), // blue-200
    outlineText: Color(0xFF1D4ED8), // blue-700
    loadingColor: Color(0xFF3B82F6), // blue-500
    loadingText: 'Charging up the lab...',
    emptyIconColor: Color(0xFF93C5FD), // blue-300
    emptyText: 'No Physics practicals assigned yet',
    ambient: _AmbientKind.sparks,
  ),
  LabSubject.chemistry: _SubjectConfig(
    subject: 'Chemistry',
    title: 'Chemistry Lab',
    tagline: 'Mix, react & transform — where reactions come alive.',
    icon: Icons.science_rounded,
    pageBgGradient: [
      Color(0xFFFFF7ED), // orange-50
      Color(0xFFFFF1F2), // rose-50
      Color(0xFFFDF2F8), // pink-50
    ],
    heroGradient: [
      Color(0xFFF97316), // orange-500
      Color(0xFFEC4899), // pink-500
      Color(0xFFE11D48), // rose-600
    ],
    miniIconColor: Color(0xFFFEF9C3), // yellow-100
    backLinkColor: Color(0xFFE11D48), // rose-600
    badgeBorder: Color(0xFFFDA4AF), // rose-300
    badgeText: Color(0xFFBE123C), // rose-700
    badgeBg: Color(0xFFFFF1F2), // rose-50
    primaryButton: Color(0xFFF97316), // orange-500
    primaryButtonPressed: Color(0xFFFB923C), // orange-400
    outlineBorder: Color(0xFFFECDD3), // rose-200
    outlineText: Color(0xFFBE123C), // rose-700
    loadingColor: Color(0xFFF43F5E), // rose-500
    loadingText: 'Mixing the beakers...',
    emptyIconColor: Color(0xFFFDA4AF), // rose-300
    emptyText: 'No Chemistry practicals assigned yet',
    ambient: _AmbientKind.bubbles,
  ),
  LabSubject.biology: _SubjectConfig(
    subject: 'Biology',
    title: 'Biology Lab',
    tagline: 'Cells, life & nature — explore what makes things tick.',
    icon: Icons.biotech_rounded,
    pageBgGradient: [
      Color(0xFFECFDF5), // emerald-50
      Color(0xFFF0FDFA), // teal-50
      Color(0xFFF0FDF4), // green-50
    ],
    heroGradient: [
      Color(0xFF10B981), // emerald-500
      Color(0xFF16A34A), // green-600
      Color(0xFF0D9488), // teal-600
    ],
    miniIconColor: Color(0xFFECFCCB), // lime-100
    backLinkColor: Color(0xFF059669), // emerald-600
    badgeBorder: Color(0xFF6EE7B7), // emerald-300
    badgeText: Color(0xFF047857), // emerald-700
    badgeBg: Color(0xFFECFDF5), // emerald-50
    primaryButton: Color(0xFF10B981), // emerald-500
    primaryButtonPressed: Color(0xFF34D399), // emerald-400
    outlineBorder: Color(0xFFA7F3D0), // emerald-200
    outlineText: Color(0xFF047857), // emerald-700
    loadingColor: Color(0xFF10B981), // emerald-500
    loadingText: 'Growing the culture...',
    emptyIconColor: Color(0xFF6EE7B7), // emerald-300
    emptyText: 'No Biology practicals assigned yet',
    ambient: _AmbientKind.leaves,
  ),
};

// Status-badge colors — shared across all three subject pages on the
// website (getStatusBadge is identical in every file).
const Color _kCompletedBg = Color(0xFFD1FAE5);
const Color _kCompletedText = Color(0xFF047857);
const Color _kCompletedBorder = Color(0xFFA7F3D0);

const Color _kInProgressBg = Color(0xFFE0F2FE);
const Color _kInProgressText = Color(0xFF0369A1);
const Color _kInProgressBorder = Color(0xFFBAE6FD);

const Color _kPendingBg = Color(0xFFFEF3C7);
const Color _kPendingText = Color(0xFFB45309);
const Color _kPendingBorder = Color(0xFFFDE68A);

class SubjectLabScreen extends StatefulWidget {
  const SubjectLabScreen({super.key, required this.subject});

  final LabSubject subject;

  @override
  State<SubjectLabScreen> createState() => _SubjectLabScreenState();
}

class _SubjectLabScreenState extends State<SubjectLabScreen> {
  final PracticalRepository _repository = PracticalRepository();

  /// One live subscription for the life of the screen (not one per rebuild).
  late final Stream<List<StudentPractical>> _practicalsStream =
  _repository.watchAssignedPracticals();

  String? _startingId;

  _SubjectConfig get _config => _kSubjectConfigs[widget.subject]!;

  List<StudentPractical> _filterForSubject(
      List<StudentPractical> practicals,
      ) {
    return practicals
        .where(
          (p) =>
      p.subject.trim().toLowerCase() ==
          _config.subject.toLowerCase(),
    )
        .toList();
  }

  Future<void> _handleStart(StudentPractical practical) async {
    setState(() => _startingId = practical.id);

    try {
      if (practical.isPending) {
        try {
          await _repository.startPractical(practical);
        } catch (_) {
          // Non-fatal — matches the website's "log but keep going"
          // handling: the student still gets into the practical even
          // if the status update failed to write.
        }
      }

      if (!mounted) return;

      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => LabDetailsScreen(practical: practical),
        ),
      );
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'Something went wrong opening this practical. Please try again.',
          ),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _startingId = null);
      }
    }
  }

  Future<void> _handleReview(StudentPractical practical) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => LabDetailsScreen(practical: practical),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final config = _config;

    return Scaffold(
      backgroundColor: config.pageBgGradient.first,
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: config.pageBgGradient,
          ),
        ),
        child: Stack(
          children: [
            Positioned.fill(child: _AmbientField(kind: config.ambient)),
            SafeArea(
              bottom: false,
              child: StreamBuilder<List<StudentPractical>>(
                stream: _practicalsStream,
                builder: (context, snapshot) {
                  final isLoading =
                      snapshot.connectionState == ConnectionState.waiting &&
                          !snapshot.hasData;

                  final practicals = _filterForSubject(
                    snapshot.data ?? const [],
                  );

                  final completedCount = practicals
                      .where((p) => p.isCompleted)
                      .length;

                  return CustomScrollView(
                    physics: const BouncingScrollPhysics(),
                    slivers: [
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                        sliver: SliverToBoxAdapter(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _BackLink(color: config.backLinkColor),
                              const SizedBox(height: 14),
                              _HeroBanner(
                                config: config,
                                completedCount: completedCount,
                                total: practicals.length,
                              ),
                              const SizedBox(height: 20),
                            ],
                          ),
                        ),
                      ),
                      if (isLoading)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: _LoadingView(config: config),
                        )
                      else if (practicals.isEmpty)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: _EmptyView(config: config),
                        )
                      else
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 125),
                          sliver: SliverList(
                            delegate: SliverChildBuilderDelegate((
                                context,
                                index,
                                ) {
                              final practical = practicals[index];

                              return Padding(
                                padding: const EdgeInsets.only(bottom: 14),
                                child: _PracticalCard(
                                  practical: practical,
                                  config: config,
                                  isStarting: _startingId == practical.id,
                                  onStart: () => _handleStart(practical),
                                  onReview: () => _handleReview(practical),
                                ),
                              );
                            }, childCount: practicals.length),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
      // Same floating bottom bar as the rest of the app, so the person
      // can jump straight to Home/AI/Profile from here instead of
      // having to back out to the Labs hub first. Tapping a tab
      // requests that tab on the StudentShell underneath (which is
      // always the bottom of the nav stack after sign-in) and pops
      // back to it.
      bottomNavigationBar: StudentBottomNav(
        selectedIndex: 1,
        onSelected: (index) {
          StudentTabController.instance.requestTab(index);
          Navigator.of(
            context,
          ).popUntil((route) => route.isFirst);
        },
      ),
    );
  }
}

class _BackLink extends StatelessWidget {
  const _BackLink({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => Navigator.of(context).maybePop(),
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.arrow_back_rounded, size: 17, color: color),
            const SizedBox(width: 6),
            Text(
              'All labs',
              style: AppTextStyles.labelMedium.copyWith(
                color: color,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroBanner extends StatelessWidget {
  const _HeroBanner({
    required this.config,
    required this.completedCount,
    required this.total,
  });

  final _SubjectConfig config;
  final int completedCount;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 15, 16, 15),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: config.heroGradient,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: config.heroGradient.last.withValues(alpha: 0.28),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            right: -14,
            bottom: -14,
            child: subjectLabIcon(
              config.subject,
              size: 90,
              color: Colors.white.withValues(alpha: 0.10),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Center(
                      child: subjectLabIcon(
                        config.subject,
                        size: 18,
                        color: config.miniIconColor,
                      ),
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      config.title,
                      style: AppTextStyles.headingSmall.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 18,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                config.tagline,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.bodySmall.copyWith(
                  color: Colors.white.withValues(alpha: 0.88),
                  fontSize: 12.5,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      '$completedCount/$total',
                      style: AppTextStyles.statMedium.copyWith(
                        color: Colors.white,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Completed',
                      style: AppTextStyles.labelSmall.copyWith(
                        color: Colors.white.withValues(alpha: 0.80),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    late final Color bg;
    late final Color text;
    late final Color border;
    late final String label;

    final normalized = status.trim().toLowerCase();

    if (normalized == 'completed') {
      bg = _kCompletedBg;
      text = _kCompletedText;
      border = _kCompletedBorder;
      label = 'Completed';
    } else if (normalized == 'in progress') {
      bg = _kInProgressBg;
      text = _kInProgressText;
      border = _kInProgressBorder;
      label = 'In Progress';
    } else {
      bg = _kPendingBg;
      text = _kPendingText;
      border = _kPendingBorder;
      label = 'Pending';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        border: Border.all(color: border),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        softWrap: false,
        style: AppTextStyles.labelSmall.copyWith(
          color: text,
          fontWeight: FontWeight.w700,
          fontSize: 11,
        ),
      ),
    );
  }
}

class _SubjectBadge extends StatelessWidget {
  const _SubjectBadge({required this.config});

  final _SubjectConfig config;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: config.badgeBg,
        border: Border.all(color: config.badgeBorder),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        config.subject,
        softWrap: false,
        style: AppTextStyles.labelSmall.copyWith(
          color: config.badgeText,
          fontWeight: FontWeight.w700,
          fontSize: 11,
        ),
      ),
    );
  }
}

class _PracticalCard extends StatelessWidget {
  const _PracticalCard({
    required this.practical,
    required this.config,
    required this.isStarting,
    required this.onStart,
    required this.onReview,
  });

  final StudentPractical practical;
  final _SubjectConfig config;
  final bool isStarting;
  final VoidCallback onStart;
  final VoidCallback onReview;

  @override
  Widget build(BuildContext context) {
    final hasPhoto = PracticalIllustration.hasPhotoOverride(
      practical.practicalTitle,
    );

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: config.badgeBorder.withValues(alpha: 0.35)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 14,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Top accent strip — same signature used on every other
          // subject-colored card in the app (hub cards, dashboard
          // practical cards).
          Container(
            height: 5,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: config.heroGradient,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: SizedBox(
                        width: 64,
                        height: 64,
                        child: hasPhoto
                            ? PracticalIllustration(
                          title: practical.practicalTitle,
                          borderRadius: BorderRadius.zero,
                        )
                            : Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: config.heroGradient,
                            ),
                          ),
                          child: Center(
                            child: subjectLabIcon(
                              config.subject,
                              size: 26,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Wrap(
                            spacing: 4,
                            runSpacing: 4,
                            children: [
                              _SubjectBadge(config: config),
                              _StatusChip(status: practical.status),
                            ],
                          ),
                          const SizedBox(height: 7),
                          SizedBox(
                            height: 36,
                            child: Align(
                              alignment: Alignment.topLeft,
                              child: Text(
                                practical.practicalTitle,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.bodySmall.copyWith(
                                  color: const Color(0xFF111827),
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13.5,
                                  height: 1.3,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Text(
                      practical.dueDate.isEmpty
                          ? 'Due: —'
                          : 'Due: ${practical.dueDate}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.caption.copyWith(fontSize: 11.5),
                    ),
                    if (practical.hasMarks) ...[
                      const Spacer(),
                      Text(
                        'Marks: ${practical.marksObtained}/100',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.success,
                          fontWeight: FontWeight.w700,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: _CardActionButton(
                    practical: practical,
                    config: config,
                    isStarting: isStarting,
                    onStart: onStart,
                    onReview: onReview,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CardActionButton extends StatelessWidget {
  const _CardActionButton({
    required this.practical,
    required this.config,
    required this.isStarting,
    required this.onStart,
    required this.onReview,
  });

  final StudentPractical practical;
  final _SubjectConfig config;
  final bool isStarting;
  final VoidCallback onStart;
  final VoidCallback onReview;

  @override
  Widget build(BuildContext context) {
    if (practical.isCompleted) {
      return SizedBox(
        width: double.infinity,
        height: 38,
        child: OutlinedButton.icon(
          onPressed: onReview,
          style: OutlinedButton.styleFrom(
            side: BorderSide(color: config.outlineBorder),
            foregroundColor: config.outlineText,
            padding: EdgeInsets.zero,
            textStyle: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          icon: const Icon(Icons.check_circle_rounded, size: 16),
          label: const Text('Review'),
        ),
      );
    }

    return SizedBox(
      width: double.infinity,
      height: 38,
      child: FilledButton.icon(
        onPressed: isStarting ? null : onStart,
        style: FilledButton.styleFrom(
          backgroundColor: config.primaryButton,
          disabledBackgroundColor: config.primaryButton.withValues(
            alpha: 0.6,
          ),
          padding: EdgeInsets.zero,
          textStyle: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        icon: isStarting
            ? const SizedBox(
          width: 14,
          height: 14,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            valueColor: AlwaysStoppedAnimation(Colors.white),
          ),
        )
            : const Icon(Icons.play_arrow_rounded, size: 17),
        label: Text(practical.isInProgress ? 'Continue' : 'Start'),
      ),
    );
  }
}

class _LoadingView extends StatelessWidget {
  const _LoadingView({required this.config});

  final _SubjectConfig config;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 60),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 32,
              height: 32,
              child: CircularProgressIndicator(
                strokeWidth: 3,
                valueColor: AlwaysStoppedAnimation(config.loadingColor),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              config.loadingText,
              style: AppTextStyles.bodyMedium.copyWith(
                color: config.loadingColor.withValues(alpha: 0.75),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyView extends StatelessWidget {
  const _EmptyView({required this.config});

  final _SubjectConfig config;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 60, horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            subjectLabIcon(
              config.subject,
              size: 48,
              color: config.emptyIconColor,
            ),
            const SizedBox(height: 14),
            Text(
              config.emptyText,
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyLarge.copyWith(
                color: const Color(0xFF4B5563),
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              "Your teacher will assign practicals — they'll appear here",
              textAlign: TextAlign.center,
              style: AppTextStyles.bodySmall.copyWith(
                color: const Color(0xFF9CA3AF),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Ambient background decoration — one of three lightweight looping
/// animations ported from each subject page's inline `motion.div` field
/// on the website (spark field for Physics, rising bubbles for
/// Chemistry, drifting leaves for Biology).
class _AmbientField extends StatefulWidget {
  const _AmbientField({required this.kind});

  final _AmbientKind kind;

  @override
  State<_AmbientField> createState() => _AmbientFieldState();
}

class _AmbientFieldState extends State<_AmbientField>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  double _t = 0;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((elapsed) {
      setState(() => _t = elapsed.inMicroseconds / 1e6);
    })..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);

    switch (widget.kind) {
      case _AmbientKind.sparks:
        return _buildSparks(size);
      case _AmbientKind.bubbles:
        return _buildBubbles(size);
      case _AmbientKind.leaves:
        return _buildLeaves(size);
    }
  }

  Widget _buildSparks(Size size) {
    const count = 18;
    return IgnorePointer(
      child: Opacity(
        opacity: 0.30,
        child: Stack(
          children: List.generate(count, (i) {
            final duration = 2.0 + (i % 4);
            final delay = i * 0.15;
            final phase = ((_t - delay) % duration) / duration;
            final p = phase < 0 ? 0.0 : phase;
            final opacity = 0.2 + 0.8 * (0.5 - (p - 0.5).abs()) * 2;
            final scale = 1 + 0.8 * (0.5 - (p - 0.5).abs()) * 2;

            return Positioned(
              left: size.width * ((i * 37) % 100) / 100,
              top: size.height * ((i * 53) % 100) / 100,
              child: Transform.scale(
                scale: scale.clamp(1.0, 1.8).toDouble(),
                child: Opacity(
                  opacity: opacity.clamp(0.2, 1.0).toDouble(),
                  child: Container(
                    width: 4,
                    height: 4,
                    decoration: const BoxDecoration(
                      color: Color(0xFF60A5FA),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }

  Widget _buildBubbles(Size size) {
    const count = 14;
    return IgnorePointer(
      child: Opacity(
        opacity: 0.25,
        child: Stack(
          children: List.generate(count, (i) {
            final duration = 8.0 + (i % 5);
            final delay = i * 0.6;
            final phase = ((_t - delay) % duration) / duration;
            final p = phase < 0 ? 0.0 : phase;
            final dotSize = 6.0 + (i % 3) * 4;
            final y = size.height * (1.1 - p * 1.2);
            final opacity = p < 0.1
                ? p * 8
                : p > 0.85
                ? (1 - p) * 5.3
                : 0.8;

            return Positioned(
              left: size.width * ((i * 41) % 100) / 100,
              top: y,
              child: Opacity(
                opacity: opacity.clamp(0.0, 0.8).toDouble(),
                child: Container(
                  width: dotSize,
                  height: dotSize,
                  decoration: const BoxDecoration(
                    color: Color(0xFFFB923C),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }

  Widget _buildLeaves(Size size) {
    const count = 10;
    return IgnorePointer(
      child: Opacity(
        opacity: 0.20,
        child: Stack(
          children: List.generate(count, (i) {
            final duration = 5.0 + (i % 4);
            final delay = i * 0.4;
            final phase = ((_t - delay) % duration) / duration;
            final p = phase < 0 ? 0.0 : phase;
            final liftPx = -14 * math.sin(p * math.pi);
            final rotationDeg = 12 * math.sin(p * math.pi);

            return Positioned(
              left: size.width * ((i * 47) % 100) / 100,
              top: size.height * ((i * 29) % 100) / 100,
              child: Transform.translate(
                offset: Offset(0, liftPx),
                child: Transform.rotate(
                  angle: rotationDeg * math.pi / 180,
                  child: const Icon(
                    Icons.eco_rounded,
                    size: 16,
                    color: Color(0xFF34D399),
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}
