import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/navigation/app_page_route.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/avatar_builder.dart';
import '../../core/widgets/lucide_doodle_icons.dart';
import '../../core/widgets/mini_charts.dart';
import '../../core/widgets/website_floating_doodles.dart';
import '../../models/dashboard_stats.dart';
import '../../models/student_practical.dart';
import '../../repositories/practical_repository.dart';
import 'lab_details_screen.dart';
import 'subject_lab_screen.dart';

/// Same floating-icon system, density, sizing, and opacity as Sign-In
/// / Role Selection — kept edge-biased (icons run down the left/right
/// margins and the top/bottom gaps) so they stay clear of the opaque
/// cards, but otherwise just as numerous, large, and visible as on
/// those two screens rather than a faded-down version.
const List<WebsiteDoodleSpec> _kDashboardDoodleLayout = [
  WebsiteDoodleSpec(top: 0.02, left: 0.08, size: 26, rotationDeg: -12, delaySeconds: 0.0, speedSeconds: 7.0),
  WebsiteDoodleSpec(top: 0.03, left: 0.84, size: 22, rotationDeg: 18, delaySeconds: 0.6, speedSeconds: 8.5),
  WebsiteDoodleSpec(top: 0.14, left: 0.03, size: 20, rotationDeg: 8, delaySeconds: 1.1, speedSeconds: 6.2),
  WebsiteDoodleSpec(top: 0.17, left: 0.92, size: 28, rotationDeg: -18, delaySeconds: 0.3, speedSeconds: 9.0),
  WebsiteDoodleSpec(top: 0.28, left: 0.05, size: 18, rotationDeg: 10, delaySeconds: 1.6, speedSeconds: 7.4),
  WebsiteDoodleSpec(top: 0.32, left: 0.90, size: 24, rotationDeg: -8, delaySeconds: 0.9, speedSeconds: 8.0),
  WebsiteDoodleSpec(top: 0.44, left: 0.04, size: 22, rotationDeg: 14, delaySeconds: 0.2, speedSeconds: 6.8),
  WebsiteDoodleSpec(top: 0.48, left: 0.93, size: 18, rotationDeg: -16, delaySeconds: 1.3, speedSeconds: 7.9),
  WebsiteDoodleSpec(top: 0.58, left: 0.06, size: 24, rotationDeg: 12, delaySeconds: 0.7, speedSeconds: 8.7),
  WebsiteDoodleSpec(top: 0.62, left: 0.88, size: 20, rotationDeg: -10, delaySeconds: 1.8, speedSeconds: 6.5),
  WebsiteDoodleSpec(top: 0.74, left: 0.04, size: 20, rotationDeg: 16, delaySeconds: 1.0, speedSeconds: 7.6),
  WebsiteDoodleSpec(top: 0.78, left: 0.90, size: 26, rotationDeg: -14, delaySeconds: 1.4, speedSeconds: 9.2),
  WebsiteDoodleSpec(top: 0.90, left: 0.08, size: 22, rotationDeg: 8, delaySeconds: 0.5, speedSeconds: 7.1),
  WebsiteDoodleSpec(top: 0.93, left: 0.86, size: 18, rotationDeg: -12, delaySeconds: 1.2, speedSeconds: 8.3),
];

/// Student dashboard — the website's `StudentDashboard` content,
/// reorganized for mobile instead of shrunk onto one long page: a
/// fixed identity/streak header stays visible, and the rest is split
/// across three swipeable tabs (Overview, Charts, Practicals) so no
/// single screen requires much scrolling. Navigation uses the app's
/// existing bottom tab bar (see [StudentShell]) instead of the
/// website's sidebar.
///
/// Every number here is derived from the same two real-time Firestore
/// sources the rest of the app already uses: the `student_practicals`
/// stream (via [PracticalRepository]) and the signed-in student's
/// `users/{uid}` document. Nothing is hardcoded or mocked.
class StudentDashboardScreen extends StatefulWidget {
  const StudentDashboardScreen({
    super.key,
    required this.onOpenLabs,
    required this.onOpenChatbot,
    required this.onOpenProfile,
  });

