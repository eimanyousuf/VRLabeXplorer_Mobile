import 'dart:math' as math;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/navigation/app_page_route.dart';
import '../../core/widgets/website_floating_doodles.dart';
import '../../services/auth_service.dart';
import '../teacher/teacher_shell.dart';

/// Teacher sign in screen.
///
/// Native mobile version of the website's `TeacherSignIn` page — emerald
/// theme, no top nav bar, no sign-up flow (teacher accounts are created by
/// the organization's admin). Google sign-in is offered as an extra on
/// mobile, the same way it is on the Student Sign-In screen.
class TeacherSignInScreen extends StatefulWidget {
  const TeacherSignInScreen({super.key});

  static const String role = 'teacher';

  @override
  State<TeacherSignInScreen> createState() => _TeacherSignInScreenState();
}

enum _SignInStatus {
  idle,
  loading,
  fetchingData,
  success,
  error,
}

enum _SignInErrorType {
  emailNotFound,
  wrongPassword,
  invalidInput,
}

//==============================================================
// TEACHER (EMERALD) PALETTE — Tailwind emerald scale, as used by
// the website's teacher pages.
//==============================================================

class _TeacherColors {
  _TeacherColors._();

  static const Color emerald50 = Color(0xFFECFDF5);
  static const Color emerald100 = Color(0xFFD1FAE5);
  static const Color emerald200 = Color(0xFFA7F3D0);
  static const Color emerald400 = Color(0xFF34D399);
  static const Color emerald500 = Color(0xFF10B981);
  static const Color emerald600 = Color(0xFF059669);
  static const Color emerald700 = Color(0xFF047857);
  static const Color emerald900 = Color(0xFF064E3B);

  static const Color green50 = Color(0xFFF0FDF4);
}

