import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/avatar_builder.dart';
import '../../core/widgets/lucide_doodle_icons.dart';
import '../../core/widgets/mini_charts.dart';
import '../../core/widgets/website_floating_doodles.dart';
import '../../models/teacher_dashboard_data.dart';
import '../../repositories/teacher_dashboard_repository.dart';
import 'teacher_track_progress_screen.dart';

//==============================================================
// TEACHER (EMERALD) PALETTE — the website's teacher pages use the
// Tailwind emerald / teal / green scale throughout.
//==============================================================

class _Emerald {
  _Emerald._();

  static const Color e50 = Color(0xFFECFDF5);
  static const Color e100 = Color(0xFFD1FAE5);
  static const Color e200 = Color(0xFFA7F3D0);
  static const Color e300 = Color(0xFF6EE7B7);
  static const Color e400 = Color(0xFF34D399);
  static const Color e500 = Color(0xFF10B981);
  static const Color e600 = Color(0xFF059669);
  static const Color e700 = Color(0xFF047857);
  static const Color e900 = Color(0xFF064E3B);

  static const Color teal50 = Color(0xFFF0FDFA);
  static const Color teal500 = Color(0xFF14B8A6);
  static const Color green50 = Color(0xFFF0FDF4);

  /// Website hero: from-green-600 via-emerald-600 to-teal-600.
  static const List<Color> heroGradient = [
    Color(0xFF16A34A),
    Color(0xFF059669),
    Color(0xFF0D9488),
  ];

  /// The thin accent strip across the top of every card.
  static const List<Color> stripGradient = [e400, teal500, e600];
}

/// Lucide "glasses" — the icon the website puts next to
/// "VR Practical Results".
const String _kGlassesSvg = '''
<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
  <circle cx="6" cy="15" r="4" />
  <circle cx="18" cy="15" r="4" />
  <path d="M14 15a2 2 0 0 0-2-2 2 2 0 0 0-2 2" />
  <path d="M2.5 13 5 7c.7-1.3 1.4-2 3-2" />
  <path d="M21.5 13 19 7c-.7-1.3-1.5-2-3-2" />
</svg>
''';

/// Lucide "circle-x" — the red cross beside an imperfect step.
const String _kCircleXSvg = '''
<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
  <circle cx="12" cy="12" r="10" />
  <path d="m15 9-6 6" />
  <path d="m9 9 6 6" />
</svg>
''';

/// Same chart colors as the website's Recharts bars.
const Color _kAssignedColor = Color(0xFF10B981);
const Color _kCompletedColor = Color(0xFF3B82F6);

