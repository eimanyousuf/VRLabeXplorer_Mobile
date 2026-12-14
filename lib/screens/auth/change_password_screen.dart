import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/navigation/app_page_route.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/app_logo.dart';
import '../../core/widgets/responsive_content.dart';
import '../../services/auth_service.dart';
import '../student/student_shell.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({
    super.key,
    required this.authService,
  });

  final AuthService authService;

  @override
  State<ChangePasswordScreen> createState() {
    return _ChangePasswordScreenState();
  }
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen>
    with SingleTickerProviderStateMixin {
  final GlobalKey<FormState> _formKey =
  GlobalKey<FormState>();

  final TextEditingController _newPasswordController =
  TextEditingController();

  final TextEditingController _confirmPasswordController =
  TextEditingController();

  final FocusNode _newPasswordFocusNode = FocusNode();
  final FocusNode _confirmPasswordFocusNode = FocusNode();

  late final AnimationController _animationController;
  late final Animation<double> _fadeAnimation;
  late final Animation<Offset> _slideAnimation;

  bool _isLoading = false;
  bool _obscureNewPassword = true;
  bool _obscureConfirmPassword = true;

  String? _errorMessage;

  @override
  void initState() {
    super.initState();

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 750),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOut,
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.06),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeOutCubic,
      ),
    );

    _animationController.forward();
  }

  Future<void> _changePassword() async {
    FocusScope.of(context).unfocus();

    if (_isLoading) {
      return;
    }

    if (!_formKey.currentState!.validate()) {
      return;
    }

    HapticFeedback.lightImpact();

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      await widget.authService.updatePassword(
        newPassword:
        _newPasswordController.text.trim(),
      );

      if (!mounted) {
        return;
      }

      HapticFeedback.mediumImpact();

      Navigator.of(context).pushAndRemoveUntil(
        AppFadeRoute<void>(
          builder: (_) => const StudentShell(),
        ),
            (route) => false,
      );
    } on FirebaseAuthException catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        _errorMessage =
            _firebaseErrorMessage(error.code);
      });
    } on AuthServiceException catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        _errorMessage = error.message;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }

      setState(() {
        _errorMessage =
        'Unable to update your password. Please try again.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  String _firebaseErrorMessage(String code) {
    switch (code) {
      case 'weak-password':
        return 'Please choose a stronger password.';

      case 'requires-recent-login':
        return 'Please sign in again before changing your password.';

      case 'network-request-failed':
        return 'Please check your internet connection.';

      default:
        return 'Unable to update your password.';
    }
  }

  String? _validateNewPassword(String? value) {
    final password = value ?? '';

    if (password.isEmpty) {
      return 'Please enter a new password.';
    }

    if (password.length < 8) {
      return 'Password must be at least 8 characters.';
    }

    if (!RegExp(r'[A-Z]').hasMatch(password)) {
      return 'Add at least one uppercase letter.';
    }

    if (!RegExp(r'[a-z]').hasMatch(password)) {
      return 'Add at least one lowercase letter.';
    }

    if (!RegExp(r'[0-9]').hasMatch(password)) {
      return 'Add at least one number.';
    }

    return null;
  }

  String? _validateConfirmedPassword(
      String? value,
      ) {
    if (value == null || value.isEmpty) {
      return 'Please confirm your password.';
    }

    if (value != _newPasswordController.text) {
      return 'Passwords do not match.';
    }

    return null;
  }

  @override
  void dispose() {
    _animationController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    _newPasswordFocusNode.dispose();
    _confirmPasswordFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return PopScope(
      canPop: false,
      child: Scaffold(
        body: Stack(
          children: [
            const Positioned.fill(
              child: _PasswordBackground(),
            ),
            SafeArea(
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: SlideTransition(
                  position: _slideAnimation,
                  child: CustomScrollView(
                    keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior
                        .onDrag,
                    physics:
                    const BouncingScrollPhysics(),
                    slivers: [
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: ResponsiveContent(
                          maxWidth: 620,
                          padding:
                          const EdgeInsets.fromLTRB(
                            AppSpacing.screenPadding,
                            AppSpacing.large,
                            AppSpacing.screenPadding,
                            AppSpacing.sectionLarge,
                          ),
                          child: Form(
                            key: _formKey,
                            child: Column(
                              children: [
                                const Spacer(),

                                const AppLogo(
                                  size: 82,
                                ),

                                const SizedBox(
                                  height:
                                  AppSpacing.xLarge,
                                ),

                                Text(
                                  'Secure Your Account',
                                  textAlign:
                                  TextAlign.center,
                                  style: AppTextStyles
                                      .headingLarge
                                      .copyWith(
                                    color: theme
                                        .colorScheme
                                        .onSurface,
                                  ),
                                ),

                                const SizedBox(
                                  height:
                                  AppSpacing.small,
                                ),

                                Text(
                                  'Your temporary password must be replaced before you can continue to the student portal.',
                                  textAlign:
                                  TextAlign.center,
                                  style: AppTextStyles
                                      .bodyMedium
                                      .copyWith(
                                    color: theme
                                        .colorScheme
                                        .onSurfaceVariant,
                                  ),
                                ),

                                const SizedBox(
                                  height:
                                  AppSpacing.section,
                                ),

                                _PasswordFormCard(
                                  newPasswordController:
                                  _newPasswordController,
                                  confirmPasswordController:
                                  _confirmPasswordController,
                                  newPasswordFocusNode:
                                  _newPasswordFocusNode,
                                  confirmPasswordFocusNode:
                                  _confirmPasswordFocusNode,
                                  obscureNewPassword:
                                  _obscureNewPassword,
                                  obscureConfirmPassword:
                                  _obscureConfirmPassword,
                                  errorMessage:
                                  _errorMessage,
                                  isLoading: _isLoading,
                                  onToggleNewPassword: () {
                                    setState(() {
                                      _obscureNewPassword =
                                      !_obscureNewPassword;
                                    });
                                  },
                                  onToggleConfirmPassword:
                                      () {
                                    setState(() {
                                      _obscureConfirmPassword =
                                      !_obscureConfirmPassword;
                                    });
                                  },
                                  validateNewPassword:
                                  _validateNewPassword,
                                  validateConfirmedPassword:
                                  _validateConfirmedPassword,
                                  onSubmit:
                                  _changePassword,
                                ),

                                const SizedBox(
                                  height:
                                  AppSpacing.large,
                                ),

                                const _SecurityNotice(),

                                const Spacer(),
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
          ],
        ),
      ),
    );
  }
}

class _PasswordFormCard extends StatelessWidget {
  const _PasswordFormCard({
    required this.newPasswordController,
    required this.confirmPasswordController,
    required this.newPasswordFocusNode,
    required this.confirmPasswordFocusNode,
    required this.obscureNewPassword,
    required this.obscureConfirmPassword,
    required this.errorMessage,
    required this.isLoading,
    required this.onToggleNewPassword,
    required this.onToggleConfirmPassword,
    required this.validateNewPassword,
    required this.validateConfirmedPassword,
    required this.onSubmit,
  });

  final TextEditingController newPasswordController;
  final TextEditingController
  confirmPasswordController;

  final FocusNode newPasswordFocusNode;
  final FocusNode confirmPasswordFocusNode;

  final bool obscureNewPassword;
  final bool obscureConfirmPassword;
  final bool isLoading;

  final String? errorMessage;

  final VoidCallback onToggleNewPassword;
  final VoidCallback onToggleConfirmPassword;
  final FormFieldValidator<String>
  validateNewPassword;
  final FormFieldValidator<String>
  validateConfirmedPassword;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(
        AppSpacing.xLarge,
      ),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(
          AppSpacing.radiusXLarge,
        ),
        border: Border.all(
          color: theme.dividerColor,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(
              alpha:
              theme.brightness == Brightness.dark
                  ? 0.18
                  : 0.05,
            ),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment:
        CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.primary
                      .withValues(alpha: 0.11),
                  borderRadius:
                  BorderRadius.circular(
                    AppSpacing.radiusMedium,
                  ),
                ),
                child: const Icon(
                  Icons.lock_reset_rounded,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(
                width: AppSpacing.medium,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment:
                  CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Create a new password',
                      style: AppTextStyles
                          .headingSmall
                          .copyWith(
                        color:
                        theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Use a password you have not used before.',
                      style: AppTextStyles.bodySmall
                          .copyWith(
                        color: theme.colorScheme
                            .onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(
            height: AppSpacing.xLarge,
          ),

          TextFormField(
            controller: newPasswordController,
            focusNode: newPasswordFocusNode,
            obscureText: obscureNewPassword,
            autofillHints: const [
              AutofillHints.newPassword,
            ],
            textInputAction:
            TextInputAction.next,
            onFieldSubmitted: (_) {
              confirmPasswordFocusNode
                  .requestFocus();
            },
            decoration: InputDecoration(
              labelText: 'New password',
              hintText: 'At least 8 characters',
              prefixIcon: const Icon(
                Icons.lock_outline_rounded,
              ),
              suffixIcon: IconButton(
                tooltip: obscureNewPassword
                    ? 'Show password'
                    : 'Hide password',
                onPressed:
                onToggleNewPassword,
                icon: Icon(
                  obscureNewPassword
                      ? Icons.visibility_outlined
                      : Icons
                      .visibility_off_outlined,
                ),
              ),
            ),
            validator: validateNewPassword,
          ),

          const SizedBox(
            height: AppSpacing.large,
          ),

          TextFormField(
            controller:
            confirmPasswordController,
            focusNode: confirmPasswordFocusNode,
            obscureText:
            obscureConfirmPassword,
            autofillHints: const [
              AutofillHints.newPassword,
            ],
            textInputAction:
            TextInputAction.done,
            onFieldSubmitted: (_) {
              onSubmit();
            },
            decoration: InputDecoration(
              labelText: 'Confirm password',
              hintText:
              'Enter the same password again',
              prefixIcon: const Icon(
                Icons.verified_user_outlined,
              ),
              suffixIcon: IconButton(
                tooltip: obscureConfirmPassword
                    ? 'Show password'
                    : 'Hide password',
                onPressed:
                onToggleConfirmPassword,
                icon: Icon(
                  obscureConfirmPassword
                      ? Icons.visibility_outlined
                      : Icons
                      .visibility_off_outlined,
                ),
              ),
            ),
            validator:
            validateConfirmedPassword,
          ),

          const SizedBox(
            height: AppSpacing.large,
          ),

          const _PasswordRules(),

          if (errorMessage != null) ...[
            const SizedBox(
              height: AppSpacing.large,
            ),
            _PasswordErrorCard(
              message: errorMessage!,
            ),
          ],

          const SizedBox(
            height: AppSpacing.xLarge,
          ),

          SizedBox(
            width: double.infinity,
            height: AppSpacing.buttonHeight,
            child: FilledButton.icon(
              onPressed:
              isLoading ? null : onSubmit,
              icon: isLoading
                  ? const SizedBox(
                width: 20,
                height: 20,
                child:
                CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2.2,
                ),
              )
                  : const Icon(
                Icons.security_rounded,
              ),
              label: Text(
                isLoading
                    ? 'Updating password...'
                    : 'Update Password',
                style: AppTextStyles.button,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PasswordRules extends StatelessWidget {
  const _PasswordRules();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    const rules = [
      'At least 8 characters',
      'One uppercase and lowercase letter',
      'At least one number',
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(
        AppSpacing.large,
      ),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(
          alpha: 0.06,
        ),
        borderRadius: BorderRadius.circular(
          AppSpacing.radiusMedium,
        ),
      ),
      child: Column(
        crossAxisAlignment:
        CrossAxisAlignment.start,
        children: [
          Text(
            'Password requirements',
            style:
            AppTextStyles.labelLarge.copyWith(
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(
            height: AppSpacing.small,
          ),
          ...rules.map(
                (rule) => Padding(
              padding: const EdgeInsets.only(
                bottom: AppSpacing.xSmall,
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.check_circle_outline,
                    size: 18,
                    color: AppColors.primary,
                  ),
                  const SizedBox(
                    width: AppSpacing.small,
                  ),
                  Expanded(
                    child: Text(
                      rule,
                      style: AppTextStyles.bodySmall
                          .copyWith(
                        color: theme.colorScheme
                            .onSurfaceVariant,
                      ),
                    ),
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

class _PasswordErrorCard extends StatelessWidget {
  const _PasswordErrorCard({
    required this.message,
  });

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(
        AppSpacing.medium,
      ),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(
          alpha: 0.08,
        ),
        borderRadius: BorderRadius.circular(
          AppSpacing.radiusMedium,
        ),
        border: Border.all(
          color: AppColors.error.withValues(
            alpha: 0.24,
          ),
        ),
      ),
      child: Row(
        crossAxisAlignment:
        CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: AppColors.error,
            size: 20,
          ),
          const SizedBox(
            width: AppSpacing.small,
          ),
          Expanded(
            child: Text(
              message,
              style: AppTextStyles.bodySmall
                  .copyWith(
                color: AppColors.error,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SecurityNotice extends StatelessWidget {
  const _SecurityNotice();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      mainAxisAlignment:
      MainAxisAlignment.center,
      children: [
        Icon(
          Icons.shield_outlined,
          size: 17,
          color:
          theme.colorScheme.onSurfaceVariant,
        ),
        const SizedBox(
          width: AppSpacing.small,
        ),
        Flexible(
          child: Text(
            'Your password is securely managed by Firebase Authentication.',
            textAlign: TextAlign.center,
            style: AppTextStyles.caption.copyWith(
              color: theme
                  .colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}

class _PasswordBackground extends StatelessWidget {
  const _PasswordBackground();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark =
        theme.brightness == Brightness.dark;

    return ColoredBox(
      color: theme.scaffoldBackgroundColor,
      child: Stack(
        children: [
          Positioned(
            top: -90,
            right: -80,
            child: _GlowCircle(
              size: 220,
              color: AppColors.sciencePurple,
              opacity: isDark ? 0.14 : 0.07,
            ),
          ),
          Positioned(
            top: 360,
            left: -90,
            child: _GlowCircle(
              size: 200,
              color: AppColors.scienceCyan,
              opacity: isDark ? 0.11 : 0.05,
            ),
          ),
          Positioned(
            bottom: -70,
            right: -60,
            child: _GlowCircle(
              size: 180,
              color: AppColors.scienceBlue,
              opacity: isDark ? 0.10 : 0.05,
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
        shape: BoxShape.circle,
        color: color.withValues(
          alpha: opacity,
        ),
      ),
    );
  }
}