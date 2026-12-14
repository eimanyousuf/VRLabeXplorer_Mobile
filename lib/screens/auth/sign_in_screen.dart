import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/widgets/app_buttons.dart';
import '../../core/widgets/app_snackbar.dart';
import '../../core/widgets/floating_background.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/modern_text_field.dart';
import '../../core/widgets/sign_in_header.dart';

import '../../services/auth_service.dart';

import '../student/student_shell.dart';
import '../teacher/teacher_dashboard_screen.dart';
import 'change_password_screen.dart';

/// Generic email/password + Google sign-in screen, used for any role
/// other than student (e.g. teacher). For the student flow, use
/// [StudentSignInScreen] instead, which matches the web app's design.
class SignInScreen extends StatefulWidget {
  const SignInScreen({
    super.key,
    required this.selectedRole,
  });

  final String selectedRole;

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _formKey = GlobalKey<FormState>();

  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  final AuthService _authService = AuthService();

  final FocusNode _emailFocus = FocusNode();
  final FocusNode _passwordFocus = FocusNode();

  bool _obscurePassword = true;

  bool _loading = false;
  bool _googleLoading = false;

  String get _roleLabel {
    if (widget.selectedRole.isEmpty) {
      return 'Account';
    }

    return widget.selectedRole[0].toUpperCase() +
        widget.selectedRole.substring(1);
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();

    _emailFocus.dispose();
    _passwordFocus.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isBusy = _loading || _googleLoading;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: FloatingBackground(
          child: GestureDetector(
            onTap: () {
              FocusScope.of(context).unfocus();
            },
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 20,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 430),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(height: 12),
                      SignInHeader(roleName: _roleLabel),
                      const SizedBox(height: 26),
                      GlassCard(
                        padding: const EdgeInsets.all(24),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              ModernTextField(
                                controller: _emailController,
                                focusNode: _emailFocus,
                                keyboardType: TextInputType.emailAddress,
                                textInputAction: TextInputAction.next,
                                hint: 'name@example.com',
                                label: 'Email address',
                                icon: Icons.mail_outline_rounded,
                                enabled: !isBusy,
                                onFieldSubmitted: (_) {
                                  FocusScope.of(context)
                                      .requestFocus(_passwordFocus);
                                },
                                validator: (value) {
                                  if (value == null ||
                                      value.trim().isEmpty) {
                                    return 'Please enter your email.';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 18),
                              ModernTextField(
                                controller: _passwordController,
                                focusNode: _passwordFocus,
                                obscureText: _obscurePassword,
                                textInputAction: TextInputAction.done,
                                hint: 'Enter your password',
                                label: 'Password',
                                icon: Icons.lock_outline_rounded,
                                enabled: !isBusy,
                                suffixIcon: IconButton(
                                  splashRadius: 20,
                                  icon: Icon(
                                    _obscurePassword
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                  ),
                                  onPressed: () {
                                    setState(() {
                                      _obscurePassword = !_obscurePassword;
                                    });
                                  },
                                ),
                                onFieldSubmitted: (_) => _signIn(),
                                validator: (value) {
                                  if (value == null || value.isEmpty) {
                                    return 'Please enter your password.';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 10),
                              Align(
                                alignment: Alignment.centerRight,
                                child: TextButton(
                                  onPressed: isBusy ? null : _forgotPassword,
                                  child: const Text('Forgot password?'),
                                ),
                              ),
                              const SizedBox(height: 8),
                              AppPrimaryButton(
                                label: 'Sign In',
                                icon: Icons.login_rounded,
                                isLoading: _loading,
                                onPressed: isBusy ? null : _signIn,
                              ),
                              const SizedBox(height: 26),
                              Row(
                                children: const [
                                  Expanded(child: Divider()),
                                  Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 14,
                                    ),
                                    child: Text('or'),
                                  ),
                                  Expanded(child: Divider()),
                                ],
                              ),
                              const SizedBox(height: 24),
                              SizedBox(
                                width: double.infinity,
                                height: 56,
                                child: OutlinedButton.icon(
                                  onPressed: isBusy ? null : _googleSignIn,
                                  icon: _googleLoading
                                      ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                      : Image.network(
                                    'https://developers.google.com/identity/images/g-logo.png',
                                    width: 22,
                                    errorBuilder: (
                                        context,
                                        error,
                                        stackTrace,
                                        ) {
                                      return const Icon(
                                        Icons.g_mobiledata_rounded,
                                        size: 26,
                                      );
                                    },
                                  ),
                                  label: Text(
                                    _googleLoading
                                        ? 'Signing in...'
                                        : 'Continue with Google',
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  //==========================================================
  // SIGN IN
  //==========================================================

  Future<void> _signIn() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _loading = true;
    });

    try {
      final user = await _authService.signIn(
        email: _emailController.text.trim(),
        password: _passwordController.text,
        selectedRole: widget.selectedRole,
      );

      if (!mounted) return;

      if (!user.passwordChanged) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => ChangePasswordScreen(
              authService: _authService,
            ),
          ),
        );

        return;
      }

      _goToDestination();
    } on FirebaseAuthException catch (e) {
      AppSnackbar.showError(
        context,
        e.message ?? 'Unable to sign in.',
      );
    } on AuthServiceException catch (e) {
      AppSnackbar.showError(context, e.message);
    } catch (_) {
      AppSnackbar.showError(
        context,
        'Something went wrong. Please try again.',
      );
    }

    if (mounted) {
      setState(() {
        _loading = false;
      });
    }
  }

  //==========================================================
  // FORGOT PASSWORD
  //==========================================================

  Future<void> _forgotPassword() async {
    if (_emailController.text.trim().isEmpty) {
      AppSnackbar.showInfo(
        context,
        'Enter your email address first.',
      );
      return;
    }

    try {
      await _authService.sendPasswordResetEmail(
        email: _emailController.text.trim(),
      );

      if (!mounted) return;

      AppSnackbar.showSuccess(
        context,
        'Password reset email has been sent.',
      );
    } catch (e) {
      if (!mounted) return;

      AppSnackbar.showError(context, e.toString());
    }
  }

  //==========================================================
  // GOOGLE SIGN IN
  //==========================================================

  Future<void> _googleSignIn() async {
    setState(() {
      _googleLoading = true;
    });

    try {
      final user = await _authService.signInWithGoogle(
        selectedRole: widget.selectedRole,
      );

      if (!mounted) return;

      if (!user.passwordChanged) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => ChangePasswordScreen(
              authService: _authService,
            ),
          ),
        );

        return;
      }

      _goToDestination();
    } on FirebaseAuthException catch (e) {
      AppSnackbar.showError(
        context,
        e.message ?? 'Google sign-in failed.',
      );
    } on AuthServiceException catch (e) {
      AppSnackbar.showError(context, e.message);
    } catch (_) {
      AppSnackbar.showError(
        context,
        'Google sign-in failed. Please try again.',
      );
    }

    if (mounted) {
      setState(() {
        _googleLoading = false;
      });
    }
  }

  //==========================================================
  // NAVIGATION
  //==========================================================

  void _goToDestination() {
    final destination = widget.selectedRole.toLowerCase() == 'student'
        ? const StudentShell()
        : const TeacherDashboardScreen();

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => destination),
          (_) => false,
    );
  }
}