/// Same floating-icon system as the Student Dashboard, kept edge-biased
/// so the icons stay clear of the cards.
const List<WebsiteDoodleSpec> _kTeacherDoodleLayout = [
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

/// Teacher dashboard — the website's `TeacherDashboard` content,
/// reorganized for mobile instead of shrunk onto one long page: a fixed
/// identity header stays visible and the rest is split across four
/// swipeable tabs (Overview, Charts, Students, VR Results), the same
/// pattern as the Student Dashboard.
///
/// Every number comes from live Firestore data (see
/// [TeacherDashboardRepository]) — nothing is hardcoded or mocked. Like the
/// website, only students of the teacher's organization and practicals of
/// the teacher's own subject(s) are counted.
///
/// Quick Action: only "Track Progress" is shown. Tapping it opens
/// [TeacherTrackProgressScreen]; pass [onOpenTrackProgress] only to
/// override that.
class TeacherDashboardScreen extends StatefulWidget {
  const TeacherDashboardScreen({
    super.key,
    this.onOpenTrackProgress,
    this.bottomNavSpace = 0,
  });

  final VoidCallback? onOpenTrackProgress;

  /// Height to keep clear at the bottom of every tab when the screen
  /// sits under the floating bottom navigation bar (the Teacher shell
  /// passes this). 0 when the dashboard is shown on its own.
  final double bottomNavSpace;

  @override
  State<TeacherDashboardScreen> createState() {
    return _TeacherDashboardScreenState();
  }
}

class _TeacherDashboardScreenState extends State<TeacherDashboardScreen>
    with SingleTickerProviderStateMixin {
  final TeacherDashboardRepository _repository = TeacherDashboardRepository();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  late final TabController _tabController;
  late Stream<TeacherDashboardSnapshot> _dashboardStream;

  /// Kept so a pull-to-refresh (which restarts the stream) keeps showing
  /// the previous numbers instead of flashing a spinner.
  TeacherDashboardSnapshot? _lastSnapshot;

  /// The website greets "Welcome, name!" if the teacher was here within
  /// the last 2 hours, otherwise "Welcome back, name!".
  String _welcomePrefix = 'Welcome back';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _dashboardStream = _repository.watchDashboard();
    _prepareWelcome();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  /// Mirrors the website's first-load logic: pick the greeting from the
  /// previous `lastLogin`, stamp a new `lastLogin`, and adopt the Google
  /// photo as the avatar if none is saved yet.
  Future<void> _prepareWelcome() async {
    final user = _auth.currentUser;
    if (user == null) return;

    try {
      final reference = _firestore.collection('users').doc(user.uid);
      final snapshot = await reference.get();
      final data = snapshot.data();

      final last = _toDate(data?['lastLogin']) ?? _toDate(data?['createdAt']);
      final isRecent =
          last == null || DateTime.now().difference(last).inMinutes < 120;

      if (mounted) {
        setState(() => _welcomePrefix = isRecent ? 'Welcome' : 'Welcome back');
      }

      final updates = <String, dynamic>{
        'lastLogin': FieldValue.serverTimestamp(),
      };

      final hasAvatar =
          data?['avatarUrl']?.toString().trim().isNotEmpty ?? false;
      if (!hasAvatar && user.photoURL != null) {
        updates['avatarUrl'] = user.photoURL;
      }

      await reference.set(updates, SetOptions(merge: true));
    } catch (_) {
      // Non-critical — the dashboard works without it.
    }
  }

  static DateTime? _toDate(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is String && value.isNotEmpty) return DateTime.tryParse(value);
    return null;
  }

  Future<void> _refresh() async {
    setState(() {
      _dashboardStream = _repository.watchDashboard();
    });
    await Future<void>.delayed(const Duration(milliseconds: 700));
  }

  void _openTrackProgress() {
    final callback = widget.onOpenTrackProgress;
    if (callback != null) {
      callback();
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const TeacherTrackProgressScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = _auth.currentUser;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final scaffold = Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: Stack(
        children: [
          Positioned.fill(
            child: WebsiteFloatingDoodles(
              layout: _kTeacherDoodleLayout,
              isDark: isDark,
              baseOpacity: kDoodleBaseOpacityVisible,
              showMascot: false,
              // Website: from-emerald-50 via-teal-50 to-green-50.
              lightGradientColors: const [
                _Emerald.e50,
                _Emerald.teal50,
                _Emerald.green50,
              ],
            ),
          ),
          SafeArea(
            bottom: false,
            child: user == null
                ? const _DashboardErrorView(
              message: 'You must be signed in to view your dashboard.',
            )
                : StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
              stream: _firestore
                  .collection('users')
                  .doc(user.uid)
                  .snapshots(),
              builder: (context, userSnapshot) {
                final Map<String, dynamic> userData =
                    userSnapshot.data?.data() ?? <String, dynamic>{};

                final teacherName = _resolveTeacherName(userData, user);
                final avatar = _resolveAvatar(userData, user);

                return StreamBuilder<TeacherDashboardSnapshot>(
                  stream: _dashboardStream,
                  builder: (context, dashboardSnapshot) {
                    if (dashboardSnapshot.hasData) {
                      _lastSnapshot = dashboardSnapshot.data;
                    }

                    final state = _DashboardState(
                      snapshot: _lastSnapshot,
                      error: dashboardSnapshot.hasError &&
                          _lastSnapshot == null
                          ? dashboardSnapshot.error.toString()
                          : null,
                    );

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
                              _TeacherHero(
                                title: '$_welcomePrefix, $teacherName!',
                                avatar: avatar,
                                initials: _initialsOf(teacherName),
                              ),
                              const SizedBox(height: 14),
                              _SegmentedTabBar(
                                controller: _tabController,
                                labels: const [
                                  'Overview',
                                  'Charts',
                                  'Students',
                                  'VR Results',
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
                              _OverviewTab(
                                state: state,
                                onRefresh: _refresh,
                                onTrackProgress: _openTrackProgress,
                              ),
                              _ChartsTab(
                                state: state,
                                onRefresh: _refresh,
                              ),
                              _StudentsTab(
                                state: state,
                                onRefresh: _refresh,
                              ),
                              _VrResultsTab(
                                state: state,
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
      ),
    );

    if (widget.bottomNavSpace <= 0) {
      return scaffold;
    }

    // Each tab's list pads itself by the bottom inset, so reporting the
    // bottom bar's height here keeps the last card from hiding under it.
    final mediaQuery = MediaQuery.of(context);

    return MediaQuery(
      data: mediaQuery.copyWith(
        padding: mediaQuery.padding.copyWith(bottom: widget.bottomNavSpace),
      ),
      child: scaffold,
    );
  }

  String _resolveTeacherName(Map<String, dynamic> userData, User user) {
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
      return email.split('@').first;
    }

    return 'Teacher';
  }

  /// Same priority order as the rest of the app: a saved avatar wins
  /// over the Google sign-in photo, which is only a fallback.
  _ResolvedAvatar _resolveAvatar(Map<String, dynamic> userData, User user) {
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

  static String _initialsOf(String name) {
    final parts =
    name.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return 'T';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }
}

class _DashboardState {
  const _DashboardState({this.snapshot, this.error});

  final TeacherDashboardSnapshot? snapshot;
  final String? error;
}

class _ResolvedAvatar {
  const _ResolvedAvatar({this.imageUrl, this.builderConfig});

  final String? imageUrl;
  final AvatarConfig? builderConfig;
}

//==============================================================
// SEGMENTED TAB BAR (same pill control as the Student Dashboard)
//==============================================================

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
                : Colors.white.withValues(alpha: 0.8),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: theme.brightness == Brightness.dark
                  ? AppColors.darkBorder
                  : _Emerald.e200.withValues(alpha: 0.7),
            ),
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
                            ? AppColors.teacher
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: (rawIndex - i).abs() < 0.5
                            ? [
                          BoxShadow(
                            color: AppColors.teacher
                                .withValues(alpha: 0.30),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ]
                            : null,
                      ),
                      alignment: Alignment.center,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          labels[i],
                          maxLines: 1,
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
                ),
            ],
          ),
        );
      },
    );
  }
}

//==============================================================
// HERO — avatar, "Welcome back, name!", subtitle
//==============================================================

