import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';

/// Dedicated "Personal information" screen, opened from a settings
/// tile instead of being shown inline on the profile page. Mirrors
/// [TeacherChangePasswordScreen]'s pattern: it owns its own local form
/// state and delegates the actual save back to the profile screen via
/// a callback, so it works correctly no matter what pushed it.
///
/// Teacher Portal version of the Student Portal's Personal information
/// screen. Full name stays editable (auto-saves); the rest are the
/// teacher fields from the website's teacher profile — email, employee
/// ID, department, organization and subject specialization — and are
/// read-only, exactly as on the website.
class TeacherPersonalInfoScreen extends StatefulWidget {
  const TeacherPersonalInfoScreen({
    super.key,
    required this.initialName,
    required this.email,
    required this.employeeId,
    required this.department,
    required this.organizationName,
    required this.subject,
    required this.onSaveName,
  });

  final String initialName;
  final String email;
  final String employeeId;
  final String department;
  final String organizationName;
  final String subject;

  /// Persists the new name. Returns `null` on success, or an error
  /// message to surface if the save failed.
  final Future<String?> Function(String newName) onSaveName;

  @override
  State<TeacherPersonalInfoScreen> createState() =>
      _TeacherPersonalInfoScreenState();
}

class _TeacherPersonalInfoScreenState
    extends State<TeacherPersonalInfoScreen> {
  late final TextEditingController _nameController;
  final FocusNode _nameFocusNode = FocusNode();

  late String _lastSavedName;
  bool _isSaving = false;

  bool get _hasUnsavedChanges =>
      _nameController.text.trim() != _lastSavedName;

  @override
  void initState() {
    super.initState();
    _lastSavedName = widget.initialName.trim();
    _nameController = TextEditingController(text: widget.initialName);
    _nameFocusNode.addListener(_handleFocusChanged);
  }

  @override
  void dispose() {
    _nameFocusNode.removeListener(_handleFocusChanged);
    _nameFocusNode.dispose();
    _nameController.dispose();
    super.dispose();
  }

  void _handleFocusChanged() {
    if (!_nameFocusNode.hasFocus && _hasUnsavedChanges) {
      _save();
    }
  }

  Future<void> _save() async {
    if (_isSaving) {
      return;
    }

    final name = _nameController.text.trim();

    if (name.isEmpty) {
      _showMessage('Please enter your full name.', isError: true);
      return;
    }

    if (name == _lastSavedName) {
      return;
    }

    setState(() {
      _isSaving = true;
    });

    final error = await widget.onSaveName(name);

    if (!mounted) {
      return;
    }

    setState(() {
      _isSaving = false;
    });

    if (error == null) {
      _lastSavedName = name;
      HapticFeedback.mediumImpact();
      _showMessage('Profile updated successfully.');
    } else {
      _showMessage(error, isError: true);
    }
  }

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: isError ? AppColors.error : null,
        content: Text(message),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Theme(
      data: theme.copyWith(
        colorScheme: theme.colorScheme.copyWith(primary: AppColors.teacher),
      ),
      child: PopScope(
        canPop: !_hasUnsavedChanges,
        onPopInvokedWithResult: (didPop, result) async {
          if (didPop) {
            return;
          }
          FocusScope.of(context).unfocus();
          await _save();
          if (context.mounted) {
            Navigator.of(context).pop();
          }
        },
        child: Scaffold(
          appBar: AppBar(
            title: const Text('Personal information'),
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.screenPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Information linked to your teacher account',
                    style: AppTextStyles.bodySmall.copyWith(
                      fontSize: 12,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: theme.dividerColor),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(
                            alpha:
                            theme.brightness == Brightness.dark
                                ? 0.22
                                : 0.05,
                          ),
                          blurRadius: 22,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        TextField(
                          controller: _nameController,
                          focusNode: _nameFocusNode,
                          textCapitalization: TextCapitalization.words,
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) => _save(),
                          style: const TextStyle(fontSize: 14.5),
                          decoration: InputDecoration(
                            labelText: 'Full name',
                            labelStyle: const TextStyle(fontSize: 13.5),
                            prefixIcon: const Icon(
                              Icons.person_outline_rounded,
                              size: 20,
                            ),
                            suffixIcon: _isSaving
                                ? const Padding(
                              padding: EdgeInsets.all(14),
                              child: SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                            )
                                : null,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Padding(
                            padding: const EdgeInsets.only(left: 4),
                            child: Text(
                              _isSaving
                                  ? 'Saving...'
                                  : 'Changes save automatically',
                              style: AppTextStyles.caption.copyWith(
                                fontSize: 10.5,
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 13),
                        _InfoField(
                          icon: Icons.email_outlined,
                          label: 'Email',
                          value: widget.email,
                        ),
                        const SizedBox(height: 13),
                        _InfoField(
                          icon: Icons.badge_outlined,
                          label: 'Employee ID',
                          value: widget.employeeId,
                        ),
                        const SizedBox(height: 13),
                        _InfoField(
                          icon: Icons.account_balance_outlined,
                          label: 'Department',
                          value: widget.department,
                        ),
                        const SizedBox(height: 13),
                        _InfoField(
                          icon: Icons.apartment_rounded,
                          label: 'Organization',
                          value: widget.organizationName,
                        ),
                        const SizedBox(height: 13),
                        _InfoField(
                          icon: Icons.science_outlined,
                          label: 'Subject specialization',
                          value: widget.subject,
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

/// Same look as the read-only rows the profile page used to show
/// inline — a locked field with an icon, label, and value.
class _InfoField extends StatelessWidget {
  const _InfoField({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 12,
      ),
      decoration: BoxDecoration(
        color: theme.brightness == Brightness.dark
            ? AppColors.darkSurfaceSoft
            : AppColors.surfaceSoft,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            size: 18,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: AppTextStyles.labelSmall.copyWith(
                    fontSize: 10.5,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value.isEmpty ? 'Not available' : value,
                  style: AppTextStyles.bodyMedium.copyWith(
                    fontSize: 13.5,
                    color: theme.colorScheme.onSurface,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            Icons.lock_outline_rounded,
            size: 15,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ],
      ),
    );
  }
}
