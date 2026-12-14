import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/website_floating_doodles.dart';
import 'student_sign_in_screen.dart';
import 'teacher_sign_in_screen.dart';

class RoleSelectionScreen extends StatefulWidget {
  const RoleSelectionScreen({super.key});

  @override
  State<RoleSelectionScreen> createState() {
    return _RoleSelectionScreenState();
  }
}

class _RoleSelectionScreenState extends State<RoleSelectionScreen>
    with TickerProviderStateMixin {
  late final AnimationController _entranceController;

  late final Animation<double> _fadeAnimation;
  late final Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _entranceController,
      curve: Curves.easeOut,
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.04),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: Curves.easeOutCubic,
      ),
    );

    _entranceController.forward();
  }

  void _openStudentSignIn() {
    _openScreen(const StudentSignInScreen());
  }

  void _openTeacherSignIn() {
    _openScreen(const TeacherSignInScreen());
  }

  void _openScreen(Widget screen) {
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(
          milliseconds: 360,
        ),
        reverseTransitionDuration: const Duration(
          milliseconds: 260,
        ),
        pageBuilder: (
            context,
            animation,
            secondaryAnimation,
            ) {
          return screen;
        },
        transitionsBuilder: (
            context,
            animation,
            secondaryAnimation,
            child,
            ) {
          final curvedAnimation = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );

          final pageSlide = Tween<Offset>(
            begin: const Offset(0.04, 0),
            end: Offset.zero,
          ).animate(curvedAnimation);

          return FadeTransition(
            opacity: curvedAnimation,
            child: SlideTransition(
              position: pageSlide,
              child: child,
            ),
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    _entranceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark =
        theme.brightness == Brightness.dark;

    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: WebsiteFloatingDoodles(
              layout: _kRoleSelectionDoodleLayout,
              isDark: isDark,
              lightGradientColors: const [
                Color(0xFFE6F7F1), // soft mint green
                Color(0xFFE3F2FD), // soft sky blue
                Color(0xFFEAF6FB), // pale blue-green blend
              ],
            ),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (
                  context,
                  constraints,
                  ) {
                final isShort =
                    constraints.maxHeight < 700;

                final isVeryShort =
                    constraints.maxHeight < 620;

                final isNarrow =
                    constraints.maxWidth < 360;

                final horizontalPadding =
                isNarrow ? 18.0 : 28.0;

                final cardHeight = isVeryShort
                    ? 86.0
                    : isShort
                    ? 94.0
                    : 102.0;

                return FadeTransition(
                  opacity: _fadeAnimation,
                  child: SlideTransition(
                    position: _slideAnimation,
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        horizontalPadding,
                        isVeryShort ? 12 : 22,
                        horizontalPadding,
                        isVeryShort ? 10 : 18,
                      ),
                      child: Column(
                        children: [
                          const Spacer(
                            flex: 3,
                          ),
                          _WelcomeSection(
                            isCompact: isShort,
                            isNarrow: isNarrow,
                          ),
                          SizedBox(
                            height: isVeryShort
                                ? 20
                                : isShort
                                ? 30
                                : 40,
                          ),
                          _PortalCard(
                            height: cardHeight,
                            title: 'Student Portal',
                            subtitle:
                            'Virtual labs, practical guides and AI learning support.',
                            icon: Icons.school_rounded,
                            colors: const [
                              AppColors.primary,
                              AppColors.secondary,
                            ],
                            onTap: _openStudentSignIn,
                          ),
                          SizedBox(
                            height: isVeryShort
                                ? 10
                                : isShort
                                ? 12
                                : 14,
                          ),
                          _PortalCard(
                            height: cardHeight,
                            title: 'Teacher Portal',
                            subtitle:
                            'Assign practicals and monitor student progress.',
                            icon:
                            Icons.co_present_rounded,
                            colors: const [
                              Color(0xFF0ABF9F),
                              AppColors.teacher,
                            ],
                            onTap: _openTeacherSignIn,
                          ),
                          const Spacer(
                            flex: 4,
                          ),
                          const _AccountNotice(),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _WelcomeSection extends StatelessWidget {
  const _WelcomeSection({
    required this.isCompact,
    required this.isNarrow,
  });

  final bool isCompact;
  final bool isNarrow;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final headingSize = isNarrow
        ? 28.0
        : isCompact
        ? 30.0
        : 34.0;

    return Column(
      children: [
        Text(
          'Welcome to\nVR LabeXplorer',
          textAlign: TextAlign.center,
          style: AppTextStyles.displayLarge.copyWith(
            color: theme.colorScheme.onSurface,
            fontSize: headingSize,
            height: 1.14,
            letterSpacing: -0.7,
          ),
        ),
        SizedBox(
          height: isCompact ? 8 : 12,
        ),
        Text(
          'Choose the portal you want\nto continue with.',
          textAlign: TextAlign.center,
          style: AppTextStyles.bodyLarge.copyWith(
            color:
            theme.colorScheme.onSurfaceVariant,
            height: 1.45,
          ),
        ),
      ],
    );
  }
}

class _PortalCard extends StatefulWidget {
  const _PortalCard({
    required this.height,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.colors,
    required this.onTap,
  });

  final double height;
  final String title;
  final String subtitle;
  final IconData icon;
  final List<Color> colors;
  final VoidCallback onTap;

  @override
  State<_PortalCard> createState() {
    return _PortalCardState();
  }
}

class _PortalCardState extends State<_PortalCard> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final isCompact =
        widget.height < 96;

    return AnimatedScale(
      scale: _isPressed ? 0.975 : 1,
      duration: const Duration(
        milliseconds: 120,
      ),
      curve: Curves.easeOut,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: widget.onTap,
          onHighlightChanged: (value) {
            setState(() {
              _isPressed = value;
            });
          },
          borderRadius: BorderRadius.circular(
            22,
          ),
          child: Ink(
            width: double.infinity,
            height: widget.height,
            padding: EdgeInsets.symmetric(
              horizontal: isCompact ? 14 : 16,
              vertical: isCompact ? 10 : 12,
            ),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: widget.colors,
              ),
              borderRadius: BorderRadius.circular(
                22,
              ),
              border: Border.all(
                color: Colors.white.withValues(
                  alpha: 0.22,
                ),
              ),
              boxShadow: [
                BoxShadow(
                  color: widget.colors.first
                      .withValues(
                    alpha: 0.25,
                  ),
                  blurRadius: 18,
                  offset: const Offset(
                    0,
                    9,
                  ),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: isCompact ? 44 : 48,
                  height: isCompact ? 44 : 48,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(
                      alpha: 0.15,
                    ),
                    borderRadius:
                    BorderRadius.circular(
                      15,
                    ),
                    border: Border.all(
                      color: Colors.white.withValues(
                        alpha: 0.22,
                      ),
                    ),
                  ),
                  child: Icon(
                    widget.icon,
                    color: Colors.white,
                    size: isCompact ? 24 : 27,
                  ),
                ),
                const SizedBox(
                  width: 13,
                ),
                Expanded(
                  child: Column(
                    mainAxisAlignment:
                    MainAxisAlignment.center,
                    crossAxisAlignment:
                    CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.title,
                        maxLines: 1,
                        overflow:
                        TextOverflow.ellipsis,
                        style: AppTextStyles
                            .headingSmall
                            .copyWith(
                          color: Colors.white,
                          fontSize:
                          isCompact ? 16 : 18,
                          fontWeight:
                          FontWeight.w800,
                        ),
                      ),
                      const SizedBox(
                        height: 3,
                      ),
                      Text(
                        widget.subtitle,
                        maxLines: 2,
                        overflow:
                        TextOverflow.ellipsis,
                        style: AppTextStyles
                            .bodySmall
                            .copyWith(
                          color: Colors.white
                              .withValues(
                            alpha: 0.86,
                          ),
                          fontSize:
                          isCompact ? 11 : 12,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(
                  width: 8,
                ),
                Container(
                  width: isCompact ? 34 : 38,
                  height: isCompact ? 34 : 38,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.arrow_forward_rounded,
                    color: widget.colors.last,
                    size: isCompact ? 19 : 21,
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

class _AccountNotice extends StatelessWidget {
  const _AccountNotice();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 11,
      ),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface
            .withValues(
          alpha: 0.94,
        ),
        borderRadius: BorderRadius.circular(
          19,
        ),
        border: Border.all(
          color: theme.dividerColor,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(
              alpha: 0.05,
            ),
            blurRadius: 14,
            offset: const Offset(
              0,
              7,
            ),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.primary
                  .withValues(
                alpha: 0.09,
              ),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.info_outline_rounded,
              color: AppColors.primary,
              size: 20,
            ),
          ),
          const SizedBox(
            width: 11,
          ),
          Expanded(
            child: Text.rich(
              TextSpan(
                style: AppTextStyles.bodySmall
                    .copyWith(
                  color: theme.colorScheme
                      .onSurfaceVariant,
                  height: 1.4,
                ),
                children: const [
                  TextSpan(
                    text:
                    'Accounts are created through the ',
                  ),
                  TextSpan(
                    text: 'VR LabeXplorer',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontWeight:
                      FontWeight.w700,
                    ),
                  ),
                  TextSpan(
                    text: ' website.',
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

//==============================================================
// ROLE SELECTION DOODLE LAYOUT
//==============================================================
//
// Uses the shared WebsiteFloatingDoodles widget (see
// core/widgets/website_floating_doodles.dart) — same icons, colors and
// motion as the website's LandingPage (density="high", 15 icons,
// colorScheme="mixed"), but positioned to stay clear of the welcome
// text and the two portal cards, which run almost the full height of
// this screen.
const List<WebsiteDoodleSpec> _kRoleSelectionDoodleLayout = [
  WebsiteDoodleSpec(top: 0.04, left: 0.10, size: 30, rotationDeg: -12, delaySeconds: 0.0, speedSeconds: 7.0),
  WebsiteDoodleSpec(top: 0.05, left: 0.85, size: 24, rotationDeg: 18, delaySeconds: 0.6, speedSeconds: 8.5),
  WebsiteDoodleSpec(top: 0.03, left: 0.45, size: 18, rotationDeg: 6, delaySeconds: 1.1, speedSeconds: 6.2),
  WebsiteDoodleSpec(top: 0.15, left: 0.05, size: 22, rotationDeg: 10, delaySeconds: 1.4, speedSeconds: 7.8),
  WebsiteDoodleSpec(top: 0.18, left: 0.90, size: 26, rotationDeg: -14, delaySeconds: 0.4, speedSeconds: 8.2),
  WebsiteDoodleSpec(top: 0.32, left: 0.04, size: 20, rotationDeg: 16, delaySeconds: 1.7, speedSeconds: 6.9),
  WebsiteDoodleSpec(top: 0.36, left: 0.92, size: 24, rotationDeg: -10, delaySeconds: 0.2, speedSeconds: 9.1),
  WebsiteDoodleSpec(top: 0.50, left: 0.03, size: 18, rotationDeg: 8, delaySeconds: 0.9, speedSeconds: 7.3),
  WebsiteDoodleSpec(top: 0.52, left: 0.94, size: 22, rotationDeg: -18, delaySeconds: 1.9, speedSeconds: 8.6),
  WebsiteDoodleSpec(top: 0.66, left: 0.05, size: 24, rotationDeg: 12, delaySeconds: 0.5, speedSeconds: 6.4),
  WebsiteDoodleSpec(top: 0.68, left: 0.90, size: 20, rotationDeg: -8, delaySeconds: 1.2, speedSeconds: 8.9),
  WebsiteDoodleSpec(top: 0.82, left: 0.08, size: 20, rotationDeg: 14, delaySeconds: 0.8, speedSeconds: 7.1),
  WebsiteDoodleSpec(top: 0.84, left: 0.88, size: 26, rotationDeg: -16, delaySeconds: 1.6, speedSeconds: 9.4),
  WebsiteDoodleSpec(top: 0.94, left: 0.30, size: 18, rotationDeg: 6, delaySeconds: 0.3, speedSeconds: 6.7),
  WebsiteDoodleSpec(top: 0.96, left: 0.62, size: 20, rotationDeg: -10, delaySeconds: 1.0, speedSeconds: 8.0),
];