class _TeacherHero extends StatelessWidget {
  const _TeacherHero({
    required this.title,
    required this.avatar,
    required this.initials,
  });

  final String title;
  final _ResolvedAvatar avatar;
  final String initials;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: _Emerald.heroGradient,
        ),
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: _Emerald.e600.withValues(alpha: 0.28),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Stack(
        children: [
          // The website's two soft white circles in the corners.
          Positioned(
            right: -46,
            top: -52,
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.10),
              ),
            ),
          ),
          Positioned(
            left: -40,
            bottom: -48,
            child: Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.10),
              ),
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _HeroAvatar(resolved: avatar, initials: initials),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 1),
                          child: Icon(
                            Icons.groups_rounded,
                            size: 22,
                            color: Colors.white.withValues(alpha: 0.95),
                          ),
                        ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.bodyLarge.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 17.5,
                              height: 1.2,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Your teaching overview at a glance.',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: Colors.white.withValues(alpha: 0.88),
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

class _HeroAvatar extends StatelessWidget {
  const _HeroAvatar({required this.resolved, required this.initials});

  final _ResolvedAvatar resolved;
  final String initials;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 62,
      height: 62,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.45),
          width: 3,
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
              ? _initialsText()
              : _AvatarImage(
            url: resolved.imageUrl!,
            fallback: _initialsText(),
          ),
        ),
      ),
    );
  }

  Widget _initialsText() {
    return Text(
      initials,
      style: AppTextStyles.headingSmall.copyWith(
        color: Colors.white,
        fontWeight: FontWeight.w800,
      ),
    );
  }
}

class _AvatarImage extends StatelessWidget {
  const _AvatarImage({required this.url, required this.fallback});

  final String url;
  final Widget fallback;

  @override
  Widget build(BuildContext context) {
    // Uploaded photos are stored as `data:` URIs (base64), which
    // Image.network can't fetch — decode those with Image.memory.
    if (url.startsWith('data:')) {
      final commaIndex = url.indexOf(',');
      final bytes = commaIndex == -1
          ? null
          : _tryDecodeBase64(url.substring(commaIndex + 1));

      if (bytes == null) {
        return fallback;
      }

      return Image.memory(
        bytes,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (context, error, stackTrace) => fallback,
      );
    }

    return Image.network(
      url,
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      errorBuilder: (context, error, stackTrace) => fallback,
    );
  }
}

Uint8List? _tryDecodeBase64(String base64Data) {
  try {
    return base64Decode(base64Data);
  } catch (_) {
    return null;
  }
}

//==============================================================
// OVERVIEW TAB — Quick Action + the four stat cards
//==============================================================

class _OverviewTab extends StatelessWidget {
  const _OverviewTab({
    required this.state,
    required this.onRefresh,
    required this.onTrackProgress,
  });

  final _DashboardState state;
  final Future<void> Function() onRefresh;
  final VoidCallback onTrackProgress;

  @override
  Widget build(BuildContext context) {
    final snapshot = state.snapshot;

    return _TabScroll(
      onRefresh: onRefresh,
      children: [
        const _SectionLabel(
          icon: Icon(
            Icons.check_circle_outline_rounded,
            size: 18,
            color: _Emerald.e600,
          ),
          title: 'Quick Action',
        ),
        const SizedBox(height: 10),
        _QuickActionCard(
          label: 'Track Progress',
          icon: Icons.bar_chart_rounded,
          iconColor: const Color(0xFF9333EA),
          onTap: onTrackProgress,
        ),
        const SizedBox(height: 22),
        const _SectionLabel(
          icon: Icon(
            Icons.dashboard_rounded,
            size: 17,
            color: _Emerald.e600,
          ),
          title: 'Class Overview',
        ),
        const SizedBox(height: 10),
        if (snapshot == null)
          _Pending(error: state.error, onRetry: onRefresh)
        else
          _StatsGrid(stats: snapshot.data.stats),
      ],
    );
  }
}

