import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../services/session_service.dart';
import '../auth/role_selection_screen.dart';
import '../student/student_shell.dart';
import '../teacher/teacher_shell.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() {
    return _SplashScreenState();
  }
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _entranceController;
  late final AnimationController _floatingController;

  late final Animation<double> _fadeAnimation;
  late final Animation<double> _scaleAnimation;
  late final Animation<Offset> _slideAnimation;
  late final Animation<double> _floatingAnimation;

  Timer? _navigationTimer;
  bool _isOpeningNextScreen = false;

  /// Persistent login: finds out (while the splash animation plays) whether
  /// a student / teacher is already signed in.
  late final Future<SessionDestination> _sessionFuture;

  /// Debug builds only: what the start-up login check decided.
  String? _debugReport;

  @override
  void initState() {
    super.initState();

    _sessionFuture = SessionService().restore();

    _enableFullScreen();

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );

    _floatingController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _entranceController,
      curve: Curves.easeOut,
    );

    _scaleAnimation = Tween<double>(
      begin: 0.78,
      end: 1,
    ).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: Curves.easeOutBack,
      ),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: Curves.easeOutCubic,
      ),
    );

    _floatingAnimation = Tween<double>(
      begin: -4,
      end: 4,
    ).animate(
      CurvedAnimation(
        parent: _floatingController,
        curve: Curves.easeInOut,
      ),
    );

    _entranceController.forward();

    _floatingController.repeat(
      reverse: true,
    );

    _navigationTimer = Timer(
      const Duration(milliseconds: 2800),
      _openNextScreen,
    );
  }

  Future<void> _enableFullScreen() async {
    await SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.immersiveSticky,
    );

    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarDividerColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
    );
  }

  Future<void> _restoreSystemUi() async {
    await SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.edgeToEdge,
    );

    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarDividerColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
    );
  }

  Future<void> _openNextScreen() async {
    if (!mounted || _isOpeningNextScreen) {
      return;
    }

    _isOpeningNextScreen = true;

    // Where to go: straight into the portal of the signed-in user, or the
    // role-selection screen when nobody is signed in.
    final destination = await _sessionFuture
        .timeout(
      const Duration(seconds: 8),
      onTimeout: () => SessionDestination.none,
    )
        .catchError((Object _) => SessionDestination.none);

    // Debug builds: when the app is NOT opening a portal, show why, on the
    // splash itself, for a few seconds.
    if (kDebugMode && destination == SessionDestination.none && mounted) {
      setState(() {
        _debugReport = 'Start-up login check\n'
            '${SessionService.history.map((l) => '• $l').join('\n')}\n'
            '→ opening: role selection';
      });

      await Future<void>.delayed(const Duration(seconds: 6));
    }

    await _restoreSystemUi();

    if (!mounted) {
      return;
    }

    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 420),
        pageBuilder: (
            context,
            animation,
            secondaryAnimation,
            ) {
          switch (destination) {
            case SessionDestination.student:
              return const StudentShell();
            case SessionDestination.teacher:
              return const TeacherShell();
            case SessionDestination.none:
              return const RoleSelectionScreen();
          }
        },
        transitionsBuilder: (
            context,
            animation,
            secondaryAnimation,
            child,
            ) {
          return FadeTransition(
            opacity: animation,
            child: child,
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    _navigationTimer?.cancel();
    _entranceController.dispose();
    _floatingController.dispose();

    if (!_isOpeningNextScreen) {
      _restoreSystemUi();
    }

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.sizeOf(context);

    final isSmallPhone = screenSize.height < 700;
    final logoSize = isSmallPhone ? 120.0 : 140.0;
    final titleSize = isSmallPhone ? 30.0 : 36.0;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarDividerColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: AppColors.primaryDark,
        extendBody: true,
        extendBodyBehindAppBar: true,
        body: SizedBox.expand(
          child: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: AppColors.brandGradient,
              ),
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                const _SplashBackground(),

                if (_debugReport != null)
                  Positioned(
                    left: 12,
                    right: 12,
                    bottom: 12,
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.72),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        _debugReport!,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ),

                Padding(
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.screenPadding,
                    isSmallPhone ? 34 : 44,
                    AppSpacing.screenPadding,
                    isSmallPhone ? 26 : 34,
                  ),
                  child: FadeTransition(
                    opacity: _fadeAnimation,
                    child: SlideTransition(
                      position: _slideAnimation,
                      child: Column(
                        children: [
                          const Spacer(
                            flex: 3,
                          ),

                          AnimatedBuilder(
                            animation: _floatingAnimation,
                            builder: (
                                context,
                                child,
                                ) {
                              return Transform.translate(
                                offset: Offset(
                                  0,
                                  _floatingAnimation.value,
                                ),
                                child: child,
                              );
                            },
                            child: ScaleTransition(
                              scale: _scaleAnimation,
                              child: SizedBox(
                                width: logoSize,
                                height: logoSize,
                                child: Image.asset(
                                  'assets/images/logo.png',
                                  fit: BoxFit.contain,
                                  filterQuality: FilterQuality.high,
                                  errorBuilder: (
                                      context,
                                      error,
                                      stackTrace,
                                      ) {
                                    return Icon(
                                      Icons.science_rounded,
                                      size: logoSize * 0.65,
                                      color: Colors.white,
                                    );
                                  },
                                ),
                              ),
                            ),
                          ),

                          SizedBox(
                            height: isSmallPhone ? 18 : 24,
                          ),

                          Text(
                            'VR LabeXplorer',
                            textAlign: TextAlign.center,
                            style: AppTextStyles.displayLarge.copyWith(
                              color: Colors.white,
                              fontSize: titleSize,
                              height: 1.12,
                              letterSpacing: -0.8,
                            ),
                          ),


                          const SizedBox(height: 18),

                          const _BrandBadge(),

                          const Spacer(
                            flex: 4,
                          ),

                          const _LoadingIndicator(),

                          const SizedBox(height: 14),

                          Text(
                            'Preparing your virtual laboratory',
                            textAlign: TextAlign.center,
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: Colors.white.withValues(
                                alpha: 0.78,
                              ),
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
        ),
      ),
    );
  }
}

class _BrandBadge extends StatelessWidget {
  const _BrandBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 9,
      ),
      decoration: BoxDecoration(
        color: Colors.white.withValues(
          alpha: 0.10,
        ),
        borderRadius: BorderRadius.circular(
          AppSpacing.radiusRound,
        ),
        border: Border.all(
          color: Colors.white.withValues(
            alpha: 0.25,
          ),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.auto_awesome_rounded,
            size: 16,
            color: Colors.white,
          ),
          const SizedBox(width: 8),
          Text(
            'IMMERSIVE LABS FOR REAL LEARNING',
            style: AppTextStyles.labelMedium.copyWith(
              color: Colors.white,
              letterSpacing: 0.55,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _LoadingIndicator extends StatelessWidget {
  const _LoadingIndicator();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 210,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(
          AppSpacing.radiusRound,
        ),
        child: const LinearProgressIndicator(
          minHeight: 6,
          backgroundColor: Color(0x38FFFFFF),
          valueColor: AlwaysStoppedAnimation<Color>(
            Colors.white,
          ),
        ),
      ),
    );
  }
}

class _SplashBackground extends StatelessWidget {
  const _SplashBackground();

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);

    return IgnorePointer(
      child: Stack(
        children: [
          Positioned(
            top: -size.width * 0.30,
            right: -size.width * 0.24,
            child: _GlowCircle(
              size: size.width * 0.74,
              color: AppColors.scienceCyan,
              opacity: 0.13,
            ),
          ),
          Positioned(
            top: size.height * 0.31,
            left: -size.width * 0.34,
            child: _GlowCircle(
              size: size.width * 0.70,
              color: AppColors.sciencePurple,
              opacity: 0.14,
            ),
          ),
          Positioned(
            bottom: -size.width * 0.26,
            right: -size.width * 0.20,
            child: _GlowCircle(
              size: size.width * 0.64,
              color: AppColors.scienceBlue,
              opacity: 0.12,
            ),
          ),
          Positioned(
            top: size.height * 0.11,
            left: 28,
            child: Transform.rotate(
              angle: -0.28,
              child: Icon(
                Icons.biotech_outlined,
                size: size.width * 0.16,
                color: Colors.white.withValues(
                  alpha: 0.06,
                ),
              ),
            ),
          ),
          Positioned(
            top: size.height * 0.24,
            right: 24,
            child: Transform.rotate(
              angle: 0.20,
              child: Icon(
                Icons.science_outlined,
                size: size.width * 0.20,
                color: Colors.white.withValues(
                  alpha: 0.06,
                ),
              ),
            ),
          ),
          Positioned(
            bottom: size.height * 0.12,
            left: 24,
            child: Icon(
              Icons.bubble_chart_rounded,
              size: size.width * 0.21,
              color: Colors.white.withValues(
                alpha: 0.05,
              ),
            ),
          ),
        ],
      ),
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
