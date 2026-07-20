import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';

class StudentProfileScreen extends StatelessWidget {
  const StudentProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    final name = (user?.displayName?.trim().isNotEmpty ?? false)
        ? user!.displayName!
        : 'Student';

    final email = user?.email ?? 'No email';

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(
          AppSpacing.screenPadding,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 10),

            const Text(
              'Profile',
              style: AppTextStyles.headingLarge,
            ),

            const SizedBox(height: 24),

            Center(
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 48,
                    backgroundColor:
                    AppColors.student.withValues(alpha: .15),
                    child: const Icon(
                      Icons.person,
                      size: 50,
                      color: AppColors.student,
                    ),
                  ),

                  const SizedBox(height: 16),

                  Text(
                    name,
                    style: AppTextStyles.headingMedium,
                  ),

                  const SizedBox(height: 6),

                  Text(
                    email,
                    style: AppTextStyles.bodyMedium,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 36),

            const Text(
              'Account Information',
              style: AppTextStyles.headingSmall,
            ),

            const SizedBox(height: 16),

            _ProfileTile(
              icon: Icons.email_outlined,
              title: 'Email',
              value: email,
            ),

            _ProfileTile(
              icon: Icons.school_outlined,
              title: 'Role',
              value: 'Student',
            ),

            _ProfileTile(
              icon: Icons.verified_user_outlined,
              title: 'Account Status',
              value: 'Active',
            ),

            const SizedBox(height: 30),

            const Text(
              'Settings',
              style: AppTextStyles.headingSmall,
            ),

            const SizedBox(height: 14),

            Card(
              child: ListTile(
                leading: const Icon(
                  Icons.lock_outline,
                ),
                title: const Text(
                  'Change Password',
                ),
                subtitle: const Text(
                  'Coming soon',
                ),
                trailing: const Icon(
                  Icons.chevron_right,
                ),
                onTap: () {
                  ScaffoldMessenger.of(context)
                      .showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Password change will be added later.',
                      ),
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: 10),

            Card(
              child: ListTile(
                leading: const Icon(
                  Icons.info_outline,
                ),
                title: const Text(
                  'About LabeXplorer',
                ),
                subtitle: const Text(
                  'Version 1.0',
                ),
                trailing: const Icon(
                  Icons.chevron_right,
                ),
                onTap: () {
                  showAboutDialog(
                    context: context,
                    applicationName: 'VR LabeXplorer',
                    applicationVersion: '1.0',
                    applicationLegalese:
                    'Developed for Virtual Laboratory Learning.',
                  );
                },
              ),
            ),

            const SizedBox(height: 24),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.error,
                ),
                icon: const Icon(
                  Icons.logout,
                ),
                label: const Text(
                  'Logout',
                ),
                onPressed: () async {
                  await FirebaseAuth.instance.signOut();

                  if (!context.mounted) {
                    return;
                  }

                  Navigator.of(context).popUntil(
                        (route) => route.isFirst,
                  );
                },
              ),
            ),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}

class _ProfileTile extends StatelessWidget {
  const _ProfileTile({
    required this.icon,
    required this.title,
    required this.value,
  });

  final IconData icon;
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(
        bottom: 12,
      ),
      child: ListTile(
        leading: Icon(
          icon,
          color: AppColors.student,
        ),
        title: Text(title),
        subtitle: Text(value),
      ),
    );
  }
}