class _QuickActionCard extends StatefulWidget {
  const _QuickActionCard({
    required this.label,
    required this.icon,
    required this.iconColor,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color iconColor;
  final VoidCallback onTap;

  @override
  State<_QuickActionCard> createState() => _QuickActionCardState();
}

class _QuickActionCardState extends State<_QuickActionCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return AnimatedScale(
      scale: _pressed ? 0.97 : 1,
      duration: const Duration(milliseconds: 120),
      child: Container(
        width: double.infinity,
        height: 84,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: isDark
              ? theme.colorScheme.surface
              : Colors.white.withValues(alpha: 0.85),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isDark ? AppColors.darkBorder : _Emerald.e200,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.18 : 0.05),
              blurRadius: 12,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: widget.onTap,
            onHighlightChanged: (value) => setState(() => _pressed = value),
            child: Column(
              children: [
                Container(
                  height: 4,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(colors: _Emerald.stripGradient),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: Row(
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: widget.iconColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            widget.icon,
                            size: 25,
                            color: widget.iconColor,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            widget.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.arrow_forward_ios_rounded,
                          size: 16,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ],
                    ),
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

/// The four gradient stat cards in a 2 × 2 grid (the website shows
/// them four across, which would be too cramped on a phone).
class _StatsGrid extends StatelessWidget {
  const _StatsGrid({required this.stats});

  final TeacherStats stats;

  @override
  Widget build(BuildContext context) {
    final cards = [
      _StatCard(
        title: 'Total Students',
        icon: const Icon(Icons.groups_rounded, color: Colors.white, size: 24),
        gradient: const [Color(0xFF22C55E), Color(0xFF059669)],
        value: '${stats.totalStudents}',
        caption: 'Assigned at least 1 practical',
      ),
      _StatCard(
        title: 'Avg Completion',
        icon: const LucideDoodleIcon(
          svg: LucideDoodleSvg.checkCircle,
          size: 23,
          color: Colors.white,
        ),
        gradient: const [Color(0xFF3B82F6), Color(0xFF2563EB)],
        value: '${stats.avgCompletion}%',
        caption: 'Of assigned practicals',
      ),
      _StatCard(
        title: 'Avg Performance',
        icon: const Icon(
          Icons.trending_up_rounded,
          color: Colors.white,
          size: 24,
        ),
        gradient: const [Color(0xFFA855F7), Color(0xFF9333EA)],
        value: '${stats.avgPerformance}%',
        caption: 'Class average completion',
      ),
      _StatCard(
        title: 'Top Performers',
        icon: const LucideDoodleIcon(
          svg: LucideDoodleSvg.award,
          size: 23,
          color: Colors.white,
        ),
        gradient: const [Color(0xFFF97316), Color(0xFFEA580C)],
        value: '${stats.topPerformers}',
        caption: 'Above 80% completion',
      ),
    ];

    // One box per row on a phone, all exactly the same size.
    return Column(
      children: [
        for (var i = 0; i < cards.length; i++) ...[
          if (i > 0) const SizedBox(height: 12),
          cards[i],
        ],
      ],
    );
  }
}

/// Every stat box uses this exact height so the column stays uniform
/// regardless of the title, number or caption inside.
const double _kStatCardHeight = 124;

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.title,
    required this.icon,
    required this.gradient,
    required this.value,
    required this.caption,
  });

  final String title;
  final Widget icon;
  final List<Color> gradient;
  final String value;
  final String caption;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) {
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, (1 - t) * 10),
            child: child,
          ),
        );
      },
      child: Container(
        width: double.infinity,
        height: _kStatCardHeight,
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: gradient,
          ),
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: gradient.last.withValues(alpha: 0.28),
              blurRadius: 14,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.94),
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                icon,
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    value,
                    maxLines: 1,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 34,
                      height: 1.05,
                    ),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  caption,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 12.5,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

//==============================================================
// CHARTS TAB — Subject-wise Assignments (tap a subject for the
// same Assigned / Completed tooltip the website shows)
//==============================================================

class _ChartsTab extends StatelessWidget {
  const _ChartsTab({required this.state, required this.onRefresh});

  final _DashboardState state;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final snapshot = state.snapshot;

    return _TabScroll(
      onRefresh: onRefresh,
      children: [
        if (snapshot == null)
          _Pending(error: state.error, onRetry: onRefresh)
        else
          _SectionCard(
            icon: const Icon(
              Icons.bar_chart_rounded,
              size: 20,
              color: _Emerald.e600,
            ),
            title: 'Subject-wise Assignments',
            child: snapshot.data.hasSubjectData
                ? Column(
              children: [
                _SubjectAssignmentsChart(
                  data: snapshot.data.subjectData,
                ),
                const SizedBox(height: 16),
                _SubjectSummaryRow(data: snapshot.data.subjectData),
              ],
            )
                : const ChartEmptyState(
              icon: Icons.science_outlined,
              message:
              'No assignments yet — assign practicals to see chart',
            ),
          ),
      ],
    );
  }
}

class _SubjectAssignmentsChart extends StatefulWidget {
  const _SubjectAssignmentsChart({required this.data});

  final List<TeacherSubjectStat> data;

  @override
  State<_SubjectAssignmentsChart> createState() =>
      _SubjectAssignmentsChartState();
}

class _SubjectAssignmentsChartState extends State<_SubjectAssignmentsChart> {
  static const double _leftPad = 30;
  static const double _topPad = 10;
  static const double _bottomPad = 28;
  static const double _tooltipWidth = 128;

  int? _selected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final data = widget.data;

    var maxValue = 0;
    for (final d in data) {
      maxValue = math.max(maxValue, math.max(d.assigned, d.completed));
    }

    // Whole-number axis (0, 1, 2 …) with at most ~4 gridlines, like the
    // website's chart.
    final int step = math.max<int>(1, (maxValue / 4).ceil());
    final int axisMax =
        step * math.max<int>(1, (maxValue / step).ceil());

