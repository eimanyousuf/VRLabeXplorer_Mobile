import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import 'student_chatbot_screen.dart';
import 'student_dashboard_screen.dart';
import 'student_labs_screen.dart';
import 'student_profile_screen.dart';

class StudentShell extends StatefulWidget {
  const StudentShell({super.key});

  @override
  State<StudentShell> createState() => _StudentShellState();
}

class _StudentShellState extends State<StudentShell> {
  int _selectedIndex = 0;

  void _changeScreen(int index) {
    if (index == _selectedIndex) {
      return;
    }

    setState(() {
      _selectedIndex = index;
    });
  }

  List<Widget> get _screens {
    return [
      StudentDashboardScreen(
        onOpenLabs: () => _changeScreen(1),
        onOpenChatbot: () => _changeScreen(2),
        onOpenProfile: () => _changeScreen(3),
      ),
      const StudentLabsScreen(),
      const StudentChatbotScreen(),
      const StudentProfileScreen(),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _selectedIndex == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) {
          return;
        }

        if (_selectedIndex != 0) {
          _changeScreen(0);
        }
      },
      child: Scaffold(
        body: IndexedStack(
          index: _selectedIndex,
          children: _screens,
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _selectedIndex,
          onDestinationSelected: _changeScreen,
          indicatorColor: AppColors.student.withValues(
            alpha: 0.14,
          ),
          destinations: const [
            NavigationDestination(
              icon: Icon(
                Icons.home_outlined,
              ),
              selectedIcon: Icon(
                Icons.home_rounded,
              ),
              label: 'Home',
            ),
            NavigationDestination(
              icon: Icon(
                Icons.science_outlined,
              ),
              selectedIcon: Icon(
                Icons.science_rounded,
              ),
              label: 'Labs',
            ),
            NavigationDestination(
              icon: Icon(
                Icons.smart_toy_outlined,
              ),
              selectedIcon: Icon(
                Icons.smart_toy_rounded,
              ),
              label: 'AI Chat',
            ),
            NavigationDestination(
              icon: Icon(
                Icons.person_outline_rounded,
              ),
              selectedIcon: Icon(
                Icons.person_rounded,
              ),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }
}