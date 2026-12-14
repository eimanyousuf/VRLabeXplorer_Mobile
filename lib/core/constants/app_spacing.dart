class AppSpacing {
  AppSpacing._();

  // Screen padding
  static const double screenPadding = 20;
  static const double screenPaddingSmall = 16;
  static const double screenPaddingLarge = 24;

  // General spacing
  static const double xSmall = 4;
  static const double small = 8;
  static const double medium = 12;
  static const double large = 16;
  static const double xLarge = 20;
  static const double section = 24;
  static const double sectionLarge = 32;

  // Backward-compatible aliases
  static const double spacingSmall = small;
  static const double spacingMedium = medium;
  static const double spacingLarge = large;

  // Border radii
  static const double radiusSmall = 10;
  static const double radiusMedium = 16;
  static const double radiusLarge = 22;
  static const double radiusXLarge = 28;
  static const double radiusRound = 999;

  // Common component sizes
  static const double buttonHeight = 54;
  static const double compactButtonHeight = 46;
  static const double inputHeight = 56;
  static const double iconButtonSize = 46;
  static const double navigationHeight = 76;

  // Icon sizes
  static const double iconSmall = 18;
  static const double iconMedium = 22;
  static const double iconLarge = 28;
  static const double iconXLarge = 40;

  // Responsive limits
  static const double smallPhoneWidth = 360;
  static const double tabletBreakpoint = 600;
  static const double desktopBreakpoint = 1000;
  static const double contentMaxWidth = 720;

  static double horizontalPadding(double width) {
    if (width < smallPhoneWidth) {
      return screenPaddingSmall;
    }

    if (width >= tabletBreakpoint) {
      return screenPaddingLarge;
    }

    return screenPadding;
  }

  static int responsiveColumnCount(double width) {
    if (width >= desktopBreakpoint) {
      return 4;
    }

    if (width >= tabletBreakpoint) {
      return 3;
    }

    return 2;
  }
}