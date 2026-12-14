import 'package:flutter/material.dart';

import '../../core/navigation/student_tab_controller.dart';
import '../../core/widgets/student_bottom_nav.dart';
import 'teacher_chatbot_screen.dart';
import 'teacher_dashboard_screen.dart';
import 'teacher_labs_screen.dart';
import 'teacher_profile_screen.dart';

/// Teacher portal shell.
///
/// Exactly the same structure as `StudentShell`: bottom tab navigation
/// between Home, Labs, AI and Profile using the very same floating
/// [StudentBottomNav] bar (same icons, labels, colors and animation),
/// with the four tabs living in one swipeable [PageView] and each tab
/// kept alive while off-screen.
///
/// Home (the Teacher Dashboard), Labs (the Biology Virtual Labs hub),
/// AI (the AI Lab Assistant) and Profile (Profile & Settings) are all
/// built.
class TeacherShell extends StatefulWidget {
  const TeacherShell({super.key});

  @override
  State<TeacherShell> createState() => _TeacherShellState();
}

class _TeacherShellState extends State<TeacherShell> {
  /// Space each tab keeps clear at the bottom for the floating bar
  /// (bar height + its margin + a little breathing room) — the same
  /// 120 px of bottom padding the Student tabs use.
  static const double _bottomNavSpace = 88;

  late final PageController _pageController;
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: 0);

    // Lets a screen pushed on top of this shell (the Biology Lab
    // screen opened from Labs) ask for a bottom-tab switch and pop
    // back here — same round-trip the Student shell uses.
    StudentTabController.instance.addListener(_handleTabSwitchRequest);
  }

  @override
  void dispose() {
    StudentTabController.instance.removeListener(_handleTabSwitchRequest);
    _pageController.dispose();
    super.dispose();
  }

  void _handleTabSwitchRequest() {
    final requestedIndex = StudentTabController.instance.value;

    if (requestedIndex == null) {
      return;
    }

    StudentTabController.instance.clear();
    _changeScreen(requestedIndex);
  }

  /// Used by both bottom-bar taps and the dashboard's shortcut
  /// callbacks — always animates the PageView rather than jumping, so
  /// the motion is consistent regardless of what triggered it.
  void _changeScreen(int index) {
    if (index == _selectedIndex) {
      return;
    }

    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }

  /// Fires on every frame of a drag as well as on programmatic
  /// animateToPage calls, so the bottom bar's highlighted tab tracks a
  /// swipe-in-progress.
  void _handlePageChanged(int index) {
    if (index == _selectedIndex) {
      return;
    }
    setState(() => _selectedIndex = index);
  }

  List<Widget> get _screens {
    return [
      _KeepAlivePage(
        child: TeacherDashboardScreen(
          bottomNavSpace: _bottomNavSpace,
        ),
      ),
      const _KeepAlivePage(
        child: TeacherLabsScreen(),
      ),
      const _KeepAlivePage(
        child: TeacherChatbotScreen(),
      ),
      const _KeepAlivePage(
        child: TeacherProfileScreen(),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // Slides the floating bar away while the keyboard is open, same as
    // the Student shell, so it never covers an input field.
    final keyboardOpen = MediaQuery.of(context).viewInsets.bottom > 0;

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
        extendBody: true,
        backgroundColor: theme.scaffoldBackgroundColor,
        body: PageView(
          controller: _pageController,
          onPageChanged: _handlePageChanged,
          physics: const PageScrollPhysics(),
          children: _screens,
        ),
        bottomNavigationBar: AnimatedSlide(
          offset: keyboardOpen ? const Offset(0, 1) : Offset.zero,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          child: AnimatedOpacity(
            opacity: keyboardOpen ? 0.0 : 1.0,
            duration: const Duration(milliseconds: 180),
            child: IgnorePointer(
              ignoring: keyboardOpen,
              child: StudentBottomNav(
                selectedIndex: _selectedIndex,
                onSelected: _changeScreen,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Keeps a tab's subtree alive while scrolled off-screen in the
/// PageView, so swiping away and back never resets its state.
class _KeepAlivePage extends StatefulWidget {
  const _KeepAlivePage({required this.child});

  final Widget child;

  @override
  State<_KeepAlivePage> createState() => _KeepAlivePageState();
}

class _KeepAlivePageState extends State<_KeepAlivePage>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}