class _TeacherSignInScreenState extends State<TeacherSignInScreen>
    with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();

  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();

  final _authService = AuthService();

  _SignInStatus _status = _SignInStatus.idle;
  _SignInErrorType? _errorType;
  String _errorMessage = '';

  bool _obscurePassword = true;
  bool _isGoogleLoading = false;

  late final AnimationController _celebrateController;

  @override
  void initState() {
    super.initState();

    _celebrateController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    _celebrateController.dispose();
    super.dispose();
  }

  //==========================================================
  // SIGN IN
  //==========================================================

  Future<void> _handleSignIn() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _status = _SignInStatus.loading;
      _errorType = null;
      _errorMessage = '';
    });

    try {
      await _authService.signIn(
        email: _emailController.text.trim(),
        password: _passwordController.text,
        selectedRole: TeacherSignInScreen.role,
      );

      if (!mounted) return;

      setState(() => _status = _SignInStatus.fetchingData);

      await Future<void>.delayed(
        const Duration(milliseconds: 500),
      );
      if (!mounted) return;

      setState(() => _status = _SignInStatus.success);
      _celebrateController.forward(from: 0);

      await Future<void>.delayed(
        const Duration(milliseconds: 700),
      );
      if (!mounted) return;

      Navigator.of(context).pushAndRemoveUntil(
        AppPageRoute<void>(
          builder: (_) => const TeacherShell(),
        ),
            (route) => false,
      );
    } on FirebaseAuthException catch (error) {
      if (!mounted) return;
      _applyFirebaseError(error);
    } on AuthServiceException catch (error) {
      if (!mounted) return;
      setState(() {
        _status = _SignInStatus.error;
        _errorType = _SignInErrorType.invalidInput;
        _errorMessage = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _status = _SignInStatus.error;
        _errorType = _SignInErrorType.invalidInput;
        _errorMessage = 'Sign in failed. Please try again.';
      });
    }
  }

  void _applyFirebaseError(FirebaseAuthException error) {
    switch (error.code) {
      case 'user-not-found':
        setState(() {
          _status = _SignInStatus.error;
          _errorType = _SignInErrorType.emailNotFound;
          _errorMessage =
          "We couldn't find a teacher account with this email.";
        });
        break;
      case 'wrong-password':
      case 'invalid-credential':
        setState(() {
          _status = _SignInStatus.error;
          _errorType = _SignInErrorType.wrongPassword;
          _errorMessage = 'The password you entered is incorrect.';
        });
        break;
      case 'invalid-email':
        setState(() {
          _status = _SignInStatus.error;
          _errorType = _SignInErrorType.invalidInput;
          _errorMessage = 'Please enter a valid email address.';
        });
        break;
      case 'too-many-requests':
        setState(() {
          _status = _SignInStatus.error;
          _errorType = _SignInErrorType.invalidInput;
          _errorMessage =
          'Too many attempts. Please wait a moment and try again.';
        });
        break;
      default:
        setState(() {
          _status = _SignInStatus.error;
          _errorType = _SignInErrorType.invalidInput;
          _errorMessage =
              error.message ?? 'Sign in failed. Please try again.';
        });
    }
  }

  //==========================================================
  // GOOGLE SIGN IN
  //==========================================================

  Future<void> _handleGoogleSignIn() async {
    FocusScope.of(context).unfocus();

    setState(() {
      _isGoogleLoading = true;
      _status = _SignInStatus.idle;
      _errorType = null;
      _errorMessage = '';
    });

    try {
      await _authService.signInWithGoogle(
        selectedRole: TeacherSignInScreen.role,
      );

      if (!mounted) return;

      setState(() => _status = _SignInStatus.success);
      _celebrateController.forward(from: 0);

      await Future<void>.delayed(
        const Duration(milliseconds: 700),
      );
      if (!mounted) return;

      Navigator.of(context).pushAndRemoveUntil(
        AppPageRoute<void>(
          builder: (_) => const TeacherShell(),
        ),
            (route) => false,
      );
    } on FirebaseAuthException catch (error) {
      if (!mounted) return;
      _applyFirebaseError(error);
    } on AuthServiceException catch (error) {
      if (!mounted) return;
      setState(() {
        _status = _SignInStatus.error;
        _errorType = _SignInErrorType.invalidInput;
        _errorMessage = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _status = _SignInStatus.error;
        _errorType = _SignInErrorType.invalidInput;
        _errorMessage = 'Google sign in failed. Please try again.';
      });
    } finally {
      if (mounted) {
        setState(() => _isGoogleLoading = false);
      }
    }
  }

  //==========================================================
  // HELPERS
  //==========================================================

  void _handleInputChanged() {
    if (_status == _SignInStatus.error) {
      setState(() {
        _status = _SignInStatus.idle;
        _errorType = null;
        _errorMessage = '';
      });
    }
  }

  //==========================================================
  // BUILD
  //==========================================================

  @override
  Widget build(BuildContext context) {
    final isBusy = _status == _SignInStatus.loading ||
        _status == _SignInStatus.fetchingData;

    return Scaffold(
      resizeToAvoidBottomInset: true,
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          Positioned.fill(
            child: WebsiteFloatingDoodles(
              layout: _kSignInDoodleLayout,
              mascotColor: kMascotColorEmerald,
              lightGradientColors: const [
                _TeacherColors.emerald50,
                _TeacherColors.green50,
                _TeacherColors.emerald100,
              ],
            ),
          ),
          if (_status == _SignInStatus.success)
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: _celebrateController,
                  builder: (context, _) {
                    return CustomPaint(
                      painter: _ConfettiPainter(
                        progress: _celebrateController.value,
                      ),
                    );
                  },
                ),
              ),
            ),
          SafeArea(
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: () => FocusScope.of(context).unfocus(),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 56, 20, 28),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight - 84,
                      ),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            maxWidth: 380,
                          ),
                          child: _SignInCard(
                            formKey: _formKey,
                            emailController: _emailController,
                            passwordController: _passwordController,
                            emailFocus: _emailFocus,
                            passwordFocus: _passwordFocus,
                            status: _status,
                            errorType: _errorType,
                            errorMessage: _errorMessage,
                            obscurePassword: _obscurePassword,
                            isGoogleLoading: _isGoogleLoading,
                            isBusy: isBusy,
                            onTogglePassword: () {
                              setState(() {
                                _obscurePassword = !_obscurePassword;
                              });
                            },
                            onInputChanged: _handleInputChanged,
                            onSubmit: _handleSignIn,
                            onGoogleSignIn:
                            isBusy || _isGoogleLoading
                                ? null
                                : _handleGoogleSignIn,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          SafeArea(
            child: Align(
              alignment: Alignment.topLeft,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: _BackButton(
                  onTap: () => Navigator.of(context).pop(),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

//==============================================================
// SIGN IN CARD
//==============================================================

class _SignInCard extends StatelessWidget {
  const _SignInCard({
    required this.formKey,
    required this.emailController,
    required this.passwordController,
    required this.emailFocus,
    required this.passwordFocus,
    required this.status,
    required this.errorType,
    required this.errorMessage,
    required this.obscurePassword,
    required this.isGoogleLoading,
    required this.isBusy,
    required this.onTogglePassword,
    required this.onInputChanged,
    required this.onSubmit,
    required this.onGoogleSignIn,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController emailController;
  final TextEditingController passwordController;
  final FocusNode emailFocus;
  final FocusNode passwordFocus;

  final _SignInStatus status;
  final _SignInErrorType? errorType;
  final String errorMessage;

  final bool obscurePassword;
  final bool isGoogleLoading;
  final bool isBusy;

  final VoidCallback onTogglePassword;
  final VoidCallback onInputChanged;
  final VoidCallback onSubmit;
  final VoidCallback? onGoogleSignIn;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(28),
        // Website: border-2 border-emerald-200
        border: Border.all(color: _TeacherColors.emerald200, width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.14),
            blurRadius: 36,
            offset: const Offset(0, 18),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header ------------------------------------------------
          Center(
            child: Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    _TeacherColors.emerald500,
                    _TeacherColors.emerald600,
                  ],
                ),
                boxShadow: [
                  BoxShadow(
                    color: _TeacherColors.emerald600.withValues(alpha: 0.35),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: const Icon(
                Icons.login_rounded,
                color: Colors.white,
                size: 24,
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Teacher Sign In',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: _TeacherColors.emerald900,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Welcome back to VR LabeXplorer',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.5,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 18),

          // Status alerts ------------------------------------------
          _StatusAlert(
            status: status,
            errorType: errorType,
            errorMessage: errorMessage,
          ),

          // Google sign in ------------------------------------------
          SizedBox(
            width: double.infinity,
            height: 42,
            child: OutlinedButton(
              onPressed: onGoogleSignIn,
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: Colors.grey.shade300, width: 1.4),
                backgroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              child: isGoogleLoading
                  ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: _TeacherColors.emerald600,
                ),
              )
                  : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const _GoogleLogo(size: 18),
                  const SizedBox(width: 10),
                  Text(
                    'Sign in with Google',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: Colors.grey.shade800,
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: Divider(color: Colors.grey.shade300)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  'or sign in with email',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade500,
                  ),
                ),
              ),
              Expanded(child: Divider(color: Colors.grey.shade300)),
            ],
          ),
          const SizedBox(height: 14),

          // Form -------------------------------------------------
          Form(
            key: formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const _FieldLabel(
                  icon: Icons.mail_outline_rounded,
                  text: 'Email',
                ),
                const SizedBox(height: 6),
                TextFormField(
                  controller: emailController,
                  focusNode: emailFocus,
                  enabled: !isBusy && !isGoogleLoading,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  onChanged: (_) => onInputChanged(),
                  onFieldSubmitted: (_) {
                    FocusScope.of(context).requestFocus(passwordFocus);
                  },
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter your email.';
                    }
                    if (!value.contains('@')) {
                      return 'Please enter a valid email.';
                    }
                    return null;
                  },
                  decoration: _fieldDecoration(
                    hint: 'teacher@example.com',
                    isErrored: errorType == _SignInErrorType.emailNotFound,
                  ),
                ),
                if (errorType == _SignInErrorType.emailNotFound)
                  const _HelperText(
                    icon: Icons.error_outline_rounded,
                    text: 'This email is not registered',
                    color: Color(0xFFB91C1C),
                  ),
                if (errorType == _SignInErrorType.wrongPassword)
                  const _HelperText(
                    icon: Icons.check_circle_rounded,
                    text: 'Email is correct - account exists',
                    color: Color(0xFF16A34A),
                  ),

                const SizedBox(height: 16),

                const _FieldLabel(
                  icon: Icons.lock_outline_rounded,
                  text: 'Password',
                ),
                const SizedBox(height: 6),
                TextFormField(
                  controller: passwordController,
                  focusNode: passwordFocus,
                  enabled: !isBusy && !isGoogleLoading,
                  obscureText: obscurePassword,
                  textInputAction: TextInputAction.done,
                  onChanged: (_) => onInputChanged(),
                  onFieldSubmitted: (_) => onSubmit(),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter your password.';
                    }
                    return null;
                  },
                  decoration: _fieldDecoration(
                    hint: 'Enter your password',
                    isErrored: errorType == _SignInErrorType.wrongPassword,
                    suffixIcon: IconButton(
                      splashRadius: 20,
                      onPressed: onTogglePassword,
                      icon: Icon(
                        obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        color: Colors.grey.shade500,
                        size: 20,
                      ),
                    ),
                  ),
                ),
                if (errorType == _SignInErrorType.wrongPassword)
                  const _HelperText(
                    icon: Icons.error_outline_rounded,
                    text: 'Incorrect password - please try again',
                    color: Color(0xFFB91C1C),
                  ),

                const SizedBox(height: 22),

                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      gradient: const LinearGradient(
                        colors: [
                          _TeacherColors.emerald600,
                          _TeacherColors.emerald700,
                        ],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color:
                          _TeacherColors.emerald600.withValues(alpha: 0.3),
                          blurRadius: 14,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: ElevatedButton(
                      onPressed: (isBusy || isGoogleLoading) ? null : onSubmit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        disabledBackgroundColor: Colors.transparent,
                        foregroundColor: Colors.white,
                        disabledForegroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                      child: isBusy
                          ? const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: Colors.white,
                            ),
                          ),
                          SizedBox(width: 10),
                          Text(
                            'Signing In...',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      )
                          : const Text(
                        'Sign In',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Footer -------------------------------------------------
          const SizedBox(height: 20),
          Text(
            "Don't have an account? Contact your organization's admin "
                'to get one created.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5,
              height: 1.4,
              color: Colors.grey.shade600,
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _fieldDecoration({
    required String hint,
    required bool isErrored,
    Widget? suffixIcon,
  }) {
    final borderColor =
    isErrored ? const Color(0xFFFCA5A5) : _TeacherColors.emerald200;

    OutlineInputBorder border(Color color, {double width = 1.4}) {
      return OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: color, width: width),
      );
    }

    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14.5),
      filled: true,
      fillColor: isErrored ? const Color(0xFFFEF2F2) : Colors.white,
      contentPadding:
      const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      suffixIcon: suffixIcon,
      border: border(borderColor),
      enabledBorder: border(borderColor),
      disabledBorder: border(borderColor),
      focusedBorder: border(
        isErrored ? const Color(0xFFEF4444) : _TeacherColors.emerald400,
        width: 1.8,
      ),
      errorBorder: border(const Color(0xFFEF4444)),
      focusedErrorBorder: border(const Color(0xFFEF4444), width: 1.8),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: Colors.grey.shade600),
        const SizedBox(width: 6),
        Text(
          text,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: Colors.grey.shade800,
          ),
        ),
      ],
    );
  }
}

