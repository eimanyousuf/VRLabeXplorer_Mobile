import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/navigation/app_page_route.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/theme/theme_controller.dart';
import '../../core/widgets/avatar_builder.dart';
import '../auth/role_selection_screen.dart';
import 'avatar_picker_sheet.dart';
import 'student_change_password_screen.dart';
import 'student_personal_info_screen.dart';

/// Simple preset avatar options — a quicker alternative to the full
/// custom builder below for students who just want something fast.
/// Stored as `preset:<id>`,
/// matching the website's own `preset:` prefix convention for telling
/// a saved preset apart from a real image URL.
class _AvatarPreset {
  const _AvatarPreset(this.id, this.icon, this.colors);

  final String id;
  final IconData icon;
  final List<Color> colors;
}

const List<_AvatarPreset> _kAvatarPresets = [
  _AvatarPreset(
    'blue',
    Icons.face_rounded,
    [Color(0xFF4D96FF), Color(0xFF2563EB)],
  ),
  _AvatarPreset(
    'emerald',
    Icons.eco_rounded,
    [Color(0xFF34D399), Color(0xFF059669)],
  ),
  _AvatarPreset(
    'purple',
    Icons.auto_awesome_rounded,
    [Color(0xFFA66DD4), Color(0xFF7C3AED)],
  ),
  _AvatarPreset(
    'rose',
    Icons.favorite_rounded,
    [Color(0xFFFF8FB1), Color(0xFFE11D48)],
  ),
  _AvatarPreset(
    'amber',
    Icons.wb_sunny_rounded,
    [Color(0xFFFFD93D), Color(0xFFF59E0B)],
  ),
  _AvatarPreset(
    'teal',
    Icons.water_drop_rounded,
    [Color(0xFF2DD4BF), Color(0xFF0D9488)],
  ),
  _AvatarPreset(
    'indigo',
    Icons.rocket_launch_rounded,
    [Color(0xFF818CF8), Color(0xFF4338CA)],
  ),
  _AvatarPreset(
    'coral',
    Icons.local_fire_department_rounded,
    [Color(0xFFFF6B6B), Color(0xFFDC2626)],
  ),
];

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
  bool _isSavingAvatar = false;

  String _email = '';
  String _rollNumber = '';
  String _studentClass = '';
  String _board = '';
  String _organizationName = '';
  String? _avatarUrl;
  String? _googlePhotoUrl;

  bool _practicalReminders = true;
  bool _marksUpdates = true;
  bool _courseUpdates = false;
  bool _weeklyReports = true;

  bool get _hasPassword =>
      _auth.currentUser?.providerData.any(
            (info) => info.providerId == 'password',
      ) ??
          false;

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

      var data = document.data() ?? <String, dynamic>{};

      // ── SELF-HEAL (website StudentProfile.tsx) ──────────────────────
      // Signed in to Firebase Auth but no users/{uid} document — e.g. the
      // original sign-up stopped halfway after the Auth account was
      // created. Rebuild the profile from the Auth info instead of
      // showing a blank form forever.
      if (!document.exists) {
        data = await _rebuildMissingProfile(user);
      }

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

      _avatarUrl = _readText(
        data,
        const ['avatarUrl'],
      );
      if (_avatarUrl!.isEmpty) {
        _avatarUrl = null;
      }

      _googlePhotoUrl = user.photoURL;

    } on _DeletedAccountException catch (error) {
      if (mounted) {
        _showMessage(error.message, isError: true);
      }
    } catch (error) {
      if (mounted) {
        // Show the reason (website: a visible red banner) and whatever the
        // sign-in already knows, instead of a silent blank form.
        if (_nameController.text.isEmpty) {
          _nameController.text = user.displayName ?? '';
        }
        if (_email.isEmpty) {
          _email = user.email ?? '';
        }

        final code = error is FirebaseException ? ' (${error.code})' : '';

        _showMessage(
          'Could not load your full profile$code. '
              'Please refresh or sign in again.',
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

  /// Was this email permanently deleted by an admin / organization?
  /// (Same `blockedAccounts` check the website's sign-in uses, so a
  /// deleted account is never "healed" back to life here.)
  Future<bool> _isEmailBlocked(String? email) async {
    final normalized = (email ?? '').trim().toLowerCase();

    if (normalized.isEmpty) return false;

    try {
      final snapshot = await _firestore
          .collection('blockedAccounts')
          .where('email', isEqualTo: normalized)
          .limit(1)
          .get();

      return snapshot.docs.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  /// Website: `getNextRollNumber()` for a PUBLIC student —
  /// `R-<year>-NNN`, one more than the highest existing public roll number.
  Future<String?> _nextRollNumber() async {
    final year = DateTime.now().year;
    final prefix = 'R-$year-';

    try {
      final snapshot = await _firestore
          .collection('users')
          .where('role', isEqualTo: 'student')
          .get();

      var highest = 0;

      for (final doc in snapshot.docs) {
        final data = doc.data();
        final organizationId = data['organizationId']?.toString().trim() ?? '';
        if (organizationId.isNotEmpty) continue;

        final roll = data['rollNumber']?.toString() ?? '';
        if (!roll.startsWith(prefix)) continue;

        final number = int.tryParse(roll.substring(prefix.length)) ?? 0;
        if (number > highest) highest = number;
      }

      return '$prefix${(highest + 1).toString().padLeft(3, '0')}';
    } catch (_) {
      // Website: falls back to a time-based number; a missing roll number
      // is also acceptable (the profile shows "Not assigned").
      return null;
    }
  }

  /// Creates the missing `users/{uid}` document from the Auth account and
  /// returns it.
  Future<Map<String, dynamic>> _rebuildMissingProfile(User user) async {
    if (await _isEmailBlocked(user.email)) {
      throw const _DeletedAccountException();
    }

    final email = (user.email ?? '').toLowerCase();
    final name = (user.displayName ?? '').trim().isNotEmpty
        ? user.displayName!.trim()
        : (email.contains('@') ? email.split('@').first : 'Student');

    final rollNumber = await _nextRollNumber();

    final profile = <String, dynamic>{
      'id': user.uid,
      'name': name,
      'email': email,
      'role': 'student',
      'photoURL': ?user.photoURL,
      'class': 'Class 9',
      'board': 'Karachi Sindh Board',
      'rollNumber': ?rollNumber,
    };

    await _firestore.collection('users').doc(user.uid).set({
      ...profile,
      'createdAt': FieldValue.serverTimestamp(),
    });

    return profile;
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

  /// Persists a new name, called from the dedicated Personal
  /// Information screen. Returns `null` on success, or an error
  /// message the caller can surface if the save failed.
  Future<String?> _performSaveName(String newName) async {
    final user = _auth.currentUser;

    if (user == null) {
      return 'No account is currently signed in.';
    }

    try {
      await _firestore
          .collection('users')
          .doc(user.uid)
          .set(
        {
          'name': newName,
          'updatedAt':
          FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      await user.updateDisplayName(newName);

      if (!mounted) {
        return null;
      }

      setState(() {
        _nameController.text = newName;
      });

      return null;
    } catch (error) {
      return 'Unable to save your changes.\n$error';
    }
  }

  Future<PasswordActionResult> _performSendPasswordReset() async {
    final email =
        _auth.currentUser?.email?.trim() ??
            _email.trim();

    if (email.isEmpty) {
      return const PasswordActionResult(
        success: false,
        message: 'No email address is available for this account.',
      );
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

    if (shouldSend != true) {
      return const PasswordActionResult(
        success: false,
        message: '',
      );
    }

    try {
      await _auth.sendPasswordResetEmail(
        email: email,
      );

      return const PasswordActionResult(
        success: true,
        message: 'Password-reset email sent.',
      );
    } on FirebaseAuthException catch (error) {
      return PasswordActionResult(
        success: false,
        message:
        error.message ?? 'Unable to send the reset email.',
      );
    } catch (error) {
      return PasswordActionResult(
        success: false,
        message: 'Unable to send the reset email.\n$error',
      );
    }
  }


  Future<PasswordActionResult> _performChangePassword(
      String currentPassword,
      String newPassword,
      ) async {
    final user = _auth.currentUser;
    final email = user?.email?.trim() ?? _email.trim();

    if (user == null || email.isEmpty) {
      return const PasswordActionResult(
        success: false,
        message: 'No account is currently signed in.',
      );
    }

    // Google-only accounts have no existing password to verify, so the
    // current-password field isn't required for them — everyone else
    // must fill it in to confirm it's really them.
    if (_hasPassword && currentPassword.isEmpty) {
      return const PasswordActionResult(
        success: false,
        message: 'Please enter your current password.',
      );
    }

    if (newPassword.isEmpty) {
      return const PasswordActionResult(
        success: false,
        message: 'Please fill in the new password fields.',
      );
    }

    if (newPassword.length < 6) {
      return const PasswordActionResult(
        success: false,
        message: 'New password must be at least 6 characters.',
      );
    }

    try {
      final newCredential = EmailAuthProvider.credential(
        email: email,
        password: newPassword,
      );

      if (_hasPassword) {
        final currentCredential = EmailAuthProvider.credential(
          email: email,
          password: currentPassword,
        );

        await user.reauthenticateWithCredential(
          currentCredential,
        );

        await user.updatePassword(newPassword);
      } else {
        // No password on this account yet (e.g. signed in with Google
        // only) — link one instead of updating one, which also lets
        // the student sign in with email/password from now on.
        await user.linkWithCredential(newCredential);
      }

      HapticFeedback.mediumImpact();

      return PasswordActionResult(
        success: true,
        message: _hasPassword
            ? 'Password changed successfully.'
            : 'Password set successfully. You can now also sign in with your email and this password.',
      );
    } on FirebaseAuthException catch (error) {
      String message;

      switch (error.code) {
        case 'wrong-password':
        case 'invalid-credential':
          message = 'Your current password is incorrect.';
          break;
        case 'weak-password':
          message = 'Please choose a stronger new password.';
          break;
        case 'requires-recent-login':
          message =
          'For security, please sign out and sign in again before changing your password.';
          break;
        case 'too-many-requests':
          message =
          'Too many attempts. Please wait a moment and try again.';
          break;
        case 'credential-already-in-use':
        case 'email-already-in-use':
        case 'provider-already-linked':
          message =
          'This account already has a password set. Please sign out and back in, then try again.';
          break;
        default:
          message = error.message ??
              'Unable to change your password.';
      }

      return PasswordActionResult(success: false, message: message);
    } catch (error) {
      return PasswordActionResult(
        success: false,
        message: 'Unable to change your password.\n$error',
      );
    }
  }

  Future<void> _openChangePasswordScreen() {
    return Navigator.of(context).push(
      AppPageRoute<void>(
        builder: (_) => StudentChangePasswordScreen(
          hasPassword: _hasPassword,
          onChangePassword: _performChangePassword,
          onSendResetLink: _performSendPasswordReset,
        ),
      ),
    );
  }

  Future<void> _openPersonalInfoScreen() {
    return Navigator.of(context).push(
      AppPageRoute<void>(
        builder: (_) => StudentPersonalInfoScreen(
          initialName: _nameController.text,
          email: _email,
          rollNumber:
          _rollNumber.isEmpty ? 'Not assigned' : _rollNumber,
          studentClass:
          _studentClass.isEmpty ? 'Not assigned' : _studentClass,
          board: _board.isEmpty ? 'Not assigned' : _board,
          organizationName: _organizationName.isEmpty
              ? 'Not assigned'
              : _organizationName,
          onSaveName: _performSaveName,
        ),
      ),
    );
  }

  /// Only 'http'/'https'/'data:' values are real, renderable images —
  /// matches the website's own check. Anything else (e.g. a value saved
  /// by the website's custom avatar builder, which this app doesn't yet
  /// support) safely falls back to initials instead of crashing an
  /// Image.network call.
  String? get _resolvedAvatarUrl {
    final url = _avatarUrl;
    if (url == null) {
      return null;
    }
    if (url.startsWith('http') || url.startsWith('data:')) {
      return url;
    }
    return null;
  }

  /// If the saved avatarUrl is one of this app's own presets
  /// (`preset:<id>`), returns the matching preset; otherwise null.
  _AvatarPreset? get _resolvedAvatarPreset {
    final url = _avatarUrl;
    if (url == null || !url.startsWith('preset:')) {
      return null;
    }
    final id = url.substring('preset:'.length);
    for (final preset in _kAvatarPresets) {
      if (preset.id == id) {
        return preset;
      }
    }
    return null;
  }

  /// The full custom-built avatar, if that's what's saved. Takes
  /// priority over everything else, same as the website's own
  /// AvatarDisplay priority order (builder > preset > real image >
  /// initials).
  AvatarConfig? get _resolvedAvatarBuilderConfig {
    return AvatarConfig.parse(_avatarUrl);
  }

  Future<void> _saveAvatarUrl(
      String url, {
        bool popOnSuccess = true,
      }) async {
    final user = _auth.currentUser;
    if (user == null || _isSavingAvatar) {
      return;
    }

    setState(() {
      _isSavingAvatar = true;
    });

    try {
      await _firestore
          .collection('users')
          .doc(user.uid)
          .set(
        {'avatarUrl': url},
        SetOptions(merge: true),
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _avatarUrl = url;
      });

      HapticFeedback.mediumImpact();
      _showMessage('Profile picture updated!');
      if (popOnSuccess) {
        Navigator.of(context).pop();
      }
    } catch (error) {
      if (!mounted) {
        return;
      }
      _showMessage(
        'Could not update your profile picture.\n$error',
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSavingAvatar = false;
        });
      }
    }
  }

  Future<void> _pickAndUploadPhoto() async {
    if (_isSavingAvatar) {
      return;
    }

    XFile? pickedFile;
    try {
      pickedFile = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        // Resized + compressed client-side, same idea as the website's
        // own upload flow, so the resulting data URI stays small
        // enough to store on the user's Firestore document.
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 70,
      );
    } on PlatformException catch (error) {
      if (!mounted) {
        return;
      }
      if (error.code == 'photo_access_denied' ||
          error.code == 'camera_access_denied') {
        _showMessage(
          'Photo library access is turned off for this app. '
              'Enable it in your device Settings, then try again.',
          isError: true,
        );
      } else {
        _showMessage(
          'Could not open your photo library.\n${error.message ?? error.code}',
          isError: true,
        );
      }
      return;
    } catch (error) {
      if (!mounted) {
        return;
      }
      _showMessage(
        'Could not open your photo library.\n$error',
        isError: true,
      );
      return;
    }

    if (pickedFile == null) {
      return;
    }

    try {
      final bytes = await pickedFile.readAsBytes();
      final base64Data = base64Encode(bytes);
      final dataUri = 'data:image/jpeg;base64,$base64Data';

      await _saveAvatarUrl(dataUri);
    } catch (error) {
      if (!mounted) {
        return;
      }
      _showMessage(
        'Could not process that photo.\n$error',
        isError: true,
      );
    }
  }

  Future<void> _showAvatarPicker() async {
    await showAvatarPickerSheet(
      context: context,
      initials: _initials,
      currentAvatarUrl: _resolvedAvatarUrl,
      currentBuilderConfig: _resolvedAvatarBuilderConfig,
      googlePhotoUrl: _googlePhotoUrl,
      onSaveAvatarUrl: (url) => _saveAvatarUrl(url),
      onUploadPhoto: _pickAndUploadPhoto,
      onUseGooglePhoto: _googlePhotoUrl == null
          ? null
          : () => _saveAvatarUrl(_googlePhotoUrl!),
    );
  }

  Future<void> _showThemeSelector() async {
    final selectedMode =
    await showModalBottomSheet<ThemeMode>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        final currentMode =
            ThemeController.themeMode.value;

        return SafeArea(
          child: SingleChildScrollView(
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

    // StudentShell is the only route on the stack (sign-in got here via
    // pushAndRemoveUntil), so popUntil has nothing to pop back to and
    // silently does nothing. Clear the stack the same way sign-in built
    // it, landing back on role selection.
    Navigator.of(context).pushAndRemoveUntil(
      AppPageRoute<void>(
        builder: (_) => const RoleSelectionScreen(),
      ),
          (route) => false,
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
                      avatarUrl: _resolvedAvatarUrl,
                      avatarPreset: _resolvedAvatarPreset,
                      avatarBuilderConfig:
                      _resolvedAvatarBuilderConfig,
                      avatarRemoved: _avatarUrl == 'none',
                      googlePhotoUrl: _googlePhotoUrl,
                      onTapAvatar: _showAvatarPicker,
                    ),

                    const SizedBox(height: 24),

                    const _SectionTitle(
                      title: 'Personal information',
                      subtitle:
                      'Information linked to your student account',
                    ),

                    const SizedBox(height: 14),

                    _SettingsGroup(
                      children: [
                        _SettingsTile(
                          icon: Icons.badge_outlined,
                          iconColor: AppColors.primary,
                          title: 'Personal information',
                          subtitle:
                          'Your name, class, and account details',
                          trailing: const Icon(
                            Icons.chevron_right_rounded,
                          ),
                          onTap: _openPersonalInfoScreen,
                        ),
                      ],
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
                          icon: Icons.lock_reset_rounded,
                          iconColor: AppColors.primary,
                          title: 'Change password',
                          subtitle: _hasPassword
                              ? 'Update your sign-in password'
                              : 'Set a password for this account',
                          trailing: const Icon(
                            Icons.chevron_right_rounded,
                          ),
                          onTap: _openChangePasswordScreen,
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
    required this.avatarUrl,
    required this.avatarPreset,
    required this.avatarBuilderConfig,
    required this.avatarRemoved,
    required this.googlePhotoUrl,
    required this.onTapAvatar,
  });

  final String initials;
  final String? avatarUrl;
  final _AvatarPreset? avatarPreset;
  final AvatarConfig? avatarBuilderConfig;
  final bool avatarRemoved;
  final String? googlePhotoUrl;
  final VoidCallback onTapAvatar;

  @override
  Widget build(BuildContext context) {
    // Website shows the Google photo automatically until the student
    // picks something else — same priority order here. A chosen preset
    // counts as "something else" too, and so does explicitly removing
    // the photo — neither should be overridden by falling back to the
    // Google photo.
    final displayImageUrl = avatarUrl ??
        ((avatarPreset == null &&
            avatarBuilderConfig == null &&
            !avatarRemoved)
            ? googlePhotoUrl
            : null);

    return Container(
      padding: const EdgeInsets.all(18),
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
        clipBehavior: Clip.none,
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

          Positioned(
            right: -10,
            top: -14,
            child: Transform.rotate(
              angle: 0.35,
              child: Icon(
                Icons.auto_awesome_rounded,
                size: 60,
                color: Colors.white.withValues(
                  alpha: 0.12,
                ),
              ),
            ),
          ),

          // Website: flex row on wide screens, stacked on narrow ones —
          // LayoutBuilder switches to a column below ~300px of content
          // width so the title never overflows on small phones.
          LayoutBuilder(
            builder: (context, constraints) {
              final isNarrow = constraints.maxWidth < 300;

              final avatar = _HeaderAvatar(
                initials: initials,
                imageUrl: displayImageUrl,
                preset: avatarPreset,
                builderConfig: avatarBuilderConfig,
                onTap: onTapAvatar,
              );

              final textBlock = Column(
                crossAxisAlignment: isNarrow
                    ? CrossAxisAlignment.center
                    : CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.person_outline_rounded,
                        color: Colors.white,
                        size: 19,
                      ),
                      const SizedBox(width: 7),
                      Flexible(
                        child: Text(
                          'Profile & Settings',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.headingMedium
                              .copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 18,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    'Manage your account, notifications and preferences',
                    textAlign: isNarrow
                        ? TextAlign.center
                        : TextAlign.start,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodySmall.copyWith(
                      fontSize: 12,
                      color: Colors.white.withValues(
                        alpha: 0.88,
                      ),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Click your picture to change it',
                    textAlign: isNarrow
                        ? TextAlign.center
                        : TextAlign.start,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: Colors.white.withValues(
                        alpha: 0.62,
                      ),
                      fontSize: 10.5,
                    ),
                  ),
                ],
              );

              if (isNarrow) {
                return Column(
                  crossAxisAlignment:
                  CrossAxisAlignment.center,
                  children: [
                    avatar,
                    const SizedBox(height: 14),
                    textBlock,
                  ],
                );
              }

              return Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  avatar,
                  const SizedBox(width: 16),
                  Expanded(child: textBlock),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

/// Decodes the base64 portion of a `data:` URI, returning null instead
/// of throwing if the string is malformed.
Uint8List? _tryDecodeBase64(String base64Data) {
  try {
    return base64Decode(base64Data);
  } catch (_) {
    return null;
  }
}

class _HeaderAvatar extends StatelessWidget {
  const _HeaderAvatar({
    required this.initials,
    required this.imageUrl,
    required this.preset,
    required this.builderConfig,
    required this.onTap,
  });

  final String initials;
  final String? imageUrl;
  final _AvatarPreset? preset;
  final AvatarConfig? builderConfig;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 68,
          height: 68,
          alignment: Alignment.center,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.white.withValues(alpha: 0.55),
                Colors.white.withValues(alpha: 0.15),
              ],
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.18),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Stack(
            children: [
              Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(
                    alpha: 0.20,
                  ),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(
                      alpha: 0.38,
                    ),
                    width: 1.4,
                  ),
                ),
                child: ClipOval(
                  child: builderConfig != null
                      ? CharacterAvatarWidget(
                    config: builderConfig!,
                    size: 62,
                  )
                      : preset != null
                      ? DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: preset!.colors,
                      ),
                    ),
                    child: Icon(
                      preset!.icon,
                      color: Colors.white,
                      size: 27,
                    ),
                  )
                      : imageUrl == null
                      ? Text(
                    initials,
                    style: AppTextStyles.headingLarge
                        .copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 22,
                    ),
                  )
                      : Builder(
                    builder: (context) {
                      // Uploaded photos are stored as `data:` URIs
                      // (base64), not real network URLs — Image.network
                      // can only fetch http(s) resources, so it was
                      // silently failing on these and falling back to
                      // initials via errorBuilder, which looked like
                      // "nothing happened" after uploading or after a
                      // Google photo. Decode and render those with
                      // Image.memory instead; keep Image.network for
                      // genuine http(s) URLs (Google photos).
                      if (imageUrl!.startsWith('data:')) {
                        final commaIndex = imageUrl!.indexOf(',');
                        final bytes = commaIndex == -1
                            ? null
                            : _tryDecodeBase64(
                          imageUrl!.substring(
                              commaIndex + 1),
                        );

                        if (bytes == null) {
                          return Text(
                            initials,
                            style: AppTextStyles
                                .headingLarge
                                .copyWith(
                              color: Colors.white,
                              fontWeight:
                              FontWeight.w800,
                              fontSize: 22,
                            ),
                          );
                        }

                        return Image.memory(
                          bytes,
                          fit: BoxFit.cover,
                          width: double.infinity,
                          height: double.infinity,
                          errorBuilder: (context, error,
                              stackTrace) {
                            return Text(
                              initials,
                              style: AppTextStyles
                                  .headingLarge
                                  .copyWith(
                                color: Colors.white,
                                fontWeight:
                                FontWeight.w800,
                                fontSize: 22,
                              ),
                            );
                          },
                        );
                      }

                      return Image.network(
                        imageUrl!,
                        fit: BoxFit.cover,
                        width: double.infinity,
                        height: double.infinity,
                        errorBuilder:
                            (context, error, stackTrace) {
                          return Text(
                            initials,
                            style: AppTextStyles
                                .headingLarge
                                .copyWith(
                              color: Colors.white,
                              fontWeight:
                              FontWeight.w800,
                              fontSize: 22,
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ),

              Positioned(
                right: -2,
                bottom: -2,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white,
                      width: 1.6,
                    ),
                  ),
                  child: const Icon(
                    Icons.photo_camera_rounded,
                    size: 10,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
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
            fontSize: 16,
            color: theme.colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          subtitle,
          style: AppTextStyles.bodySmall.copyWith(
            fontSize: 12,
            color: theme
                .colorScheme.onSurfaceVariant,
          ),
        ),
      ],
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
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(
              alpha: theme.brightness == Brightness.dark
                  ? 0.22
                  : 0.05,
            ),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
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
          padding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 13,
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: iconColor.withValues(
                    alpha: 0.11,
                  ),
                  borderRadius:
                  BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  color: iconColor,
                  size: 19,
                ),
              ),

              const SizedBox(width: 12),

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
                        fontSize: 14,
                        color:
                        theme.colorScheme.onSurface,
                        fontWeight:
                        FontWeight.w600,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style:
                      AppTextStyles.bodySmall
                          .copyWith(
                        fontSize: 11.5,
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
      indent: 64,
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
            padding: const EdgeInsets.all(13),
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
                  size: 21,
                  color: isSelected
                      ? AppColors.primary
                      : theme.colorScheme
                      .onSurfaceVariant,
                ),
                const SizedBox(width: 12),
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
                          fontSize: 14,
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
                          fontSize: 11.5,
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
                  size: 21,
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
    return SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        onPressed: onLogout,
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.error,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(
            vertical: 14,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        icon: const Icon(
          Icons.logout_rounded,
          size: 19,
        ),
        label: const Text(
          'Log out from account',
        ),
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

/// Thrown when a signed-in account's email is on the admin-deleted list.
class _DeletedAccountException implements Exception {
  const _DeletedAccountException();

  String get message =>
      'This account has been deleted. Please contact the administrator.';

  @override
  String toString() => message;
}