  final VoidCallback onOpenLabs;
  final VoidCallback onOpenChatbot;
  final VoidCallback onOpenProfile;

  @override
  State<StudentDashboardScreen> createState() {
    return _StudentDashboardScreenState();
  }
}

class _StudentDashboardScreenState extends State<StudentDashboardScreen>
    with SingleTickerProviderStateMixin {
  final PracticalRepository _repository = PracticalRepository();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// ONE live subscription for the whole life of the screen. (It used to be
  /// created inside `build`, so every rebuild — e.g. whenever the student's
  /// profile document changed — started a new subscription and the marks
  /// flickered back to 0 until the data arrived again.)
  late Stream<List<StudentPractical>> _practicalsStream =
  _repository.watchAssignedPracticals();

  late final TabController _tabController;

  // Dedupe the "just completed" celebration banner per practical for
  // as long as the app process stays alive — mirrors the website's
  // once-per-browser-session behaviour (sessionStorage), just backed
  // by an in-memory set instead.
  static final Set<String> _celebratedIds = {};

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _maybeAdoptGooglePhoto();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  /// If the student has no `avatarUrl` saved yet but signed in with
  /// Google (so a `photoURL` is available), adopt it once — same
  /// behaviour as the website dashboard on first load.
  Future<void> _maybeAdoptGooglePhoto() async {
    final user = _auth.currentUser;
    if (user == null || user.photoURL == null) {
      return;
    }

    try {
      final userDocRef = _firestore.collection('users').doc(user.uid);
      final snapshot = await userDocRef.get();
      final data = snapshot.data();

      final hasAvatar = data != null &&
          (data['avatarUrl']?.toString().trim().isNotEmpty ?? false);

      if (!hasAvatar) {
        await userDocRef.set(
          {'avatarUrl': user.photoURL},
          SetOptions(merge: true),
        );
      }
    } catch (_) {
      // Non-critical — the dashboard still works without a saved
      // avatar, it'll just show initials until this succeeds later.
    }
  }

  Future<void> _refresh() async {
    setState(() {
      // Pull-to-refresh / "Try again": start a fresh subscription.
      _practicalsStream = _repository.watchAssignedPracticals();
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = _auth.currentUser;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    if (user == null) {
      return const _DashboardErrorView(
        message: 'You must be signed in to view your dashboard.',
      );
    }

    return Stack(
      children: [
        Positioned.fill(
          child: WebsiteFloatingDoodles(
            layout: _kDashboardDoodleLayout,
            isDark: isDark,
            // Same "visible" opacity Sign-In / Role Selection use
            // (their default — neither screen overrides it), instead
            // of the much fainter value this screen had before.
            baseOpacity: kDoodleBaseOpacityVisible,
            showMascot: false,
            // No override — falls back to the same default blue-50 /
            // blue-100 / indigo-100 backdrop Sign-In uses, so the
            // doodle colors read the same way here too.
          ),
        ),
        SafeArea(
          bottom: false,
          child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            stream:
            _firestore.collection('users').doc(user.uid).snapshots(),
            builder: (context, userSnapshot) {
              final userData = userSnapshot.data?.data() ?? const {};

              final studentName = _resolveStudentName(userData, user);
              final avatarUrl = _resolveAvatarUrl(userData, user);

              return StreamBuilder<List<StudentPractical>>(
                stream: _practicalsStream,
                builder: (context, practicalsSnapshot) {
                  if (practicalsSnapshot.connectionState ==
                      ConnectionState.waiting &&
                      !practicalsSnapshot.hasData) {
                    return const _DashboardLoadingView();
                  }

                  if (practicalsSnapshot.hasError) {
                    return _DashboardErrorView(
                      message: practicalsSnapshot.error.toString(),
                      onRetry: _refresh,
                    );
                  }

                  final practicals =
                      practicalsSnapshot.data ?? const [];
                  final stats = DashboardStats.fromPracticals(practicals);

                  final alreadyCelebrated =
                      stats.recentAchievement != null &&
                          _celebratedIds
                              .contains(stats.recentAchievement!.id);
                  if (stats.recentAchievement != null) {
                    _celebratedIds.add(stats.recentAchievement!.id);
                  }

                  return Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.screenPadding,
                          14,
                          AppSpacing.screenPadding,
                          0,
                        ),
                        child: Column(
                          children: [
                            _WelcomeHero(
                              studentName: studentName,
                              avatarUrl: avatarUrl,
                              onTapAvatar: widget.onOpenProfile,
                            ),
                            if (stats.recentAchievement != null &&
                                !alreadyCelebrated) ...[
                              const SizedBox(height: 12),
                              _RecentAchievementBanner(
                                practical: stats.recentAchievement!,
                              ),
                            ],
                            const SizedBox(height: 14),
                            _SegmentedTabBar(
                              controller: _tabController,
                              labels: const [
                                'Overview',
                                'Charts',
                                'Practicals',
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                      Expanded(
                        child: TabBarView(
                          controller: _tabController,
                          children: [
                            _OverviewTab(stats: stats, onRefresh: _refresh),
                            _ChartsTab(stats: stats, onRefresh: _refresh),
                            _PracticalsTab(
                              stats: stats,
                              onRefresh: _refresh,
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  String _resolveStudentName(
      Map<String, dynamic> userData,
      User user,
      ) {
    for (final key in const ['name', 'fullName', 'displayName']) {
      final value = userData[key]?.toString().trim() ?? '';
      if (value.isNotEmpty) {
        return value;
      }
    }

    final displayName = user.displayName?.trim() ?? '';
    if (displayName.isNotEmpty) {
      return displayName;
    }

    final email = user.email?.trim() ?? '';
    if (email.isNotEmpty) {
      final rawName = email.split('@').first;
      return rawName
          .split(RegExp(r'[._-]'))
          .where((part) => part.isNotEmpty)
          .map(
            (part) =>
        '${part[0].toUpperCase()}${part.substring(1)}',
      )
          .join(' ');
    }

    return 'Explorer';
  }

  /// Same priority order as the rest of the app: a saved avatar wins
  /// (`builder:` config, `preset:`, a real `http`/`data:` image, or the
  /// literal `none` meaning "explicitly removed") over the Google
  /// sign-in photo, which is only a fallback.
  _ResolvedAvatar _resolveAvatarUrl(
      Map<String, dynamic> userData,
      User user,
      ) {
    final raw = userData['avatarUrl']?.toString();

    if (raw == null || raw.isEmpty || raw == 'none') {
      return _ResolvedAvatar(imageUrl: user.photoURL);
    }

    final builderConfig = AvatarConfig.parse(raw);
    if (builderConfig != null) {
      return _ResolvedAvatar(builderConfig: builderConfig);
    }

    if (raw.startsWith('http') || raw.startsWith('data:')) {
      return _ResolvedAvatar(imageUrl: raw);
    }

    return _ResolvedAvatar(imageUrl: user.photoURL);
  }
}

class _ResolvedAvatar {
  const _ResolvedAvatar({this.imageUrl, this.builderConfig});

  final String? imageUrl;
  final AvatarConfig? builderConfig;
}

/// Compact pill-style segmented control (matching the app's rounded,
/// soft-shadow card language) that drives the same [TabController] a
/// [TabBarView] listens to — tapping a pill or swiping the page below
/// both keep this in sync.
class _SegmentedTabBar extends StatelessWidget {
  const _SegmentedTabBar({
    required this.controller,
    required this.labels,
  });

  final TabController controller;
  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AnimatedBuilder(
      animation: controller.animation ?? controller,
      builder: (context, _) {
        final rawIndex =
            controller.animation?.value ?? controller.index.toDouble();

        return Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: theme.brightness == Brightness.dark
                ? AppColors.darkSurfaceMuted
                : AppColors.surfaceMuted,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              for (var i = 0; i < labels.length; i++)
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => controller.animateTo(i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      curve: Curves.easeOut,
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      decoration: BoxDecoration(
                        color: (rawIndex - i).abs() < 0.5
                            ? AppColors.primary
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: (rawIndex - i).abs() < 0.5
                            ? [
                          BoxShadow(
                            color: AppColors.primary
                                .withValues(alpha: 0.28),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ]
                            : null,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        labels[i],
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: (rawIndex - i).abs() < 0.5
                              ? Colors.white
                              : theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// "Welcome Back" hero — avatar, greeting, the "Ready for today's VR
/// adventure?" subtitle, quote of the day, and the streak / XP stats,
/// matching the website's hero panel content in full. Sized to fit
/// its content rather than squeezed into a fixed height — nothing
/// here is clipped or hidden; the screen simply scrolls if a long
/// name or quote needs the extra room.
class _WelcomeHero extends StatelessWidget {
  const _WelcomeHero({
    required this.studentName,
    required this.avatarUrl,
    required this.onTapAvatar,
  });

  final String studentName;
  final _ResolvedAvatar avatarUrl;
  final VoidCallback onTapAvatar;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: AppColors.studentGradient,
        ),
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.24),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -16,
            top: -20,
            child: Icon(
              Icons.science_rounded,
              size: 120,
              color: Colors.white.withValues(alpha: 0.08),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  _HeroAvatar(
                    resolved: avatarUrl,
                    initials: _initialsOf(studentName),
                    onTap: onTapAvatar,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Welcome back, $studentName',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.bodyLarge.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 17,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          "Ready for today's VR adventure?",
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: Colors.white.withValues(alpha: 0.85),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                '"${quoteOfTheDay()}"',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                softWrap: true,
                style: AppTextStyles.caption.copyWith(
                  color: Colors.white.withValues(alpha: 0.75),
                  fontStyle: FontStyle.italic,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static String _initialsOf(String name) {
    final parts = name
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'S';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }
}

class _HeroAvatar extends StatelessWidget {
  const _HeroAvatar({
    required this.resolved,
    required this.initials,
    required this.onTap,
  });

  final _ResolvedAvatar resolved;
  final String initials;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 62,
          height: 62,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.5),
              width: 2,
            ),
          ),
          child: ClipOval(
            child: Container(
              color: Colors.white.withValues(alpha: 0.18),
              alignment: Alignment.center,
              child: resolved.builderConfig != null
                  ? CharacterAvatarWidget(
                config: resolved.builderConfig!,
                size: 56,
              )
                  : resolved.imageUrl == null
                  ? Text(
                initials,
                style: AppTextStyles.headingSmall.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              )
                  : _AvatarImage(
                url: resolved.imageUrl!,
                initials: initials,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AvatarImage extends StatelessWidget {
  const _AvatarImage({required this.url, required this.initials});

  final String url;
  final String initials;

  Widget _fallback() {
    return Text(
      initials,
      style: AppTextStyles.bodyLarge.copyWith(
        color: Colors.white,
        fontWeight: FontWeight.w800,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Uploaded photos are stored as `data:` URIs (base64), which
    // Image.network can't fetch — decode and render those with
    // Image.memory instead, same as the profile screen. Real http(s)
    // URLs (Google photos) still go through Image.network.
    if (url.startsWith('data:')) {
      final commaIndex = url.indexOf(',');
      final bytes = commaIndex == -1
          ? null
          : _tryDecodeBase64(url.substring(commaIndex + 1));

      if (bytes == null) {
        return _fallback();
      }

      return Image.memory(
        bytes,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (context, error, stackTrace) => _fallback(),
      );
    }

    return Image.network(
      url,
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      errorBuilder: (context, error, stackTrace) => _fallback(),
    );
  }
}

/// Decodes the base64 portion of a `data:` URI, returning null instead
/// of throwing if the string is malformed.
Uint8List? _tryDecodeBase64(String base64Data) {
  try {
    return base64Decode(base64Data);
  } catch (_) {
    return null;
  }
}

class _RecentAchievementBanner extends StatelessWidget {
  const _RecentAchievementBanner({required this.practical});

  final StudentPractical practical;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, (1 - value) * -8),
            child: child,
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border(
            left: BorderSide(color: AppColors.warning, width: 4),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 12,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppColors.warningSoft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.celebration_rounded,
                color: AppColors.warning,
                size: 19,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Completed "${practical.practicalTitle}"',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodySmall.copyWith(
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  Text(
                    '+${practical.marksObtained ?? 0} XP earned',
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.warning,
                      fontWeight: FontWeight.w700,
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

// ============================================================
// Overview tab — Level & Daily Challenge, gamified stat cards,
// Badges & Rewards. Everything fits without much scrolling; on
// short phones it scrolls a little rather than clipping.
// ============================================================

class _OverviewTab extends StatelessWidget {
  const _OverviewTab({required this.stats, required this.onRefresh});

  final DashboardStats stats;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screenPadding,
          10,
          AppSpacing.screenPadding,
          120,
        ),
        children: [
          const _SectionLabel(
            icon: Icon(
              Icons.dashboard_rounded,
              size: 17,
              color: AppColors.primary,
            ),
            title: 'Your Stats',
          ),
          const SizedBox(height: 10),
          _CompactStatRow(stats: stats),
          const SizedBox(height: 20),
          // The website's exact Trophy icon in its amber-500 accent —
          // Badges & Rewards is the one section that doesn't use the
          // shared indigo section color, so the icon is supplied as a
          // pre-colored widget rather than going through the generic
          // IconData + AppColors.primary styling every other section uses.
          const _SectionLabel(
            icon: LucideDoodleIcon(
              svg: LucideDoodleSvg.trophy,
              size: 17,
              color: AppColors.warning,
            ),
            title: 'Badges & Rewards',
          ),
          const SizedBox(height: 10),
          _BadgesRow(badges: stats.badges),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.icon, required this.title});

  final Widget icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      children: [
        icon,
        const SizedBox(width: 7),
        Text(
          title,
          style: AppTextStyles.headingSmall.copyWith(
            fontSize: 14.5,
            color: theme.colorScheme.onSurface,
          ),
        ),
      ],
    );
  }
}

class _CardShell extends StatelessWidget {
  const _CardShell({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme.dividerColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.18 : 0.035),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
  }
}

/// The three gamified stat cards, stacked one below another as long
/// full-width rectangular cards (1 → 2 → 3) rather than squeezed into
/// a single row of small squares.
class _CompactStatRow extends StatelessWidget {
  const _CompactStatRow({required this.stats});

  final DashboardStats stats;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _CompactStatCard(
          title: 'Experiments Done',
          icon: Icons.science_rounded,
          gradient: const [Color(0xFF3B82F6), Color(0xFF6366F1)],
          value: '${stats.completedCount}/${stats.totalAssigned}',
          caption: '${stats.completionRate}% complete',
          progressValue: stats.completionRate / 100,
        ),
        const SizedBox(height: 12),
        _CompactStatCard(
          title: 'Practicals Pending',
          icon: Icons.schedule_rounded,
          gradient: const [Color(0xFFF59E0B), Color(0xFFF97316)],
          value: '${stats.pendingCount + stats.inProgressCount}',
          caption: 'Still to complete',
        ),
        const SizedBox(height: 12),
        _CompactStatCard(
          title: 'Avg Marks',
          icon: Icons.workspace_premium_rounded,
          gradient: const [Color(0xFF10B981), Color(0xFF14B8A6)],
          value: '${stats.avgMarks}',
          caption: 'Out of 100',
        ),
      ],
    );
  }
}

/// One long, full-width stat card: icon tile on the left, the number
/// and its labels on the right — with an optional progress bar
/// (used for "Experiments Done", matching the website's completion
/// bar under that stat).
class _CompactStatCard extends StatelessWidget {
  const _CompactStatCard({
    required this.title,
    required this.icon,
    required this.gradient,
    required this.value,
    required this.caption,
    this.progressValue,
  });

  final String title;
  final IconData icon;
  final List<Color> gradient;
  final String value;
  final String caption;
  final double? progressValue;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradient,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: gradient.first.withValues(alpha: 0.26),
            blurRadius: 14,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              icon,
              color: Colors.white.withValues(alpha: 0.95),
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.92),
                    fontWeight: FontWeight.w600,
                    fontSize: 12.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 21,
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  caption,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.78),
                    fontSize: 10.5,
                  ),
                ),
                // Always reserves the same 14px of space here
                // (gap + bar height) whether or not this particular
                // card has a progress value, so all three stat cards
                // come out exactly the same height instead of the
                // "Experiments Done" card being taller than the
                // other two.
                const SizedBox(height: 8),
                progressValue != null
                    ? ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: LinearProgressIndicator(
                    value: progressValue!.clamp(0.0, 1.0).toDouble(),
                    minHeight: 6,
                    backgroundColor: Colors.white.withValues(alpha: 0.25),
                    valueColor: const AlwaysStoppedAnimation(Colors.white),
                  ),
                )
                    : const SizedBox(height: 6),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Badge chips in a horizontally scrollable row instead of a wrapped
/// grid — keeps the Overview tab short regardless of how many badges
/// exist, and reads as a natural "collectibles shelf".
class _BadgesRow extends StatelessWidget {
  const _BadgesRow({required this.badges});

  final List<BadgeInfo> badges;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 92,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: badges.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final badge = badges[index];
          return Container(
            width: 84,
            decoration: BoxDecoration(
              gradient: badge.earned
                  ? const LinearGradient(
                colors: [Color(0xFFFEF3C7), Color(0xFFFFFBEB)],
              )
                  : null,
              color: badge.earned ? null : AppColors.surfaceMuted,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: badge.earned
                    ? const Color(0xFFFCD34D)
                    : AppColors.border,
                width: 1.5,
              ),
              boxShadow: badge.earned
                  ? [
                BoxShadow(
                  color: AppColors.warning.withValues(alpha: 0.18),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ]
                  : null,
            ),
            child: Opacity(
              opacity: badge.earned ? 1 : 0.45,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  LucideDoodleIcon(
                    svg: badge.icon,
                    size: 24,
                    color: badge.earned
                        ? const Color(0xFFB45309)
                        : AppColors.textLight,
                  ),
                  const SizedBox(height: 6),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    child: Text(
                      badge.label,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w600,
                        color: badge.earned
                            ? AppColors.textPrimary
                            : AppColors.textLight,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

// ============================================================
// Charts tab — Weekly Progress Trend, Subject-wise Progress, and
// Completion Overview, stacked one below another so the user just
// scrolls down to see all three (no swiping required).
// ============================================================

class _ChartsTab extends StatelessWidget {
  const _ChartsTab({required this.stats, required this.onRefresh});

  final DashboardStats stats;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final sections = <_ChartPageSpec>[
      _ChartPageSpec(
        title: 'Weekly Progress Trend',
        // Material's trending_up glyph already matches the website's
        // Lucide TrendingUp icon closely (both a simple zigzag-up
        // line with an arrowhead), so no SVG swap needed here.
        icon: const Icon(
          Icons.trending_up_rounded,
          size: 18,
          color: AppColors.primary,
        ),
        child: stats.weeklyTrendHasData
            ? WeeklyTrendChart(points: stats.weeklyTrend)
            : const ChartEmptyState(
          icon: Icons.trending_up_rounded,
          message: 'Complete practicals to see your weekly trend',
        ),
      ),
      _ChartPageSpec(
        title: 'Subject-wise Progress',
        // The website's exact Atom icon (Flutter's Material set has
        // no literal atom glyph to approximate it with), rendered
        // from the same SVG source lucide-react uses — pixel-accurate
        // rather than a stand-in.
        icon: const LucideDoodleIcon(
          svg: LucideDoodleSvg.atom,
          size: 18,
          color: AppColors.primary,
        ),
        child: stats.subjectChartHasData
            ? SubjectBarChart(data: stats.subjectData)
            : const ChartEmptyState(
          icon: Icons.science_outlined,
          message: 'No practicals assigned yet',
        ),
      ),
      _ChartPageSpec(
        title: 'Completion Overview',
        // Same approach — the website's exact Award (medal + ribbon)
        // icon, not Material's trophy-cup emoji_events, which is a
        // visibly different shape.
        icon: const LucideDoodleIcon(
          svg: LucideDoodleSvg.award,
          size: 18,
          color: AppColors.primary,
        ),
        child: stats.totalAssigned == 0
            ? const ChartEmptyState(
          icon: Icons.pie_chart_rounded,
          message:
          'No data yet — practicals will appear here once assigned',
        )
            : CompletionPieChart(
          completed: stats.completedForPie,
          pending: stats.pendingForPie,
        ),
      ),
    ];

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screenPadding,
          10,
          AppSpacing.screenPadding,
          120,
        ),
        itemCount: sections.length,
        separatorBuilder: (_, _) => const SizedBox(height: 16),
        itemBuilder: (context, index) {
          final spec = sections[index];
          return _CardShell(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    spec.icon,
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        spec.title,
                        style: AppTextStyles.headingSmall.copyWith(
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                spec.child,
              ],
            ),
          );
        },
      ),
    );
  }
}

class _ChartPageSpec {
  const _ChartPageSpec({
    required this.title,
    required this.icon,
    required this.child,
  });

  final String title;
  final Widget icon;
  final Widget child;
}

// ============================================================
// Practicals tab — the practicals grid, isolated to its own tab so
// it no longer compounds scroll length with everything else.
// ============================================================

class _PracticalsTab extends StatelessWidget {
  const _PracticalsTab({required this.stats, required this.onRefresh});

  final DashboardStats stats;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screenPadding,
          10,
          AppSpacing.screenPadding,
          120,
        ),
        children: [
          Row(
            children: [
              // The website's exact FlaskConical icon, not a Material
              // approximation.
              const LucideDoodleIcon(
                svg: LucideDoodleSvg.flaskConical,
                size: 17,
                color: AppColors.primary,
              ),
              const SizedBox(width: 7),
              Text(
                'Your Practicals',
                style: AppTextStyles.headingSmall.copyWith(
                  fontSize: 14.5,
                  color: theme.colorScheme.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _PracticalsGrid(practicals: stats.recentPracticals),
        ],
      ),
    );
  }
}

/// Practicals stacked one below another as long, full-width cards —
/// not a grid — so each card has room to show its title, subject,
/// due date, and status without cramming into a half-width box.
class _PracticalsGrid extends StatelessWidget {
  const _PracticalsGrid({required this.practicals});

  final List<StudentPractical> practicals;

  @override
  Widget build(BuildContext context) {
    if (practicals.isEmpty) {
      return const ChartEmptyState(
        icon: Icons.science_outlined,
        message:
        "No practicals assigned yet\nYour teacher will assign practicals — they'll appear here",
      );
    }

    return Column(
      children: [
        for (var i = 0; i < practicals.length; i++) ...[
          if (i > 0) const SizedBox(height: 12),
          _PracticalCard(practical: practicals[i]),
        ],
      ],
    );
  }
}

class _PracticalCard extends StatelessWidget {
  const _PracticalCard({required this.practical});

  final StudentPractical practical;

  List<Color> get _subjectGradient {
    switch (practical.subject.trim().toLowerCase()) {
      case 'physics':
        return const [Color(0xFF3B82F6), Color(0xFF6366F1)];
      case 'chemistry':
        return const [Color(0xFFF97316), Color(0xFFEC4899)];
      case 'biology':
        return const [Color(0xFF22C55E), Color(0xFF14B8A6)];
      default:
        return const [AppColors.primary, AppColors.primary];
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDone = practical.isCompleted;
    final isStarted = practical.isInProgress;
    final gradient = _subjectGradient;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () {
          // Jump straight into that practical's Virtual Lab screen
          // (e.g. tapping a Biology practical opens the Biology Lab
          // screen — hero + that subject's practicals list), same as
          // the Virtual Labs hub's own subject cards. Falls back to
          // the practical detail page directly if the subject string
          // somehow doesn't match one of the three known labs.
          final subject = labSubjectFromString(practical.subject);

          Navigator.of(context).push(
            AppPageRoute<void>(
              builder: (_) => subject != null
                  ? SubjectLabScreen(subject: subject)
                  : LabDetailsScreen(practical: practical),
            ),
          );
        },
        // Shadow lives on this outer, unclipped box; the ClipRRect
        // below it clips the actual card content (including the top
        // gradient strip) to the same rounded rect so nothing —
        // regardless of the strip's own corner treatment — can paint
        // outside the card's rounded edge.
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Ink(
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: theme.dividerColor),
              ),
              // Every section below has a fixed height (the title slot
              // is reserved at 2 lines' worth of space either way, and
              // the bottom row's height always comes from the action
              // label, which is always present) so all three cards
              // come out the same height regardless of title length or
              // whether an XP line applies.
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    height: 6,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                        colors: gradient,
                      ),
                      // No radius here — the ClipRRect above already
                      // rounds the card's top corners, so this strip
                      // just needs to fill edge-to-edge underneath it.
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: gradient,
                                ),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: subjectLabIcon(
                                practical.subject,
                                size: 20,
                                color: Colors.white,
                              ),
                            ),
                            const Spacer(),
                            _StatusBadge(status: practical.status),
                          ],
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          height: 37,
                          child: Text(
                            practical.practicalTitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.bodyMedium.copyWith(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: theme.colorScheme.onSurface,
                              height: 1.3,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${practical.subject} • Due: ${practical.dueDate}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.caption.copyWith(fontSize: 11.5),
                        ),
                        const SizedBox(height: 14),
                        Align(
                          alignment: Alignment.centerRight,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                isDone
                                    ? Icons.check_circle_rounded
                                    : Icons.play_arrow_rounded,
                                size: 15,
                                color: isDone
                                    ? AppColors.success
                                    : AppColors.info,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                isDone
                                    ? 'Completed'
                                    : (isStarted ? 'Continue' : 'Start'),
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: isDone
                                      ? AppColors.success
                                      : AppColors.info,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    Color color;
    switch (status.trim().toLowerCase()) {
      case 'completed':
        color = AppColors.success;
        break;
      case 'in progress':
        color = AppColors.info;
        break;
      default:
        color = AppColors.warning;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        status,
        style: TextStyle(
          fontSize: 9.5,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

class _DashboardLoadingView extends StatelessWidget {
  const _DashboardLoadingView();

  @override
  Widget build(BuildContext context) {
    return const Center(child: CircularProgressIndicator());
  }
}

class _DashboardErrorView extends StatelessWidget {
  const _DashboardErrorView({required this.message, this.onRetry});

  final String message;
  final Future<void> Function()? onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              size: 58,
              color: AppColors.error,
            ),
            const SizedBox(height: 18),
            const Text(
              'Unable to load dashboard',
              style: AppTextStyles.headingMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMedium,
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 22),
              FilledButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Try Again'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
