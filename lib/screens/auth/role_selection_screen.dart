import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import 'sign_in_screen.dart';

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
  late final AnimationController _floatingController;

  late final Animation<double> _fadeAnimation;
  late final Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );

    _floatingController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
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

    _floatingController.repeat();
  }

  void _openSignIn(UserRole role) {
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
          return SignInScreen(
            role: role,
          );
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
    _floatingController.dispose();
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
            child: _AnimatedScienceBackground(
              controller: _floatingController,
              isDark: isDark,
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
                            onTap: () {
                              _openSignIn(
                                UserRole.student,
                              );
                            },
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
                            onTap: () {
                              _openSignIn(
                                UserRole.teacher,
                              );
                            },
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

class _AnimatedScienceBackground
    extends StatelessWidget {
  const _AnimatedScienceBackground({
    required this.controller,
    required this.isDark,
  });

  final AnimationController controller;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);

    return AnimatedBuilder(
      animation: controller,
      builder: (
          context,
          child,
          ) {
        final value =
            controller.value * math.pi * 2;

        return ColoredBox(
          color: isDark
              ? AppColors.darkBackground
              : AppColors.background,
          child: Stack(
            children: [
              Positioned(
                top: -size.width * 0.24,
                right: -size.width * 0.18,
                child: _GlowCircle(
                  size: size.width * 0.62,
                  color:
                  AppColors.scienceBlue,
                  opacity:
                  isDark ? 0.12 : 0.055,
                ),
              ),

              Positioned(
                bottom: -size.width * 0.30,
                left: -size.width * 0.18,
                child: _GlowCircle(
                  size: size.width * 0.68,
                  color:
                  AppColors.scienceCyan,
                  opacity:
                  isDark ? 0.11 : 0.06,
                ),
              ),

              Positioned(
                top: size.height * 0.07 +
                    math.sin(value) * 7,
                left: 25 +
                    math.cos(value) * 4,
                child: Transform.rotate(
                  angle:
                  -0.18 + math.sin(value) * 0.04,
                  child: Icon(
                    Icons.biotech_outlined,
                    size: size.width * 0.17,
                    color: AppColors.primary
                        .withValues(
                      alpha:
                      isDark ? 0.11 : 0.10,
                    ),
                  ),
                ),
              ),

              Positioned(
                top: size.height * 0.08 +
                    math.cos(value * 0.85) * 6,
                right: 27 +
                    math.sin(value * 0.85) * 4,
                child: Transform.rotate(
                  angle:
                  0.18 + math.cos(value) * 0.04,
                  child: Icon(
                    Icons.science_outlined,
                    size: size.width * 0.15,
                    color: AppColors.secondary
                        .withValues(
                      alpha:
                      isDark ? 0.11 : 0.09,
                    ),
                  ),
                ),
              ),

              Positioned(
                top: size.height * 0.34 +
                    math.sin(
                      value + 1.4,
                    ) *
                        8,
                right: 8 +
                    math.cos(
                      value + 1.4,
                    ) *
                        4,
                child: Transform.rotate(
                  angle:
                  -0.18 + math.sin(value) * 0.05,
                  child: Icon(
                    Icons.science_rounded,
                    size: size.width * 0.15,
                    color:
                    AppColors.sciencePurple
                        .withValues(
                      alpha:
                      isDark ? 0.10 : 0.075,
                    ),
                  ),
                ),
              ),

              Positioned(
                top: size.height * 0.42 +
                    math.cos(
                      value + 0.7,
                    ) *
                        7,
                left: 17 +
                    math.sin(
                      value + 0.7,
                    ) *
                        5,
                child: Icon(
                  Icons.bubble_chart_outlined,
                  size: size.width * 0.13,
                  color: AppColors.primary
                      .withValues(
                    alpha:
                    isDark ? 0.10 : 0.07,
                  ),
                ),
              ),

              Positioned(
                bottom: size.height * 0.10 +
                    math.sin(
                      value + 2.2,
                    ) *
                        7,
                right: 18 +
                    math.cos(
                      value + 2.2,
                    ) *
                        5,
                child: Transform.rotate(
                  angle: math.sin(value) * 0.04,
                  child: Icon(
                    Icons.hub_outlined,
                    size: size.width * 0.14,
                    color: AppColors.secondary
                        .withValues(
                      alpha:
                      isDark ? 0.10 : 0.07,
                    ),
                  ),
                ),
              ),

              Positioned(
                bottom: size.height * 0.04 +
                    math.cos(
                      value + 1,
                    ) *
                        6,
                left: 21 +
                    math.sin(
                      value + 1,
                    ) *
                        4,
                child: Transform.rotate(
                  angle:
                  -0.16 + math.cos(value) * 0.04,
                  child: Icon(
                    Icons.local_drink_outlined,
                    size: size.width * 0.15,
                    color: AppColors.scienceCyan
                        .withValues(
                      alpha:
                      isDark ? 0.10 : 0.075,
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

class _GlowCircle extends StatelessWidget {
  const _GlowCircle({
    required this.size,
    required this.color,
    required this.opacity,
  });

  final double size;
  final Color color;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(
          alpha: opacity,
        ),
        shape: BoxShape.circle,
      ),
    );
  }
}