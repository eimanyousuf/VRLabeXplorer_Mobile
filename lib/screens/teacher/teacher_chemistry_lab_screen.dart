import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/navigation/student_tab_controller.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/lucide_doodle_icons.dart';
import '../../core/widgets/practical_illustration.dart';
import '../../core/widgets/student_bottom_nav.dart';
import '../../repositories/teacher_labs_repository.dart';
import 'teacher_practical_detail_screen.dart';

/// Chemistry Lab (Teacher View) — opened from the Virtual Labs hub.
///
/// Ported from the website's `TeacherChemistryLab.tsx` and built exactly
/// like the Teacher Portal's Biology and Physics Lab screens (back link,
/// hero with the number of assigned practicals, one card per assigned
/// Chemistry practical with a "Preview Lab" button). Only Chemistry is
/// ever shown — the list is filtered to that subject at the data layer.
///
/// "Preview Lab" opens [TeacherPracticalDetailScreen] for that
/// practical (pass [onPreviewLab] only to override that).
class TeacherChemistryLabScreen extends StatefulWidget {
  const TeacherChemistryLabScreen({super.key, this.onPreviewLab});

  final void Function(TeacherAssignedPractical practical)? onPreviewLab;

  @override
  State<TeacherChemistryLabScreen> createState() =>
      _TeacherChemistryLabScreenState();
}

class _TeacherChemistryLabScreenState extends State<TeacherChemistryLabScreen> {
  static const String _subject = 'Chemistry';

  final TeacherLabsRepository _repository = TeacherLabsRepository();

  late final Stream<List<TeacherAssignedPractical>> _stream =
  _repository.watchAssignedPracticals(subject: _subject);

  void _handlePreview(TeacherAssignedPractical practical) {
    final callback = widget.onPreviewLab;

    if (callback != null) {
      callback(practical);
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TeacherPracticalDetailScreen(
          practicalId: practical.practicalId,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      backgroundColor: _kEmerald50,
      body: DecoratedBox(
        // Website: from-emerald-50 via-teal-50/30 to-slate-50.
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              _kEmerald50,
              Color(0xFFF3FCFA), // teal-50 @ ~30%
              Color(0xFFF8FAFC), // slate-50
            ],
          ),
        ),
        child: Stack(
          children: [
            const Positioned.fill(child: _AmbientBubbles()),
            SafeArea(
              bottom: false,
              child: StreamBuilder<List<TeacherAssignedPractical>>(
                stream: _stream,
                builder: (context, snapshot) {
                  final isLoading =
                      snapshot.connectionState == ConnectionState.waiting &&
                          !snapshot.hasData;

                  final practicals = snapshot.data ?? const [];

                  return CustomScrollView(
                    physics: const BouncingScrollPhysics(),
                    slivers: [
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                        sliver: SliverToBoxAdapter(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const _BackLink(),
                              const SizedBox(height: 14),
                              _HeroBanner(assignedCount: practicals.length),
                              const SizedBox(height: 20),
                            ],
                          ),
                        ),
                      ),
                      if (snapshot.hasError && !snapshot.hasData)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: _ErrorView(message: '${snapshot.error}'),
                        )
                      else if (isLoading)
                        const SliverFillRemaining(
                          hasScrollBody: false,
                          child: _LoadingView(),
                        )
                      else if (practicals.isEmpty)
                          const SliverToBoxAdapter(
                            child: Padding(
                              padding: EdgeInsets.fromLTRB(16, 0, 16, 125),
                              child: _EmptyView(),
                            ),
                          )
                        else
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 125),
                            sliver: SliverList(
                              delegate: SliverChildBuilderDelegate(
                                    (context, index) {
                                  final practical = practicals[index];

                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 14),
                                    child: _PracticalCard(
                                      index: index,
                                      practical: practical,
                                      onPreview: () => _handlePreview(practical),
                                    ),
                                  );
                                },
                                childCount: practicals.length,
                              ),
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
      // Same floating bottom bar as the rest of the portal. Tapping a
      // tab asks the TeacherShell underneath (always the bottom of the
      // navigation stack after sign-in) for that tab and pops back.
      bottomNavigationBar: StudentBottomNav(
        selectedIndex: 1,
        onSelected: (index) {
          StudentTabController.instance.requestTab(index);
          Navigator.of(context).popUntil((route) => route.isFirst);
        },
      ),
    );
  }
}

const Color _kEmerald50 = Color(0xFFECFDF5);
const Color _kEmerald100 = Color(0xFFD1FAE5);
const Color _kEmerald300 = Color(0xFF6EE7B7);
const Color _kEmerald400 = Color(0xFF34D399);
const Color _kEmerald600 = Color(0xFF059669);
const Color _kEmerald700 = Color(0xFF047857);

/// Same action-button green the Student Portal's Chemistry cards use.
const Color _kPrimaryButton = Color(0xFF10B981);

//==============================================================
// PRACTICAL CARD — same layout as the Student Portal's Chemistry cards:
// accent strip on top, thumbnail beside badge + title, then a full
// width action button
//==============================================================

class _PracticalCard extends StatelessWidget {
  const _PracticalCard({
    required this.index,
    required this.practical,
    required this.onPreview,
  });

  final int index;
  final TeacherAssignedPractical practical;
  final VoidCallback onPreview;

