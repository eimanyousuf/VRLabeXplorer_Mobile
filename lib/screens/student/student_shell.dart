import 'package:flutter/material.dart';

import '../../core/navigation/student_tab_controller.dart';
import '../../core/widgets/student_bottom_nav.dart';
import 'student_chatbot_screen.dart';
import 'student_dashboard_screen.dart';
import 'student_labs_screen.dart';
import 'student_profile_screen.dart';

/// Student portal shell.
///
/// Bottom tab navigation between Dashboard, Labs, AI Chatbot, and
/// Profile — no side nav bar like the website. The four tabs live in
/// one horizontally swipeable [PageView] so switching feels like
/// Instagram's tab bar: a smooth drag between tabs, not just a tap.
/// Tapping a bottom-bar icon animates to that page instead of jumping.
/// Each tab keeps its own state alive while off-screen (scroll
/// position, chat history, filters, etc. survive switching away and
/// back) via [_KeepAlivePage].
class StudentShell extends StatefulWidget {
  const StudentShell({super.key});

  @override
  State<StudentShell> createState() => _StudentShellState();
}

class _StudentShellState extends State<StudentShell> {
  late final PageController _pageController;
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: 0);

    // Lets a screen pushed on top of this shell (e.g. the Biology Lab
    // subject screen) request a tab switch and pop back here — see
    // StudentTabController for how that round-trip works.
    StudentTabController.instance.addListener(
      _handleTabSwitchRequest,
    );
  }

  @override
  void dispose() {
    StudentTabController.instance.removeListener(
      _handleTabSwitchRequest,
    );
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
  /// swipe-in-progress the same way Instagram's does.
  void _handlePageChanged(int index) {
    if (index == _selectedIndex) {
      return;
    }
    setState(() => _selectedIndex = index);
  }

  List<Widget> get _screens {
    return [
      _KeepAlivePage(
        child: StudentDashboardScreen(
          onOpenLabs: () => _changeScreen(1),
          onOpenChatbot: () => _changeScreen(2),
          onOpenProfile: () => _changeScreen(3),
        ),
      ),
      const _KeepAlivePage(child: StudentLabsScreen()),
      const _KeepAlivePage(child: StudentChatbotScreen()),
      const _KeepAlivePage(child: StudentProfileScreen()),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // Read once, at the top-level Scaffold that actually owns
    // keyboard resizing — the most reliable place to check this,
    // rather than re-deriving it deep inside an individual tab.
    // When any tab's keyboard is open, the floating nav bar can't
    // usefully be tapped anyway (the keyboard covers that area on
    // most screens), and for the chatbot specifically it was
    // overlapping the input field. Sliding it away while typing and
    // back in when the keyboard closes avoids that entirely without
    // any tab needing to know about the others.
    final keyboardOpen =
        MediaQuery.of(context).viewInsets.bottom > 0;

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
          offset: keyboardOpen
              ? const Offset(0, 1)
              : Offset.zero,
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

/// Forces a tab's subtree to stay alive while scrolled off-screen in
/// the PageView, regardless of whether the screen widget itself opts
/// into AutomaticKeepAliveClientMixin — so swiping away and back never
/// resets scroll position, in-progress chat, or filter state.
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