    return Column(
      children: [
        SizedBox(
          height: 280,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final chartWidth = constraints.maxWidth - _leftPad;
              final groupWidth = chartWidth / data.length;

              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (details) {
                  final dx = details.localPosition.dx - _leftPad;

                  if (dx < 0 || dx > chartWidth) {
                    setState(() => _selected = null);
                    return;
                  }

                  final index =
                  (dx / groupWidth).floor().clamp(0, data.length - 1).toInt();

                  setState(() {
                    _selected = _selected == index ? null : index;
                  });
                },
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration: const Duration(milliseconds: 750),
                  curve: Curves.easeOutCubic,
                  builder: (context, progress, _) {
                    final selected = _selected;

                    double tooltipLeft = 0;
                    if (selected != null) {
                      final center = _leftPad + groupWidth * (selected + 0.5);
                      tooltipLeft = (center - _tooltipWidth / 2)
                          .clamp(
                        _leftPad,
                        math.max(
                          _leftPad,
                          constraints.maxWidth - _tooltipWidth,
                        ),
                      )
                          .toDouble();
                    }

                    return Stack(
                      children: [
                        Positioned.fill(
                          child: CustomPaint(
                            painter: _AssignmentBarsPainter(
                              data: data,
                              axisMax: axisMax,
                              step: step,
                              progress: progress,
                              selected: selected,
                              leftPad: _leftPad,
                              topPad: _topPad,
                              bottomPad: _bottomPad,
                              gridColor: theme.dividerColor,
                              labelColor: theme.colorScheme.onSurfaceVariant,
                              highlightColor: isDark
                                  ? Colors.white.withValues(alpha: 0.05)
                                  : const Color(0xFFF1F5F9)
                                  .withValues(alpha: 0.9),
                            ),
                          ),
                        ),
                        if (selected != null)
                          Positioned(
                            left: tooltipLeft,
                            top: _topPad + 2,
                            width: _tooltipWidth,
                            child: _ChartTooltip(stat: data[selected]),
                          ),
                      ],
                    );
                  },
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            _LegendItem(color: _kAssignedColor, label: 'Assigned'),
            SizedBox(width: 18),
            _LegendItem(color: _kCompletedColor, label: 'Completed'),
          ],
        ),
      ],
    );
  }
}

class _ChartTooltip extends StatelessWidget {
  const _ChartTooltip({required this.stat});

  final TeacherSubjectStat stat;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.14),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            stat.subject,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            'Assigned : ${stat.assigned}',
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: _kAssignedColor,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Completed : ${stat.completed}',
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: _kCompletedColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 11,
          height: 11,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
      ],
    );
  }
}

class _AssignmentBarsPainter extends CustomPainter {
  _AssignmentBarsPainter({
    required this.data,
    required this.axisMax,
    required this.step,
    required this.progress,
    required this.selected,
    required this.leftPad,
    required this.topPad,
    required this.bottomPad,
    required this.gridColor,
    required this.labelColor,
    required this.highlightColor,
  });

  final List<TeacherSubjectStat> data;
  final int axisMax;
  final int step;
  final double progress;
  final int? selected;
  final double leftPad;
  final double topPad;
  final double bottomPad;
  final Color gridColor;
  final Color labelColor;
  final Color highlightColor;

