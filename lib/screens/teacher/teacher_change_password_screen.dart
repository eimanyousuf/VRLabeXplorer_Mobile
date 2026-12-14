import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../student/student_change_password_screen.dart'
    show PasswordActionResult;

// Same result type the Student Portal uses.
export '../student/student_change_password_screen.dart'
    show PasswordActionResult;

/// Teacher Portal version of the Student Portal's Change Password screen
/// (same layout and behavior, teacher accent colors).
///
/// Dedicated Change Password screen, opened from a settings tile
/// instead of being expanded inline on the profile page. Owns its own
/// form state (controllers, obscure toggles, loading, message) so it
/// updates correctly regardless of what triggered it.
class TeacherChangePasswordScreen extends StatefulWidget {
  const TeacherChangePasswordScreen({
    super.key,
    required this.hasPassword,
    required this.onChangePassword,
    required this.onSendResetLink,
  });

  final bool hasPassword;
  final Future<PasswordActionResult> Function(
      String currentPassword,
      String newPassword,
      ) onChangePassword;
  final Future<PasswordActionResult> Function() onSendResetLink;

  @override
  State<TeacherChangePasswordScreen> createState() =>
      _TeacherChangePasswordScreenState();
}

class _TeacherChangePasswordScreenState
    extends State<TeacherChangePasswordScreen> {
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _obscureCurrent = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;

  bool _isChanging = false;
  bool _isSendingResetLink = false;

  String? _message;
  bool _messageIsError = false;

  @override
  void dispose() {
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isChanging) {
      return;
    }

    if (_newPasswordController.text !=
        _confirmPasswordController.text) {
      setState(() {
        _message =
        'New password and confirmation do not match.';
        _messageIsError = true;
      });
      return;
    }

    setState(() {
      _isChanging = true;
      _message = null;
    });

    final result = await widget.onChangePassword(
      _currentPasswordController.text,
      _newPasswordController.text,
    );

    if (!mounted) {
      return;
    }

    if (result.success) {
      _currentPasswordController.clear();
      _newPasswordController.clear();
      _confirmPasswordController.clear();
    }

    setState(() {
      _isChanging = false;
      _message = result.message;
      _messageIsError = !result.success;
    });
  }

  Future<void> _sendResetLink() async {
    if (_isSendingResetLink) {
      return;
    }

    setState(() {
      _isSendingResetLink = true;
    });

    final result = await widget.onSendResetLink();

    if (!mounted) {
      return;
    }

    setState(() {
      _isSendingResetLink = false;
      _message = result.message;
      _messageIsError = !result.success;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final fillColor = isDark
        ? Colors.white.withValues(alpha: 0.06)
        : const Color(0xFFF2F3F7);

    return Theme(
      data: theme.copyWith(
        colorScheme: theme.colorScheme.copyWith(primary: AppColors.teacher),
      ),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Change Password'),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _PasswordField(
                  label: 'Current Password',
                  hint: 'Enter current password',
                  controller: _currentPasswordController,
                  obscure: _obscureCurrent,
                  onToggleObscure: () =>
                      setState(() => _obscureCurrent = !_obscureCurrent),
                  fillColor: fillColor,
                ),

                if (!widget.hasPassword) ...[
                  const SizedBox(height: 6),
                  Padding(
                    padding: const EdgeInsets.only(left: 2),
                    child: Text(
                      'You don\'t have a password yet — leave this blank.',
                      style: AppTextStyles.caption.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: 16),

                _PasswordField(
                  label: 'New Password',
                  hint: 'Enter new password',
                  controller: _newPasswordController,
                  obscure: _obscureNew,
                  onToggleObscure: () =>
                      setState(() => _obscureNew = !_obscureNew),
                  fillColor: fillColor,
                ),

                const SizedBox(height: 16),

                _PasswordField(
                  label: 'Confirm New Password',
                  hint: 'Confirm new password',
                  controller: _confirmPasswordController,
                  obscure: _obscureConfirm,
                  onToggleObscure: () =>
                      setState(() => _obscureConfirm = !_obscureConfirm),
                  fillColor: fillColor,
                  onSubmitted: _submit,
                ),

                if (_message != null) ...[
                  const SizedBox(height: 14),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        _messageIsError
                            ? Icons.error_outline_rounded
                            : Icons.check_circle_outline_rounded,
                        size: 17,
                        color: _messageIsError
                            ? AppColors.error
                            : AppColors.success,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _message!,
                          style: AppTextStyles.bodySmall.copyWith(
                            fontSize: 12.5,
                            color: _messageIsError
                                ? AppColors.error
                                : AppColors.success,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],

                const SizedBox(height: 22),

                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      gradient: const LinearGradient(
                        colors: _kTeacherGradient,
                      ),
                    ),
                    child: ElevatedButton(
                      onPressed: _isChanging ? null : _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        disabledBackgroundColor: Colors.transparent,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: _isChanging
                          ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2.1,
                        ),
                      )
                          : const Text(
                        'Change Password',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14.5,
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 8),

                SizedBox(
                  width: double.infinity,
                  child: TextButton.icon(
                    onPressed:
                    _isSendingResetLink ? null : _sendResetLink,
                    icon: _isSendingResetLink
                        ? const SizedBox(
                      width: 14,
                      height: 14,
                      child:
                      CircularProgressIndicator(strokeWidth: 2),
                    )
                        : const Icon(
                      Icons.mail_outline_rounded,
                      size: 17,
                    ),
                    label: Text(
                      _isSendingResetLink
                          ? 'Sending link...'
                          : 'Forgot your current password? Send a reset link instead',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.bodySmall.copyWith(
                        fontSize: 12.5,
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

const List<Color> _kTeacherGradient = [
  Color(0xFF16A34A),
  Color(0xFF059669),
  Color(0xFF0D9488),
];

class _PasswordField extends StatelessWidget {
  const _PasswordField({
    required this.label,
    required this.hint,
    required this.controller,
    required this.obscure,
    required this.onToggleObscure,
    required this.fillColor,
    this.onSubmitted,
  });

  final String label;
  final String hint;
  final TextEditingController controller;
  final bool obscure;
  final VoidCallback onToggleObscure;
  final Color fillColor;
  final VoidCallback? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTextStyles.bodySmall.copyWith(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: theme.colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          obscureText: obscure,
          style: const TextStyle(fontSize: 14),
          textInputAction: onSubmitted == null
              ? TextInputAction.next
              : TextInputAction.done,
          onSubmitted:
          onSubmitted == null ? null : (_) => onSubmitted!(),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(fontSize: 13.5),
            filled: true,
            fillColor: fillColor,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 13,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: AppColors.teacher.withValues(alpha: 0.5),
                width: 1.4,
              ),
            ),
            suffixIcon: IconButton(
              icon: Icon(
                obscure
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                size: 19,
              ),
              onPressed: onToggleObscure,
            ),
          ),
        ),
      ],
    );
  }
}