class _HelperText extends StatelessWidget {
  const _HelperText({
    required this.icon,
    required this.text,
    required this.color,
  });

  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6, left: 2),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 5),
          Text(
            text,
            style: TextStyle(fontSize: 12, color: color),
          ),
        ],
      ),
    );
  }
}

//==============================================================
// STATUS ALERT
//==============================================================

class _StatusAlert extends StatelessWidget {
  const _StatusAlert({
    required this.status,
    required this.errorType,
    required this.errorMessage,
  });

  final _SignInStatus status;
  final _SignInErrorType? errorType;
  final String errorMessage;

  @override
  Widget build(BuildContext context) {
    Widget? alert;

    if (status == _SignInStatus.error &&
        errorType == _SignInErrorType.emailNotFound) {
      alert = _AlertBox(
        color: const Color(0xFFFEF2F2),
        borderColor: const Color(0xFFFCA5A5),
        icon: Icons.error_outline_rounded,
        iconColor: const Color(0xFFDC2626),
        title: 'Account Not Found',
        titleColor: const Color(0xFF7F1D1D),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              errorMessage,
              style: const TextStyle(
                color: Color(0xFF991B1B),
                fontSize: 13.5,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              "Teacher accounts are created by your organization's "
                  'admin. Please contact your organization to get access.',
              style: TextStyle(color: Color(0xFF991B1B), fontSize: 12.5),
            ),
          ],
        ),
      );
    } else if (status == _SignInStatus.error &&
        errorType == _SignInErrorType.wrongPassword) {
      alert = _AlertBox(
        color: const Color(0xFFFEF2F2),
        borderColor: const Color(0xFFFCA5A5),
        icon: Icons.vpn_key_rounded,
        iconColor: const Color(0xFFDC2626),
        title: 'Incorrect Password',
        titleColor: const Color(0xFF7F1D1D),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              errorMessage,
              style: const TextStyle(
                color: Color(0xFF991B1B),
                fontSize: 13.5,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              '💡 Hint: Make sure Caps Lock is off and try again.',
              style: TextStyle(color: Color(0xFF991B1B), fontSize: 12.5),
            ),
          ],
        ),
      );
    } else if (status == _SignInStatus.error) {
      alert = _AlertBox(
        color: const Color(0xFFFEF2F2),
        borderColor: const Color(0xFFFCA5A5),
        icon: Icons.error_outline_rounded,
        iconColor: const Color(0xFFDC2626),
        title: 'Error',
        titleColor: const Color(0xFF7F1D1D),
        child: Text(
          errorMessage,
          style: const TextStyle(color: Color(0xFF991B1B), fontSize: 13.5),
        ),
      );
    } else if (status == _SignInStatus.loading ||
        status == _SignInStatus.fetchingData) {
      alert = const _AlertBox(
        color: _TeacherColors.emerald50,
        borderColor: Color(0xFF6EE7B7),
        icon: Icons.hourglass_top_rounded,
        iconColor: _TeacherColors.emerald600,
        child: Text(
          'Signing you in, please wait...',
          style: TextStyle(color: _TeacherColors.emerald700, fontSize: 13.5),
        ),
      );
    } else if (status == _SignInStatus.success) {
      alert = const _AlertBox(
        color: _TeacherColors.green50,
        borderColor: Color(0xFF86EFAC),
        icon: Icons.check_circle_rounded,
        iconColor: Color(0xFF16A34A),
        title: 'Welcome back! 🎉',
        titleColor: Color(0xFF14532D),
        child: Text(
          'Taking you to your dashboard...',
          style: TextStyle(color: Color(0xFF166534), fontSize: 13.5),
        ),
      );
    } else {
      // Idle — no alert box, keeps the screen focused on signing in.
      alert = null;
    }

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      child: alert == null
          ? const SizedBox(key: ValueKey('idle-empty'))
          : Padding(
        key: ValueKey('${status.name}-${errorType?.name}'),
        padding: const EdgeInsets.only(bottom: 18),
        child: alert,
      ),
    );
  }
}