  @override
  Widget build(BuildContext context) {
    final hasPhoto = PracticalIllustration.hasPhotoOverride(practical.title);

    // Gentle staggered fade-up as the cards appear.
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 320 + math.min(index, 6) * 60),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) {
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, (1 - t) * 12),
            child: child,
          ),
        );
      },
      child: Container(
        width: double.infinity,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: _kEmerald300.withValues(alpha: 0.35)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 14,
              offset: const Offset(0, 7),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Top accent strip.
            Container(
              height: 5,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: _HeroBanner._gradient,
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
                            title: practical.title,
                            borderRadius: BorderRadius.zero,
                          )
                              : const _ThumbPlaceholder(),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _SubjectBadge(label: practical.subject),
                            const SizedBox(height: 7),
                            SizedBox(
                              height: 36,
                              child: Align(
                                alignment: Alignment.topLeft,
                                child: Text(
                                  practical.title,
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
                  SizedBox(
                    width: double.infinity,
                    height: 38,
                    child: FilledButton.icon(
                      onPressed: onPreview,
                      style: FilledButton.styleFrom(
                        backgroundColor: _kPrimaryButton,
                        foregroundColor: Colors.white,
                        padding: EdgeInsets.zero,
                        textStyle: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.visibility_outlined, size: 16),
                      label: const Text('Preview Lab'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SubjectBadge extends StatelessWidget {
  const _SubjectBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: _kEmerald50,
        border: Border.all(color: _kEmerald300),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        softWrap: false,
        style: AppTextStyles.labelSmall.copyWith(
          color: _kEmerald700,
          fontWeight: FontWeight.w700,
          fontSize: 11,
        ),
      ),
    );
  }
}

/// Thumbnail stand-in for practicals that have no lab photo yet.
class _ThumbPlaceholder extends StatelessWidget {
  const _ThumbPlaceholder();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: _HeroBanner._gradient,
        ),
      ),
      child: Center(
        child: subjectLabIcon('Chemistry', size: 26, color: Colors.white),
      ),
    );
  }
}

//==============================================================
// HEADER PIECES
//==============================================================

class _BackLink extends StatelessWidget {
  const _BackLink();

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
            const Icon(
              Icons.arrow_back_rounded,
              size: 17,
              color: _kEmerald600,
            ),
            const SizedBox(width: 6),
            Text(
              'Back to Hub',
              style: AppTextStyles.labelMedium.copyWith(
                color: _kEmerald600,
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
  const _HeroBanner({required this.assignedCount});

  final int assignedCount;

  /// Website (TeacherChemistryLab.tsx): from-emerald-500 via-green-600
  /// to-teal-600.
  static const List<Color> _gradient = [
    Color(0xFF10B981),
    Color(0xFF16A34A),
    Color(0xFF0D9488),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 15, 16, 15),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: _gradient,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: _gradient.last.withValues(alpha: 0.28),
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
              'Chemistry',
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
                        'Chemistry',
                        size: 18,
                        color: _kEmerald100, // emerald-100
                      ),
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      'Chemistry Lab (Teacher View)',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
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
                'Viewing practicals you have assigned to students.',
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
                      '$assignedCount',
                      style: AppTextStyles.statMedium.copyWith(
                        color: Colors.white,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Assigned',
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

//==============================================================
// STATES
//==============================================================

class _LoadingView extends StatelessWidget {
  const _LoadingView();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 120),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 32,
              height: 32,
              child: CircularProgressIndicator(
                strokeWidth: 3,
                color: Color(0xFF10B981),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Loading assigned practicals...',
              style: AppTextStyles.bodyMedium.copyWith(
                color: _kEmerald700.withValues(alpha: 0.7),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyView extends StatelessWidget {
  const _EmptyView();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 44, horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _kEmerald100),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          subjectLabIcon('Chemistry', size: 48, color: _kEmerald300),
          const SizedBox(height: 12),
          Text(
            'No Chemistry practicals assigned yet',
            textAlign: TextAlign.center,
            style: AppTextStyles.bodyMedium.copyWith(
              color: const Color(0xFF4B5563),
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            'Once you assign a practical, it will appear here',
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySmall.copyWith(
              color: const Color(0xFF9CA3AF),
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 120),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              size: 48,
              color: Color(0xFFEF4444),
            ),
            const SizedBox(height: 12),
            const Text(
              'Unable to load practicals',
              style: AppTextStyles.headingSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppTextStyles.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

//==============================================================
// AMBIENT RISING BUBBLES (website: 14 bubbles floating up at 25% opacity)
//==============================================================

class _AmbientBubbles extends StatefulWidget {
  const _AmbientBubbles();

  @override
  State<_AmbientBubbles> createState() => _AmbientBubblesState();
}

class _AmbientBubblesState extends State<_AmbientBubbles>
    with SingleTickerProviderStateMixin {
  /// Bubbles each rise on their own 8 – 12 s cycle, so the clock simply
  /// keeps running (it only restarts after an hour).
  static const int _clockSeconds = 3600;

  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: _clockSeconds),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Opacity(
        opacity: 0.25,
        child: LayoutBuilder(
          builder: (context, constraints) {
            return AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                final elapsed = _controller.value * _clockSeconds;

                return Stack(
                  clipBehavior: Clip.hardEdge,
                  children: [
                    for (var i = 0; i < 14; i++)
                      _bubble(i, elapsed, constraints.biggest),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _bubble(int i, double elapsed, Size size) {
    final duration = 8 + (i % 5);
    final delay = i * 0.6;
    final t = elapsed - delay;

    // Website: each bubble waits for its delay, then loops linearly.
    if (t < 0) return const SizedBox.shrink();

    final p = (t % duration) / duration;

    // Website: y 110vh -> -10vh, opacity [0, 0.8, 0].
    final top = size.height * (1.10 - 1.20 * p);
    final opacity = (p < 0.5 ? p : 1 - p) * 1.6;
    final diameter = 6.0 + (i % 3) * 4;

    return Positioned(
      left: size.width * ((i * 41) % 100) / 100,
      top: top,
      child: Opacity(
        opacity: opacity,
        child: Container(
          width: diameter,
          height: diameter,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: _kEmerald400,
          ),
        ),
      ),
    );
  }
}
