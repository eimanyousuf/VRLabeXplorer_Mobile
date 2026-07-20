import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/theme/theme_controller.dart';

class StudentProfileScreen extends StatefulWidget {
  const StudentProfileScreen({super.key});

  @override
  State<StudentProfileScreen> createState() {
    return _StudentProfileScreenState();
  }
}

class _StudentProfileScreenState
    extends State<StudentProfileScreen> {
  static const String _practicalRemindersKey =
      'student_practical_reminders';

  static const String _marksUpdatesKey =
      'student_marks_updates';

  static const String _courseUpdatesKey =
      'student_course_updates';

  static const String _weeklyReportsKey =
      'student_weekly_reports';

  final FirebaseAuth _auth =
      FirebaseAuth.instance;

  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  final TextEditingController _nameController =
  TextEditingController();

  bool _isLoading = true;
  bool _isSaving = false;
  bool _isSendingPasswordReset = false;

  String _email = '';
  String _rollNumber = '';
  String _studentClass = '';
  String _board = '';
  String _organizationName = '';

  bool _practicalReminders = true;
  bool _marksUpdates = true;
  bool _courseUpdates = false;
  bool _weeklyReports = true;

  @override
  void initState() {
    super.initState();

    _loadProfile();
    _loadNotificationPreferences();
  }

  Future<void> _loadProfile() async {
    final user = _auth.currentUser;

    if (user == null) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }

      return;
    }

    try {
      final document = await _firestore
          .collection('users')
          .doc(user.uid)
          .get();

      final data = document.data() ?? {};

      _nameController.text =
      _readText(
        data,
        const ['name', 'fullName', 'displayName'],
      ).isNotEmpty
          ? _readText(
        data,
        const [
          'name',
          'fullName',
          'displayName',
        ],
      )
          : user.displayName ?? '';

      _email = _readText(
        data,
        const ['email'],
      );

      if (_email.isEmpty) {
        _email = user.email ?? '';
      }

      _rollNumber = _readText(
        data,
        const [
          'rollNumber',
          'rollNo',
          'studentId',
        ],
      );

      _studentClass = _readText(
        data,
        const [
          'class',
          'grade',
          'studentClass',
        ],
        fallback: 'Class 9',
      );

      _board = _readText(
        data,
        const ['board'],
        fallback: 'Karachi Sindh Board',
      );

      _organizationName = _readText(
        data,
        const [
          'organizationName',
          'schoolName',
          'organization',
        ],
      );
    } catch (error) {
      if (mounted) {
        _showMessage(
          'Unable to load your profile.\n$error',
          isError: true,
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void>
  _loadNotificationPreferences() async {
    final preferences =
    await SharedPreferences.getInstance();

    if (!mounted) {
      return;
    }

    setState(() {
      _practicalReminders =
          preferences.getBool(
            _practicalRemindersKey,
          ) ??
              true;

      _marksUpdates =
          preferences.getBool(
            _marksUpdatesKey,
          ) ??
              true;

      _courseUpdates =
          preferences.getBool(
            _courseUpdatesKey,
          ) ??
              false;

      _weeklyReports =
          preferences.getBool(
            _weeklyReportsKey,
          ) ??
              true;
    });
  }

  Future<void> _updateNotificationPreference({
    required String key,
    required bool value,
  }) async {
    final preferences =
    await SharedPreferences.getInstance();

    await preferences.setBool(key, value);
  }

  Future<void> _saveProfile() async {
    final user = _auth.currentUser;

    if (user == null || _isSaving) {
      return;
    }

    final name = _nameController.text.trim();

    if (name.isEmpty) {
      _showMessage(
        'Please enter your full name.',
        isError: true,
      );
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _isSaving = true;
    });

    try {
      await _firestore
          .collection('users')
          .doc(user.uid)
          .set(
        {
          'name': name,
          'updatedAt':
          FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      await user.updateDisplayName(name);

      if (!mounted) {
        return;
      }

      HapticFeedback.mediumImpact();

      _showMessage(
        'Profile updated successfully.',
      );
    } catch (error) {
      if (!mounted) {
        return;
      }

      _showMessage(
        'Unable to save your changes.\n$error',
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  Future<void> _sendPasswordReset() async {
    final email =
        _auth.currentUser?.email?.trim() ??
            _email.trim();

    if (email.isEmpty ||
        _isSendingPasswordReset) {
      _showMessage(
        'No email address is available for this account.',
        isError: true,
      );
      return;
    }

    final shouldSend = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          icon: const Icon(
            Icons.lock_reset_rounded,
            color: AppColors.primary,
            size: 34,
          ),
          title: const Text(
            'Reset password?',
          ),
          content: Text(
            'A secure password-reset link will be sent to:\n\n$email',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(false);
              },
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(true);
              },
              child: const Text('Send Link'),
            ),
          ],
        );
      },
    );

    if (shouldSend != true || !mounted) {
      return;
    }

    setState(() {
      _isSendingPasswordReset = true;
    });

    try {
      await _auth.sendPasswordResetEmail(
        email: email,
      );

      if (!mounted) {
        return;
      }

      _showMessage(
        'Password-reset email sent.',
      );
    } on FirebaseAuthException catch (error) {
      if (!mounted) {
        return;
      }

      _showMessage(
        error.message ??
            'Unable to send the reset email.',
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSendingPasswordReset = false;
        });
      }
    }
  }

  Future<void> _showThemeSelector() async {
    final selectedMode =
    await showModalBottomSheet<ThemeMode>(
      context: context,
      builder: (sheetContext) {
        final currentMode =
            ThemeController.themeMode.value;

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenPadding,
              4,
              AppSpacing.screenPadding,
              24,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment:
              CrossAxisAlignment.start,
              children: [
                const Text(
                  'Choose appearance',
                  style:
                  AppTextStyles.headingMedium,
                ),

                const SizedBox(height: 6),

                const Text(
                  'Select how LabeXplorer should look.',
                  style:
                  AppTextStyles.bodyMedium,
                ),

                const SizedBox(height: 18),

                _ThemeOption(
                  icon:
                  Icons.brightness_auto_rounded,
                  title: 'Use device setting',
                  subtitle:
                  'Follow your phone appearance',
                  isSelected:
                  currentMode == ThemeMode.system,
                  onTap: () {
                    Navigator.of(sheetContext).pop(
                      ThemeMode.system,
                    );
                  },
                ),

                _ThemeOption(
                  icon: Icons.light_mode_rounded,
                  title: 'Light mode',
                  subtitle:
                  'Bright and clean appearance',
                  isSelected:
                  currentMode == ThemeMode.light,
                  onTap: () {
                    Navigator.of(sheetContext).pop(
                      ThemeMode.light,
                    );
                  },
                ),

                _ThemeOption(
                  icon: Icons.dark_mode_rounded,
                  title: 'Dark mode',
                  subtitle:
                  'Comfortable in low light',
                  isSelected:
                  currentMode == ThemeMode.dark,
                  onTap: () {
                    Navigator.of(sheetContext).pop(
                      ThemeMode.dark,
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );

    if (selectedMode != null) {
      await ThemeController.setThemeMode(
        selectedMode,
      );
    }
  }

  Future<void> _confirmLogout() async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          icon: const Icon(
            Icons.logout_rounded,
            color: AppColors.error,
            size: 34,
          ),
          title: const Text(
            'Log out?',
          ),
          content: const Text(
            'Your current session will securely end. You will need to sign in again.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(false);
              },
              child: const Text('Cancel'),
            ),
            FilledButton.icon(
              onPressed: () {
                Navigator.of(dialogContext).pop(true);
              },
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.error,
              ),
              icon: const Icon(
                Icons.logout_rounded,
              ),
              label: const Text('Log Out'),
            ),
          ],
        );
      },
    );

    if (shouldLogout != true || !mounted) {
      return;
    }

    await _auth.signOut();

    if (!mounted) {
      return;
    }

    Navigator.of(context).popUntil(
          (route) => route.isFirst,
    );
  }

  void _showAboutApp() {
    showAboutDialog(
      context: context,
      applicationName: 'VR LabeXplorer',
      applicationVersion: '1.0.0',
      applicationIcon: Container(
        width: 54,
        height: 54,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: AppColors.studentGradient,
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Icon(
          Icons.science_rounded,
          color: Colors.white,
        ),
      ),
      applicationLegalese:
      'A virtual laboratory learning platform for students and teachers.',
      children: const [
        SizedBox(height: 14),
        Text(
          'LabeXplorer combines interactive science content, virtual experiments and AI-assisted learning in one platform.',
        ),
      ],
    );
  }

  void _showMessage(
      String message, {
        bool isError = false,
      }) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor:
        isError ? AppColors.error : null,
        content: Text(message),
      ),
    );
  }

  static String _readText(
      Map<String, dynamic> data,
      List<String> keys, {
        String fallback = '',
      }) {
    for (final key in keys) {
      final value =
          data[key]?.toString().trim() ?? '';

      if (value.isNotEmpty) {
        return value;
      }
    }

    return fallback;
  }

  String get _initials {
    final name = _nameController.text.trim();

    if (name.isEmpty) {
      return 'S';
    }

    final parts = name
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();

    if (parts.length == 1) {
      return parts.first[0].toUpperCase();
    }

    return '${parts.first[0]}${parts.last[0]}'
        .toUpperCase();
  }

  String get _themeDescription {
    switch (ThemeController.themeMode.value) {
      case ThemeMode.light:
        return 'Light mode';

      case ThemeMode.dark:
        return 'Dark mode';

      case ThemeMode.system:
        return 'Use device setting';
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const _ProfileLoadingView();
    }

    final theme = Theme.of(context);

    return SafeArea(
      bottom: false,
      child: Stack(
        children: [
          const Positioned.fill(
            child: _ProfileBackground(),
          ),

          CustomScrollView(
            physics:
            const BouncingScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screenPadding,
                  18,
                  AppSpacing.screenPadding,
                  126,
                ),
                sliver: SliverList.list(
                  children: [
                    _ProfileHeader(
                      initials: _initials,
                      name:
                      _nameController.text.trim(),
                      email: _email,
                    ),

                    const SizedBox(height: 24),

                    const _SectionTitle(
                      title: 'Personal information',
                      subtitle:
                      'Information linked to your student account',
                    ),

                    const SizedBox(height: 14),

                    _ProfileInformationCard(
                      nameController:
                      _nameController,
                      email: _email,
                      rollNumber:
                      _rollNumber.isEmpty
                          ? 'Not assigned'
                          : _rollNumber,
                      studentClass:
                      _studentClass.isEmpty
                          ? 'Not assigned'
                          : _studentClass,
                      board: _board.isEmpty
                          ? 'Not assigned'
                          : _board,
                      organizationName:
                      _organizationName.isEmpty
                          ? 'Not assigned'
                          : _organizationName,
                      isSaving: _isSaving,
                      onSave: _saveProfile,
                    ),

                    const SizedBox(height: 24),

                    const _SectionTitle(
                      title: 'Account & security',
                      subtitle:
                      'Manage access to your account',
                    ),

                    const SizedBox(height: 14),

                    _SettingsGroup(
                      children: [
                        _SettingsTile(
                          icon:
                          Icons.lock_reset_rounded,
                          iconColor:
                          AppColors.primary,
                          title: 'Change password',
                          subtitle:
                          'Receive a secure reset link',
                          trailing:
                          _isSendingPasswordReset
                              ? const SizedBox(
                            width: 20,
                            height: 20,
                            child:
                            CircularProgressIndicator(
                              strokeWidth:
                              2.2,
                            ),
                          )
                              : const Icon(
                            Icons
                                .chevron_right_rounded,
                          ),
                          onTap:
                          _sendPasswordReset,
                        ),

                        const _SettingsDivider(),

                        _SettingsTile(
                          icon: Icons
                              .verified_user_outlined,
                          iconColor:
                          AppColors.success,
                          title: 'Account status',
                          subtitle:
                          'Active student account',
                          trailing:
                          const _StatusPill(
                            label: 'Active',
                            color:
                            AppColors.success,
                          ),
                          onTap: () {},
                        ),
                      ],
                    ),

                    const SizedBox(height: 24),

                    const _SectionTitle(
                      title: 'Notifications',
                      subtitle:
                      'Choose the updates you want to receive',
                    ),

                    const SizedBox(height: 14),

                    _SettingsGroup(
                      children: [
                        _NotificationTile(
                          icon: Icons
                              .science_outlined,
                          color:
                          AppColors.chemistry,
                          title:
                          'Practical reminders',
                          subtitle:
                          'Reminders for assigned labs',
                          value:
                          _practicalReminders,
                          onChanged: (value) {
                            setState(() {
                              _practicalReminders =
                                  value;
                            });

                            _updateNotificationPreference(
                              key:
                              _practicalRemindersKey,
                              value: value,
                            );
                          },
                        ),

                        const _SettingsDivider(),

                        _NotificationTile(
                          icon: Icons
                              .workspace_premium_outlined,
                          color:
                          AppColors.success,
                          title: 'Marks updates',
                          subtitle:
                          'Get notified when marks are published',
                          value: _marksUpdates,
                          onChanged: (value) {
                            setState(() {
                              _marksUpdates = value;
                            });

                            _updateNotificationPreference(
                              key:
                              _marksUpdatesKey,
                              value: value,
                            );
                          },
                        ),

                        const _SettingsDivider(),

                        _NotificationTile(
                          icon: Icons
                              .campaign_outlined,
                          color: AppColors.info,
                          title: 'Course updates',
                          subtitle:
                          'Announcements and new content',
                          value:
                          _courseUpdates,
                          onChanged: (value) {
                            setState(() {
                              _courseUpdates = value;
                            });

                            _updateNotificationPreference(
                              key:
                              _courseUpdatesKey,
                              value: value,
                            );
                          },
                        ),

                        const _SettingsDivider(),

                        _NotificationTile(
                          icon: Icons
                              .assessment_outlined,
                          color:
                          AppColors.secondary,
                          title: 'Weekly reports',
                          subtitle:
                          'Weekly learning progress summary',
                          value:
                          _weeklyReports,
                          onChanged: (value) {
                            setState(() {
                              _weeklyReports = value;
                            });

                            _updateNotificationPreference(
                              key:
                              _weeklyReportsKey,
                              value: value,
                            );
                          },
                        ),
                      ],
                    ),

                    const SizedBox(height: 24),

                    const _SectionTitle(
                      title: 'Preferences',
                      subtitle:
                      'Personalize your app experience',
                    ),

                    const SizedBox(height: 14),

                    _SettingsGroup(
                      children: [
                        ValueListenableBuilder<
                            ThemeMode>(
                          valueListenable:
                          ThemeController.themeMode,
                          builder:
                              (context, mode, _) {
                            return _SettingsTile(
                              icon: mode ==
                                  ThemeMode.dark
                                  ? Icons
                                  .dark_mode_rounded
                                  : Icons
                                  .light_mode_rounded,
                              iconColor:
                              AppColors.secondary,
                              title: 'Appearance',
                              subtitle:
                              _themeDescription,
                              trailing: const Icon(
                                Icons
                                    .chevron_right_rounded,
                              ),
                              onTap:
                              _showThemeSelector,
                            );
                          },
                        ),

                        const _SettingsDivider(),

                        _SettingsTile(
                          icon:
                          Icons.language_rounded,
                          iconColor:
                          AppColors.info,
                          title: 'Language',
                          subtitle: 'English',
                          trailing: const Icon(
                            Icons
                                .chevron_right_rounded,
                          ),
                          onTap: () {
                            _showMessage(
                              'Additional languages will be available in a future update.',
                            );
                          },
                        ),
                      ],
                    ),

                    const SizedBox(height: 24),

                    const _SectionTitle(
                      title: 'About & support',
                      subtitle:
                      'App information and assistance',
                    ),

                    const SizedBox(height: 14),

                    _SettingsGroup(
                      children: [
                        _SettingsTile(
                          icon:
                          Icons.info_outline_rounded,
                          iconColor:
                          AppColors.primary,
                          title: 'About LabeXplorer',
                          subtitle: 'Version 1.0.0',
                          trailing: const Icon(
                            Icons
                                .chevron_right_rounded,
                          ),
                          onTap: _showAboutApp,
                        ),

                        const _SettingsDivider(),

                        _SettingsTile(
                          icon:
                          Icons.help_outline_rounded,
                          iconColor:
                          AppColors.warning,
                          title: 'Help & support',
                          subtitle:
                          'Get help using the application',
                          trailing: const Icon(
                            Icons
                                .chevron_right_rounded,
                          ),
                          onTap: () {
                            _showMessage(
                              'Support information will be added before release.',
                            );
                          },
                        ),
                      ],
                    ),

                    const SizedBox(height: 24),

                    _LogoutCard(
                      onLogout: _confirmLogout,
                    ),

                    const SizedBox(height: 18),

                    Center(
                      child: Text(
                        'VR LabeXplorer • Student Portal',
                        style:
                        AppTextStyles.caption.copyWith(
                          color: theme.colorScheme
                              .onSurfaceVariant,
                        ),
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

class _ProfileBackground extends StatelessWidget {
  const _ProfileBackground();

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
            right: -75,
            child: _GlowCircle(
              size: 215,
              color: AppColors.sciencePurple,
              opacity: isDark ? 0.14 : 0.07,
            ),
          ),
          Positioned(
            top: 370,
            left: -90,
            child: _GlowCircle(
              size: 195,
              color: AppColors.scienceCyan,
              opacity: isDark ? 0.10 : 0.05,
            ),
          ),
          Positioned(
            bottom: 80,
            right: -75,
            child: _GlowCircle(
              size: 175,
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
        color: color.withValues(
          alpha: opacity,
        ),
        shape: BoxShape.circle,
      ),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({
    required this.initials,
    required this.name,
    required this.email,
  });

  final String initials;
  final String name;
  final String email;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: AppColors.studentGradient,
        ),
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(
              alpha: 0.23,
            ),
            blurRadius: 28,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -25,
            bottom: -28,
            child: Icon(
              Icons.person_rounded,
              size: 150,
              color: Colors.white.withValues(
                alpha: 0.07,
              ),
            ),
          ),
          Row(
            children: [
              Container(
                width: 78,
                height: 78,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(
                    alpha: 0.18,
                  ),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(
                      alpha: 0.32,
                    ),
                    width: 2,
                  ),
                ),
                child: Text(
                  initials,
                  style:
                  AppTextStyles.headingLarge.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),

              const SizedBox(width: 16),

              Expanded(
                child: Column(
                  crossAxisAlignment:
                  CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding:
                      const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(
                          alpha: 0.14,
                        ),
                        borderRadius:
                        BorderRadius.circular(16),
                      ),
                      child: const Text(
                        'STUDENT ACCOUNT',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.7,
                        ),
                      ),
                    ),

                    const SizedBox(height: 10),

                    Text(
                      name.isEmpty ? 'Student' : name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style:
                      AppTextStyles.headingMedium
                          .copyWith(
                        color: Colors.white,
                      ),
                    ),

                    const SizedBox(height: 4),

                    Text(
                      email.isEmpty
                          ? 'No email available'
                          : email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style:
                      AppTextStyles.bodySmall.copyWith(
                        color: Colors.white.withValues(
                          alpha: 0.82,
                        ),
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

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({
    required this.title,
    required this.subtitle,
  });

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment:
      CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style:
          AppTextStyles.headingSmall.copyWith(
            color: theme.colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          subtitle,
          style: AppTextStyles.bodySmall.copyWith(
            color: theme
                .colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _ProfileInformationCard
    extends StatelessWidget {
  const _ProfileInformationCard({
    required this.nameController,
    required this.email,
    required this.rollNumber,
    required this.studentClass,
    required this.board,
    required this.organizationName,
    required this.isSaving,
    required this.onSave,
  });

  final TextEditingController nameController;
  final String email;
  final String rollNumber;
  final String studentClass;
  final String board;
  final String organizationName;
  final bool isSaving;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: theme.dividerColor,
        ),
      ),
      child: Column(
        children: [
          TextField(
            controller: nameController,
            textCapitalization:
            TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Full name',
              prefixIcon: Icon(
                Icons.person_outline_rounded,
              ),
            ),
          ),

          const SizedBox(height: 13),

          _ReadOnlyField(
            icon: Icons.email_outlined,
            label: 'Email',
            value: email,
          ),

          const SizedBox(height: 13),

          _ReadOnlyField(
            icon: Icons.badge_outlined,
            label: 'Roll number',
            value: rollNumber,
          ),

          const SizedBox(height: 13),

          _ReadOnlyField(
            icon: Icons.school_outlined,
            label: 'Class',
            value: studentClass,
          ),

          const SizedBox(height: 13),

          _ReadOnlyField(
            icon: Icons.menu_book_outlined,
            label: 'Board',
            value: board,
          ),

          const SizedBox(height: 13),

          _ReadOnlyField(
            icon: Icons.apartment_rounded,
            label: 'School / organization',
            value: organizationName,
          ),

          const SizedBox(height: 18),

          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: isSaving ? null : onSave,
              icon: isSaving
                  ? const SizedBox(
                width: 19,
                height: 19,
                child:
                CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2.2,
                ),
              )
                  : const Icon(
                Icons.save_outlined,
              ),
              label: Text(
                isSaving
                    ? 'Saving changes...'
                    : 'Save changes',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReadOnlyField extends StatelessWidget {
  const _ReadOnlyField({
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
        horizontal: 16,
        vertical: 14,
      ),
      decoration: BoxDecoration(
        color: theme.brightness == Brightness.dark
            ? AppColors.darkSurfaceSoft
            : AppColors.surfaceSoft,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: theme.dividerColor,
        ),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            size: 21,
            color:
            theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment:
              CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style:
                  AppTextStyles.labelSmall.copyWith(
                    color: theme.colorScheme
                        .onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value.isEmpty
                      ? 'Not available'
                      : value,
                  style:
                  AppTextStyles.bodyMedium.copyWith(
                    color:
                    theme.colorScheme.onSurface,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            Icons.lock_outline_rounded,
            size: 17,
            color:
            theme.colorScheme.onSurfaceVariant,
          ),
        ],
      ),
    );
  }
}

class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup({
    required this.children,
  });

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: theme.dividerColor,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Column(
          children: children,
        ),
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.trailing,
    required this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final Widget trailing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: iconColor.withValues(
                    alpha: 0.11,
                  ),
                  borderRadius:
                  BorderRadius.circular(14),
                ),
                child: Icon(
                  icon,
                  color: iconColor,
                  size: 23,
                ),
              ),

              const SizedBox(width: 13),

              Expanded(
                child: Column(
                  crossAxisAlignment:
                  CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style:
                      AppTextStyles.bodyLarge
                          .copyWith(
                        color:
                        theme.colorScheme.onSurface,
                        fontWeight:
                        FontWeight.w600,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style:
                      AppTextStyles.bodySmall
                          .copyWith(
                        color: theme.colorScheme
                            .onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 10),

              trailing,
            ],
          ),
        ),
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return _SettingsTile(
      icon: icon,
      iconColor: color,
      title: title,
      subtitle: subtitle,
      trailing: Switch(
        value: value,
        onChanged: onChanged,
      ),
      onTap: () {
        onChanged(!value);
      },
    );
  }
}

class _SettingsDivider extends StatelessWidget {
  const _SettingsDivider();

  @override
  Widget build(BuildContext context) {
    return Divider(
      height: 1,
      indent: 72,
      color: Theme.of(context).dividerColor,
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.label,
    required this.color,
  });

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.11),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        label,
        style:
        AppTextStyles.labelSmall.copyWith(
          color: color,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _ThemeOption extends StatelessWidget {
  const _ThemeOption({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.isSelected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: isSelected
            ? AppColors.primary.withValues(
          alpha: 0.10,
        )
            : Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              borderRadius:
              BorderRadius.circular(18),
              border: Border.all(
                color: isSelected
                    ? AppColors.primary
                    : theme.dividerColor,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  icon,
                  color: isSelected
                      ? AppColors.primary
                      : theme.colorScheme
                      .onSurfaceVariant,
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style:
                        AppTextStyles.bodyLarge
                            .copyWith(
                          color: theme
                              .colorScheme.onSurface,
                          fontWeight:
                          FontWeight.w600,
                        ),
                      ),
                      Text(
                        subtitle,
                        style:
                        AppTextStyles.bodySmall
                            .copyWith(
                          color: theme.colorScheme
                              .onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  isSelected
                      ? Icons
                      .radio_button_checked_rounded
                      : Icons
                      .radio_button_off_rounded,
                  color: isSelected
                      ? AppColors.primary
                      : theme.colorScheme
                      .onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LogoutCard extends StatelessWidget {
  const _LogoutCard({
    required this.onLogout,
  });

  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(
          alpha: 0.07,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: AppColors.error.withValues(
            alpha: 0.22,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment:
        CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 45,
                height: 45,
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(
                    alpha: 0.12,
                  ),
                  borderRadius:
                  BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.security_rounded,
                  color: AppColors.error,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Session security',
                  style:
                  AppTextStyles.headingSmall
                      .copyWith(
                    color:
                    theme.colorScheme.onSurface,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          Text(
            'Logging out will securely end your current session on this device.',
            style:
            AppTextStyles.bodySmall.copyWith(
              color:
              theme.colorScheme.onSurfaceVariant,
            ),
          ),

          const SizedBox(height: 16),

          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: onLogout,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.error,
                side: BorderSide(
                  color: AppColors.error.withValues(
                    alpha: 0.45,
                  ),
                ),
              ),
              icon: const Icon(
                Icons.logout_rounded,
              ),
              label: const Text(
                'Log out from account',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileLoadingView extends StatelessWidget {
  const _ProfileLoadingView();

  @override
  Widget build(BuildContext context) {
    return const SafeArea(
      child: Center(
        child: CircularProgressIndicator(),
      ),
    );
  }
}