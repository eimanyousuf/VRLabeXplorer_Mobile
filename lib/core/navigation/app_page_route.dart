import 'package:flutter/material.dart';

class AppPageRoute<T> extends PageRouteBuilder<T> {
  AppPageRoute({
    required WidgetBuilder builder,
    super.settings,
    super.fullscreenDialog = false,
  }) : super(
    transitionDuration: const Duration(
      milliseconds: 320,
    ),
    reverseTransitionDuration: const Duration(
      milliseconds: 260,
    ),
    pageBuilder: (
        context,
        animation,
        secondaryAnimation,
        ) {
      return builder(context);
    },
    transitionsBuilder: (
        context,
        animation,
        secondaryAnimation,
        child,
        ) {
      final curvedAnimation = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );

      final slideAnimation = Tween<Offset>(
        begin: const Offset(0.04, 0),
        end: Offset.zero,
      ).animate(curvedAnimation);

      return FadeTransition(
        opacity: curvedAnimation,
        child: SlideTransition(
          position: slideAnimation,
          child: child,
        ),
      );
    },
  );
}

class AppFadeRoute<T> extends PageRouteBuilder<T> {
  AppFadeRoute({
    required WidgetBuilder builder,
    super.settings,
  }) : super(
    transitionDuration: const Duration(
      milliseconds: 300,
    ),
    reverseTransitionDuration: const Duration(
      milliseconds: 240,
    ),
    pageBuilder: (
        context,
        animation,
        secondaryAnimation,
        ) {
      return builder(context);
    },
    transitionsBuilder: (
        context,
        animation,
        secondaryAnimation,
        child,
        ) {
      return FadeTransition(
        opacity: CurvedAnimation(
          parent: animation,
          curve: Curves.easeOut,
        ),
        child: child,
      );
    },
  );
}