class _AlertBox extends StatelessWidget {
  const _AlertBox({
    required this.color,
    required this.borderColor,
    required this.icon,
    required this.iconColor,
    required this.child,
    this.title,
    this.titleColor,
  });

  final Color color;
  final Color borderColor;
  final IconData icon;
  final Color iconColor;
  final Widget child;
  final String? title;
  final Color? titleColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor, width: 1.4),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: iconColor, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title != null) ...[
                  Text(
                    title!,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: titleColor,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 4),
                ],
                child,
              ],
            ),
          ),
        ],
      ),
    );
  }
}

//==============================================================
// GOOGLE LOGO (drawn — no network/asset dependency)
//==============================================================

class _GoogleLogo extends StatelessWidget {
  const _GoogleLogo({this.size = 18});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _GoogleLogoPainter()),
    );
  }
}

class _GoogleLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width / 2;
    final center = Offset(r, r);
    final rect = Rect.fromCircle(center: center, radius: r);
    const strokeWidth = 3.2;

    Paint arcPaint(Color color) {
      return Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.butt;
    }

    canvas.drawArc(rect, -0.35, 1.7, false, arcPaint(const Color(0xFF4285F4)));
    canvas.drawArc(rect, 1.35, 1.55, false, arcPaint(const Color(0xFF34A853)));
    canvas.drawArc(rect, 2.9, 1.1, false, arcPaint(const Color(0xFFFBBC05)));
    canvas.drawArc(rect, 4.0, 1.5, false, arcPaint(const Color(0xFFEA4335)));

    final barPaint = Paint()..color = const Color(0xFF4285F4);
    canvas.drawRect(
      Rect.fromLTWH(r - 0.5, r - 0.5, r + 1, strokeWidth),
      barPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

//==============================================================
// BACK BUTTON
//==============================================================

class _BackButton extends StatelessWidget {
  const _BackButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.85),
      shape: const CircleBorder(),
      elevation: 1,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: const Padding(
          padding: EdgeInsets.all(10),
          child: Icon(
            Icons.arrow_back_rounded,
            color: _TeacherColors.emerald700,
            size: 22,
          ),
        ),
      ),
    );
  }
}