  @override
  void paint(Canvas canvas, Size size) {
    final chartWidth = size.width - leftPad;
    final chartHeight = size.height - topPad - bottomPad;
    final groupWidth = chartWidth / data.length;
    final ticks = axisMax ~/ step;

    // Highlight behind the tapped subject (website: light cursor fill).
    if (selected != null) {
      canvas.drawRect(
        Rect.fromLTWH(
          leftPad + groupWidth * selected!,
          topPad,
          groupWidth,
          chartHeight,
        ),
        Paint()..color = highlightColor,
      );
    }

    // Dashed gridlines + y-axis numbers.
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;

    for (var i = 0; i <= ticks; i++) {
      final value = i * step;
      final y = topPad + chartHeight * (1 - value / axisMax);

      _drawDashedLine(
        canvas,
        Offset(leftPad, y),
        Offset(size.width, y),
        gridPaint,
      );

      final label = TextPainter(
        text: TextSpan(
          text: '$value',
          style: TextStyle(color: labelColor, fontSize: 11),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      label.paint(
        canvas,
        Offset(leftPad - 8 - label.width, y - label.height / 2),
      );
    }

    // Bars + subject labels.
    final barWidth = math.min(40.0, groupWidth * 0.26);
    const gap = 6.0;

    for (var i = 0; i < data.length; i++) {
      final stat = data[i];
      final center = leftPad + groupWidth * (i + 0.5);
      final startX = center - (barWidth * 2 + gap) / 2;

      _drawBar(
        canvas,
        x: startX,
        width: barWidth,
        value: stat.assigned,
        chartHeight: chartHeight,
        color: _kAssignedColor,
      );
      _drawBar(
        canvas,
        x: startX + barWidth + gap,
        width: barWidth,
        value: stat.completed,
        chartHeight: chartHeight,
        color: _kCompletedColor,
      );

      final subject = TextPainter(
        text: TextSpan(
          text: stat.subject,
          style: TextStyle(color: labelColor, fontSize: 12),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      subject.paint(
        canvas,
        Offset(center - subject.width / 2, topPad + chartHeight + 9),
      );
    }
  }

  void _drawBar(
      Canvas canvas, {
        required double x,
        required double width,
        required int value,
        required double chartHeight,
        required Color color,
      }) {
    if (value <= 0) return;

    final height = chartHeight * (value / axisMax) * progress;

    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTWH(x, topPad + chartHeight - height, width, height),
        topLeft: const Radius.circular(5),
        topRight: const Radius.circular(5),
      ),
      Paint()..color = color,
    );
  }

  void _drawDashedLine(Canvas canvas, Offset a, Offset b, Paint paint) {
    const dash = 3.0;
    const space = 3.0;
    var x = a.dx;

    while (x < b.dx) {
      canvas.drawLine(
        Offset(x, a.dy),
        Offset(math.min(x + dash, b.dx), a.dy),
        paint,
      );
      x += dash + space;
    }
  }

  @override
  bool shouldRepaint(covariant _AssignmentBarsPainter old) {
    return old.data != data ||
        old.axisMax != axisMax ||
        old.progress != progress ||
        old.selected != selected ||
        old.gridColor != gridColor ||
        old.labelColor != labelColor ||
        old.highlightColor != highlightColor;
  }
}

/// Three small per-subject summaries under the chart (completed out of
/// assigned) — quick numbers without needing to tap a bar.
class _SubjectSummaryRow extends StatelessWidget {
  const _SubjectSummaryRow({required this.data});

  final List<TeacherSubjectStat> data;

  static List<Color> _gradientFor(String subject) {
    switch (subject.toLowerCase()) {
      case 'physics':
        return const [Color(0xFF3B82F6), Color(0xFF6366F1)];
      case 'chemistry':
        return const [Color(0xFFF97316), Color(0xFFEC4899)];
      default:
        return const [Color(0xFF22C55E), Color(0xFF14B8A6)];
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      children: [
        for (var i = 0; i < data.length; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
              decoration: BoxDecoration(
                color: _gradientFor(data[i].subject)
                    .first
                    .withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: _gradientFor(data[i].subject),
                      ),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Center(
                      child: subjectLabIcon(
                        data[i].subject,
                        size: 17,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    data[i].subject,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${data[i].completed}/${data[i].assigned} done',
                    style: TextStyle(
                      fontSize: 10.5,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

//==============================================================
// STUDENTS TAB — "Recent Student Activity"
//==============================================================

class _StudentsTab extends StatefulWidget {
  const _StudentsTab({required this.state, required this.onRefresh});

  final _DashboardState state;
  final Future<void> Function() onRefresh;

  @override
  State<_StudentsTab> createState() => _StudentsTabState();
}

class _StudentsTabState extends State<_StudentsTab> {
  /// The website lists the first 5 students and then offers
  /// "View All Students"; here that button simply expands the list.
  static const int _previewCount = 5;

  bool _showAll = false;

  @override
  Widget build(BuildContext context) {
    final snapshot = widget.state.snapshot;

    if (snapshot == null) {
      return _TabScroll(
        onRefresh: widget.onRefresh,
        children: [
          _Pending(error: widget.state.error, onRetry: widget.onRefresh),
        ],
      );
    }

    final rows = snapshot.data.studentRows;
    final visible = _showAll ? rows : rows.take(_previewCount).toList();

    return _TabScroll(
      onRefresh: widget.onRefresh,
      children: [
        _SectionCard(
          icon: const Icon(
            Icons.trending_up_rounded,
            size: 20,
            color: _Emerald.e600,
          ),
          title: 'Recent Student Activity',
          trailing: rows.isEmpty
              ? null
              : _Pill(
            text: '${rows.length} '
                '${rows.length == 1 ? 'student' : 'students'}',
          ),
          child: rows.isEmpty
              ? const _EmptyBlock(
            icon: Icons.groups_rounded,
            message: 'No student activity found',
          )
              : Column(
            children: [
              for (var i = 0; i < visible.length; i++) ...[
                if (i > 0) const SizedBox(height: 10),
                _StudentRowCard(row: visible[i]),
              ],
              if (rows.length > _previewCount) ...[
                const SizedBox(height: 12),
                TextButton.icon(
                  onPressed: () => setState(() => _showAll = !_showAll),
                  style: TextButton.styleFrom(
                    foregroundColor: _Emerald.e600,
                  ),
                  icon: Icon(
                    _showAll
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.add_rounded,
                    size: 20,
                  ),
                  label: Text(
                    _showAll
                        ? 'Show Less'
                        : 'View All Students (${rows.length})',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _StudentRowCard extends StatelessWidget {
  const _StudentRowCard({required this.row});

  final TeacherStudentRow row;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accent = isDark ? _Emerald.e300 : _Emerald.e700;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark
            ? AppColors.darkSurfaceSoft
            : _Emerald.e50.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark
              ? AppColors.darkBorder
              : _Emerald.e100.withValues(alpha: 0.9),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [_Emerald.e500, _Emerald.teal500],
                  ),
                  borderRadius: BorderRadius.circular(13),
                ),
                alignment: Alignment.center,
                child: Text(
                  _initial(row.name),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      row.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      row.rollNo,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: accent,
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
              _CountBadge(label: 'Assigned', value: row.assigned),
              const SizedBox(width: 8),
              _CountBadge(label: 'Completed', value: row.completed),
              const SizedBox(width: 12),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: LinearProgressIndicator(
                    value: (row.average / 100).clamp(0.0, 1.0).toDouble(),
                    minHeight: 7,
                    backgroundColor: isDark
                        ? AppColors.darkSurfaceMuted
                        : const Color(0xFFE5E7EB),
                    valueColor: const AlwaysStoppedAnimation(_Emerald.e500),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${row.average}%',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: theme.colorScheme.onSurface,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static String _initial(String name) {
    final trimmed = name.trim();
    return trimmed.isEmpty ? '?' : trimmed[0].toUpperCase();
  }
}

class _CountBadge extends StatelessWidget {
  const _CountBadge({required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: _Emerald.e500.withValues(alpha: isDark ? 0.18 : 0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$value',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: isDark ? _Emerald.e300 : _Emerald.e700,
            ),
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

//==============================================================
// VR RESULTS TAB — "VR Practical Results"
// (real marks Unity reported, read from `vr_attempts`)
//==============================================================

class _VrResultsTab extends StatefulWidget {
  const _VrResultsTab({required this.state, required this.onRefresh});

  final _DashboardState state;
  final Future<void> Function() onRefresh;

  @override
  State<_VrResultsTab> createState() => _VrResultsTabState();
}

class _VrResultsTabState extends State<_VrResultsTab> {
  /// The website shows the first 6 results and then offers
  /// "Show all N results".
  static const int _previewCount = 6;

  bool _showAll = false;

  @override
  Widget build(BuildContext context) {
    final snapshot = widget.state.snapshot;

    if (snapshot == null) {
      return _TabScroll(
        onRefresh: widget.onRefresh,
        children: [
          _Pending(error: widget.state.error, onRetry: widget.onRefresh),
        ],
      );
    }

    final results = snapshot.vrResults;
    final visible = _showAll ? results : results.take(_previewCount).toList();
    final average = results.isEmpty
        ? 0
        : (results.fold<int>(0, (total, r) => total + r.percentage) /
        results.length)
        .round();

    return _TabScroll(
      onRefresh: widget.onRefresh,
      children: [
        _SectionCard(
          icon: const LucideDoodleIcon(
            svg: _kGlassesSvg,
            size: 22,
            color: _Emerald.e600,
          ),
          title: 'VR Practical Results',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (results.isNotEmpty) ...[
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _Pill(text: '${results.length} performed'),
                    _Pill(text: 'Avg score $average%'),
                  ],
                ),
                const SizedBox(height: 14),
                for (var i = 0; i < visible.length; i++) ...[
                  if (i > 0) const SizedBox(height: 12),
                  _VrResultCard(
                    key: ValueKey(visible[i].id),
                    result: visible[i],
                  ),
                ],
                if (results.length > _previewCount) ...[
                  const SizedBox(height: 10),
                  Center(
                    child: TextButton(
                      onPressed: () => setState(() => _showAll = !_showAll),
                      style: TextButton.styleFrom(
                        foregroundColor: _Emerald.e600,
                      ),
                      child: Text(
                        _showAll
                            ? 'Show less'
                            : 'Show all ${results.length} results',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 10),
              ] else
                const _EmptyBlock(
                  icon: Icons.view_in_ar_rounded,
                  message: 'No student has completed a VR practical yet',
                ),
              Text(
                'Showing only students of your organization to whom you '
                    'assigned practicals of your subject. Marks are '
                    'calculated inside the VR scenario from each student\'s '
                    'actual actions; if a student attempted a practical more '
                    'than once, the best attempt is shown.',
                style: AppTextStyles.caption.copyWith(
                  fontSize: 11.5,
                  height: 1.45,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _VrResultCard extends StatefulWidget {
  const _VrResultCard({super.key, required this.result});

  final TeacherVrResult result;

  @override
  State<_VrResultCard> createState() => _VrResultCardState();
}

class _VrResultCardState extends State<_VrResultCard> {
  bool _expanded = false;

  /// Website `scoreBadgeClass`: green >= 80, amber >= 50, else red.
  Color _marksColor(int percentage) {
    if (percentage >= 80) return AppColors.success;
    if (percentage >= 50) return AppColors.warning;
    return AppColors.error;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final result = widget.result;
    final hasSteps = result.steps.isNotEmpty;
    final marksColor = _marksColor(result.percentage);
    final accent = isDark ? _Emerald.e300 : _Emerald.e700;

    final valueStyle = TextStyle(
      fontSize: 14.5,
      fontWeight: FontWeight.w500,
      color: theme.colorScheme.onSurface,
    );

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: isDark
            ? AppColors.darkSurfaceSoft
            : _Emerald.e50.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark
              ? AppColors.darkBorder
              : _Emerald.e100.withValues(alpha: 0.9),
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: hasSteps ? () => setState(() => _expanded = !_expanded) : null,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Roll No · Student
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 5,
                      child: _LabeledValue(
                        label: 'Roll No',
                        child: Text(
                          result.rollNo,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: accent,
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 6,
                      child: _LabeledValue(
                        label: 'Student',
                        child: Text(
                          result.studentName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: valueStyle.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    if (hasSteps)
                      AnimatedRotation(
                        // Down arrow when closed, up arrow when open.
                        turns: _expanded ? 0.5 : 0,
                        duration: const Duration(milliseconds: 200),
                        child: Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: accent,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 14),

                // VR Practical (scenario + lab) · Marks
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _LabeledValue(
                        label: 'VR Practical',
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              result.scenarioTitle,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: valueStyle.copyWith(height: 1.3),
                            ),
                            if (result.labTitle.trim().isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Text(
                                  result.labTitle.trim(),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    _LabeledValue(
                      label: 'Marks',
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: marksColor.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: marksColor.withValues(alpha: 0.45),
                          ),
                        ),
                        child: Text(
                          result.marksText,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: marksColor,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Mistakes · Time · Attempts · Date
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 3,
                      child: _LabeledValue(
                        label: 'Mistakes',
                        child: Text(
                          result.mistakes?.toString() ?? '-',
                          style: valueStyle,
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 3,
                      child: _LabeledValue(
                        label: 'Time',
                        child: Text(result.timeText, style: valueStyle),
                      ),
                    ),
                    Expanded(
                      flex: 3,
                      child: _LabeledValue(
                        label: 'Attempts',
                        child: Text('${result.attempts}', style: valueStyle),
                      ),
                    ),
                    Expanded(
                      flex: 4,
                      child: _LabeledValue(
                        label: 'Date',
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            result.completedAt == null
                                ? '-'
                                : _formatShortDate(result.completedAt!),
                            maxLines: 1,
                            style: valueStyle.copyWith(
                              fontSize: 12.5,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                AnimatedSize(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.topCenter,
                  child: _expanded && hasSteps
                      ? _StepGrid(steps: result.steps)
                      : const SizedBox(width: double.infinity),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A column heading (same names as the website's table) over its value.
class _LabeledValue extends StatelessWidget {
  const _LabeledValue({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: isDark ? _Emerald.e300 : _Emerald.e900,
          ),
        ),
        const SizedBox(height: 5),
        child,
      ],
    );
  }
}

/// What the chevron reveals — the website's step list: a green tick
/// (full marks) or red cross, the step name and its score, two steps
/// per row.
class _StepGrid extends StatelessWidget {
  const _StepGrid({required this.steps});

  final List<TeacherVrStep> steps;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: _Emerald.e500.withValues(alpha: isDark ? 0.10 : 0.07),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            for (var i = 0; i < steps.length; i += 2) ...[
              if (i > 0) const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: _StepTile(step: steps[i])),
                  const SizedBox(width: 14),
                  Expanded(
                    child: i + 1 < steps.length
                        ? _StepTile(step: steps[i + 1])
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StepTile extends StatelessWidget {
  const _StepTile({required this.step});

  final TeacherVrStep step;

  static String _fmt(num value) {
    return value % 1 == 0 ? value.toInt().toString() : value.toStringAsFixed(1);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      children: [
        step.correct
            ? const LucideDoodleIcon(
          svg: LucideDoodleSvg.checkCircle,
          size: 20,
          color: _Emerald.e500,
        )
            : const LucideDoodleIcon(
          svg: _kCircleXSvg,
          size: 20,
          color: Color(0xFFEF4444),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            step.displayName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13.5,
              color: theme.colorScheme.onSurface,
            ),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          '${_fmt(step.marks)}/${_fmt(step.maxMarks)}',
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: theme.colorScheme.onSurface,
          ),
        ),
      ],
    );
  }
}

const List<String> _kMonths = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

/// "Sep 21, 2026" — same format as the website's table.
String _formatShortDate(DateTime date) {
  return '${_kMonths[date.month - 1]} ${date.day}, ${date.year}';
}

//==============================================================
// SHARED WIDGETS
//==============================================================

/// A tab's scrollable body: pull-to-refresh, screen padding, and a
/// centered max width so it still looks right on tablets.
class _TabScroll extends StatelessWidget {
  const _TabScroll({required this.onRefresh, required this.children});

  final Future<void> Function() onRefresh;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return RefreshIndicator(
      onRefresh: onRefresh,
      color: AppColors.teacher,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          AppSpacing.screenPadding,
          10,
          AppSpacing.screenPadding,
          bottomInset + 32,
        ),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppSpacing.contentMaxWidth,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children,
              ),
            ),
          ),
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
    final isDark = theme.brightness == Brightness.dark;

    return Row(
      children: [
        icon,
        const SizedBox(width: 8),
        Text(
          title,
          style: AppTextStyles.headingSmall.copyWith(
            fontSize: 15.5,
            color: isDark ? theme.colorScheme.onSurface : _Emerald.e900,
          ),
        ),
      ],
    );
  }
}

/// White rounded card with the website's thin emerald → teal accent
/// strip across the top and an icon + title header.
class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.icon,
    required this.title,
    required this.child,
    this.trailing,
  });

  final Widget icon;
  final String title;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: isDark
            ? theme.colorScheme.surface
            : Colors.white.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : _Emerald.e200,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.18 : 0.045),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 4,
            decoration: const BoxDecoration(
              gradient: LinearGradient(colors: _Emerald.stripGradient),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    icon,
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        title,
                        style: AppTextStyles.headingSmall.copyWith(
                          fontSize: 15,
                          color: isDark
                              ? theme.colorScheme.onSurface
                              : _Emerald.e900,
                        ),
                      ),
                    ),
                    ?trailing,
                  ],
                ),
                const SizedBox(height: 14),
                child,
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Small rounded badge ("1 performed", "Avg score 80%", "2 students").
class _Pill extends StatelessWidget {
  const _Pill({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      decoration: BoxDecoration(
        color: _Emerald.e500.withValues(alpha: isDark ? 0.18 : 0.10),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark
              ? _Emerald.e500.withValues(alpha: 0.4)
              : _Emerald.e200,
        ),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: isDark ? _Emerald.e300 : _Emerald.e700,
        ),
      ),
    );
  }
}

class _EmptyBlock extends StatelessWidget {
  const _EmptyBlock({required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 28),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 42,
              color: theme.colorScheme.onSurfaceVariant
                  .withValues(alpha: 0.35),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppTextStyles.bodySmall.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shown inside a tab while the first load is running, or if it failed
/// before any data arrived.
class _Pending extends StatelessWidget {
  const _Pending({this.error, this.onRetry});

  final String? error;
  final Future<void> Function()? onRetry;

  @override
  Widget build(BuildContext context) {
    if (error != null) {
      return _DashboardErrorView(message: error!, onRetry: onRetry);
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 56),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(
            width: 32,
            height: 32,
            child: CircularProgressIndicator(
              strokeWidth: 3,
              color: _Emerald.e600,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Loading dashboard...',
            style: AppTextStyles.bodyMedium.copyWith(
              fontWeight: FontWeight.w600,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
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