//==============================================================
// SIGN-IN SCREEN DOODLE LAYOUT
//==============================================================
//
// Same phone-tuned layout as the Student Sign-In screen (pulled in
// closer to the card and clear of the back button). The emerald
// colour scheme comes from the gradient + mascot colour passed to
// WebsiteFloatingDoodles above.
const List<WebsiteDoodleSpec> _kSignInDoodleLayout = [
  WebsiteDoodleSpec(top: 0.05, left: 0.30, size: 32, rotationDeg: -12, delaySeconds: 0.0, speedSeconds: 7.0),
  WebsiteDoodleSpec(top: 0.06, left: 0.72, size: 24, rotationDeg: 18, delaySeconds: 0.6, speedSeconds: 8.5),
  WebsiteDoodleSpec(top: 0.03, left: 0.50, size: 18, rotationDeg: 6, delaySeconds: 1.1, speedSeconds: 6.2),
  WebsiteDoodleSpec(top: 0.88, left: 0.78, size: 28, rotationDeg: -20, delaySeconds: 0.3, speedSeconds: 9.0),
  WebsiteDoodleSpec(top: 0.90, left: 0.18, size: 22, rotationDeg: 10, delaySeconds: 1.6, speedSeconds: 7.4),
  WebsiteDoodleSpec(top: 0.42, left: 0.09, size: 20, rotationDeg: -8, delaySeconds: 0.9, speedSeconds: 8.0),
  WebsiteDoodleSpec(top: 0.48, left: 0.86, size: 24, rotationDeg: 22, delaySeconds: 0.2, speedSeconds: 6.8),
  WebsiteDoodleSpec(top: 0.93, left: 0.44, size: 18, rotationDeg: -16, delaySeconds: 1.3, speedSeconds: 7.9),
  WebsiteDoodleSpec(top: 0.22, left: 0.08, size: 20, rotationDeg: 14, delaySeconds: 0.7, speedSeconds: 8.7),
  WebsiteDoodleSpec(top: 0.65, left: 0.87, size: 18, rotationDeg: -6, delaySeconds: 1.8, speedSeconds: 6.5),
  WebsiteDoodleSpec(top: 0.10, left: 0.66, size: 20, rotationDeg: 8, delaySeconds: 1.0, speedSeconds: 7.6),
];

//==============================================================
// CONFETTI (lightweight, dependency-free)
//==============================================================

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter({required this.progress});

  final double progress;

  static const _colors = [
    Color(0xFF059669),
    Color(0xFF34D399),
    Color(0xFFF59E0B),
    Color(0xFF2563EB),
    Color(0xFFEC4899),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;

    final random = math.Random(3);

    for (var i = 0; i < 46; i++) {
      final startX = random.nextDouble() * size.width;
      final fallDistance = size.height * (0.25 + random.nextDouble() * 0.6);
      final delay = random.nextDouble() * 0.3;
      final localProgress =
      ((progress - delay) / (1 - delay)).clamp(0.0, 1.0);

      if (localProgress <= 0) continue;

      final y = fallDistance * Curves.easeIn.transform(localProgress);
      final x = startX + math.sin(localProgress * 6 + i) * 14;
      final opacity = (1 - localProgress).clamp(0.0, 1.0);

      final paint = Paint()
        ..color = _colors[i % _colors.length].withValues(alpha: opacity);

      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(localProgress * 6 + i);
      canvas.drawRect(
        const Rect.fromLTWH(-3, -5, 6, 10),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
