import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../constants/app_spacing.dart';
import 'app_text_styles.dart';

class AppTheme {
  AppTheme._();

  static ThemeData get lightTheme {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: Brightness.light,
      primary: AppColors.primary,
      secondary: AppColors.secondary,
      surface: AppColors.surface,
      error: AppColors.error,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.background,
      fontFamily: 'Roboto',

      textTheme: _lightTextTheme,

      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: AppTextStyles.appBar,
        iconTheme: IconThemeData(
          color: AppColors.textPrimary,
        ),
      ),

      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        surfaceTintColor: Colors.transparent,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(
            AppSpacing.radiusLarge,
          ),
          side: const BorderSide(
            color: AppColors.border,
          ),
        ),
      ),

      inputDecorationTheme: _inputDecorationTheme(
        fillColor: AppColors.surface,
        borderColor: AppColors.border,
        hintColor: AppColors.textLight,
        textColor: AppColors.textPrimary,
      ),

      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          disabledBackgroundColor:
          AppColors.primary.withValues(alpha: 0.42),
          disabledForegroundColor:
          Colors.white.withValues(alpha: 0.76),
          minimumSize: const Size(
            double.infinity,
            54,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: 22,
            vertical: 15,
          ),
          elevation: 0,
          textStyle: AppTextStyles.button,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(
              AppSpacing.radiusLarge,
            ),
          ),
        ),
      ),

      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 13,
          ),
          textStyle: AppTextStyles.buttonSmall,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(
              AppSpacing.radiusMedium,
            ),
          ),
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          minimumSize: const Size(0, 50),
          padding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 13,
          ),
          textStyle: AppTextStyles.buttonSmall.copyWith(
            color: AppColors.primary,
          ),
          side: const BorderSide(
            color: AppColors.borderStrong,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(
              AppSpacing.radiusMedium,
            ),
          ),
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primary,
          textStyle: AppTextStyles.labelLarge.copyWith(
            color: AppColors.primary,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(
              AppSpacing.radiusMedium,
            ),
          ),
        ),
      ),

      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: AppColors.textPrimary,
          highlightColor:
          AppColors.primary.withValues(alpha: 0.08),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),

      navigationBarTheme: NavigationBarThemeData(
        height: 72,
        elevation: 0,
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor:
        AppColors.primary.withValues(alpha: 0.13),
        labelTextStyle: WidgetStateProperty.resolveWith(
              (states) {
            final isSelected = states.contains(
              WidgetState.selected,
            );

            return AppTextStyles.labelSmall.copyWith(
              color: isSelected
                  ? AppColors.primary
                  : AppColors.textSecondary,
              fontWeight: isSelected
                  ? FontWeight.w700
                  : FontWeight.w500,
            );
          },
        ),
        iconTheme: WidgetStateProperty.resolveWith(
              (states) {
            final isSelected = states.contains(
              WidgetState.selected,
            );

            return IconThemeData(
              size: isSelected ? 25 : 23,
              color: isSelected
                  ? AppColors.primary
                  : AppColors.textSecondary,
            );
          },
        ),
      ),

      bottomNavigationBarTheme:
      const BottomNavigationBarThemeData(
        backgroundColor: AppColors.surface,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: AppColors.textSecondary,
        elevation: 0,
        type: BottomNavigationBarType.fixed,
      ),

      chipTheme: ChipThemeData(
        backgroundColor: AppColors.surface,
        selectedColor:
        AppColors.primary.withValues(alpha: 0.12),
        disabledColor: AppColors.surfaceMuted,
        side: const BorderSide(
          color: AppColors.border,
        ),
        labelStyle: AppTextStyles.labelMedium,
        secondaryLabelStyle:
        AppTextStyles.labelMedium.copyWith(
          color: AppColors.primary,
          fontWeight: FontWeight.w700,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: 10,
          vertical: 8,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),

      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 16,
        titleTextStyle: AppTextStyles.headingMedium,
        contentTextStyle: AppTextStyles.bodyMedium,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
        ),
      ),

      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: AppColors.surface,
        showDragHandle: true,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(30),
          ),
        ),
      ),

      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.textPrimary,
        contentTextStyle: AppTextStyles.bodyMedium.copyWith(
          color: Colors.white,
        ),
        behavior: SnackBarBehavior.floating,
        elevation: 8,
        insetPadding: const EdgeInsets.fromLTRB(
          18,
          0,
          18,
          18,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
      ),

      dividerTheme: const DividerThemeData(
        color: AppColors.divider,
        thickness: 1,
        space: 1,
      ),

      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
              (states) {
            return states.contains(WidgetState.selected)
                ? Colors.white
                : AppColors.textLight;
          },
        ),
        trackColor: WidgetStateProperty.resolveWith(
              (states) {
            return states.contains(WidgetState.selected)
                ? AppColors.primary
                : AppColors.surfaceMuted;
          },
        ),
      ),

      progressIndicatorTheme:
      const ProgressIndicatorThemeData(
        color: AppColors.primary,
        linearTrackColor: AppColors.primaryLight,
        circularTrackColor: AppColors.primaryLight,
      ),

      floatingActionButtonTheme:
      const FloatingActionButtonThemeData(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 8,
        shape: CircleBorder(),
      ),

      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android:
          PredictiveBackPageTransitionsBuilder(),
          TargetPlatform.iOS:
          CupertinoPageTransitionsBuilder(),
        },
      ),
    );
  }

  static ThemeData get darkTheme {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: Brightness.dark,
      primary: AppColors.sciencePurple,
      secondary: AppColors.scienceCyan,
      surface: AppColors.darkSurface,
      error: AppColors.error,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.darkBackground,
      fontFamily: 'Roboto',

      textTheme: _darkTextTheme,

      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: AppColors.darkTextPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: AppTextStyles.appBar.copyWith(
          color: AppColors.darkTextPrimary,
        ),
        iconTheme: const IconThemeData(
          color: AppColors.darkTextPrimary,
        ),
      ),

      cardTheme: CardThemeData(
        color: AppColors.darkSurface,
        elevation: 0,
        margin: EdgeInsets.zero,
        surfaceTintColor: Colors.transparent,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(
            AppSpacing.radiusLarge,
          ),
          side: const BorderSide(
            color: AppColors.darkBorder,
          ),
        ),
      ),

      inputDecorationTheme: _inputDecorationTheme(
        fillColor: AppColors.darkSurfaceSoft,
        borderColor: AppColors.darkBorder,
        hintColor: AppColors.darkTextMuted,
        textColor: AppColors.darkTextPrimary,
      ),

      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          minimumSize: const Size(
            double.infinity,
            54,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: 22,
            vertical: 15,
          ),
          elevation: 0,
          textStyle: AppTextStyles.button,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(
              AppSpacing.radiusLarge,
            ),
          ),
        ),
      ),

      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          minimumSize: const Size(0, 48),
          textStyle: AppTextStyles.buttonSmall,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(
              AppSpacing.radiusMedium,
            ),
          ),
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.darkTextPrimary,
          side: const BorderSide(
            color: AppColors.darkBorder,
          ),
          minimumSize: const Size(0, 50),
          textStyle: AppTextStyles.buttonSmall.copyWith(
            color: AppColors.darkTextPrimary,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(
              AppSpacing.radiusMedium,
            ),
          ),
        ),
      ),

      navigationBarTheme: NavigationBarThemeData(
        height: 72,
        elevation: 0,
        backgroundColor: AppColors.darkSurface,
        surfaceTintColor: Colors.transparent,
        indicatorColor:
        AppColors.primary.withValues(alpha: 0.25),
        labelTextStyle: WidgetStateProperty.resolveWith(
              (states) {
            final isSelected = states.contains(
              WidgetState.selected,
            );

            return AppTextStyles.labelSmall.copyWith(
              color: isSelected
                  ? AppColors.sciencePurple
                  : AppColors.darkTextSecondary,
              fontWeight: isSelected
                  ? FontWeight.w700
                  : FontWeight.w500,
            );
          },
        ),
        iconTheme: WidgetStateProperty.resolveWith(
              (states) {
            final isSelected = states.contains(
              WidgetState.selected,
            );

            return IconThemeData(
              size: isSelected ? 25 : 23,
              color: isSelected
                  ? AppColors.sciencePurple
                  : AppColors.darkTextSecondary,
            );
          },
        ),
      ),

      chipTheme: ChipThemeData(
        backgroundColor: AppColors.darkSurfaceSoft,
        selectedColor:
        AppColors.primary.withValues(alpha: 0.24),
        side: const BorderSide(
          color: AppColors.darkBorder,
        ),
        labelStyle: AppTextStyles.labelMedium.copyWith(
          color: AppColors.darkTextSecondary,
        ),
        secondaryLabelStyle:
        AppTextStyles.labelMedium.copyWith(
          color: AppColors.sciencePurple,
          fontWeight: FontWeight.w700,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),

      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.darkSurface,
        surfaceTintColor: Colors.transparent,
        titleTextStyle:
        AppTextStyles.headingMedium.copyWith(
          color: AppColors.darkTextPrimary,
        ),
        contentTextStyle:
        AppTextStyles.bodyMedium.copyWith(
          color: AppColors.darkTextSecondary,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
        ),
      ),

      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.darkSurface,
        modalBackgroundColor: AppColors.darkSurface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(30),
          ),
        ),
      ),

      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.darkSurfaceMuted,
        contentTextStyle: AppTextStyles.bodyMedium.copyWith(
          color: AppColors.darkTextPrimary,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
      ),

      dividerTheme: const DividerThemeData(
        color: AppColors.darkDivider,
        thickness: 1,
      ),

      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
              (states) {
            return states.contains(WidgetState.selected)
                ? Colors.white
                : AppColors.darkTextMuted;
          },
        ),
        trackColor: WidgetStateProperty.resolveWith(
              (states) {
            return states.contains(WidgetState.selected)
                ? AppColors.primary
                : AppColors.darkSurfaceMuted;
          },
        ),
      ),

      progressIndicatorTheme:
      const ProgressIndicatorThemeData(
        color: AppColors.sciencePurple,
        linearTrackColor: AppColors.darkSurfaceMuted,
        circularTrackColor: AppColors.darkSurfaceMuted,
      ),

      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android:
          PredictiveBackPageTransitionsBuilder(),
          TargetPlatform.iOS:
          CupertinoPageTransitionsBuilder(),
        },
      ),
    );
  }

  static InputDecorationTheme _inputDecorationTheme({
    required Color fillColor,
    required Color borderColor,
    required Color hintColor,
    required Color textColor,
  }) {
    OutlineInputBorder border(
        Color color, {
          double width = 1,
        }) {
      return OutlineInputBorder(
        borderRadius: BorderRadius.circular(
          AppSpacing.radiusLarge,
        ),
        borderSide: BorderSide(
          color: color,
          width: width,
        ),
      );
    }

    return InputDecorationTheme(
      filled: true,
      fillColor: fillColor,
      hintStyle: AppTextStyles.bodyMedium.copyWith(
        color: hintColor,
      ),
      labelStyle: AppTextStyles.bodyMedium.copyWith(
        color: hintColor,
      ),
      floatingLabelStyle:
      AppTextStyles.labelMedium.copyWith(
        color: AppColors.primary,
      ),
      prefixIconColor: hintColor,
      suffixIconColor: hintColor,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 18,
        vertical: 17,
      ),
      border: border(borderColor),
      enabledBorder: border(borderColor),
      focusedBorder: border(
        AppColors.primary,
        width: 1.6,
      ),
      errorBorder: border(
        AppColors.error,
      ),
      focusedErrorBorder: border(
        AppColors.error,
        width: 1.6,
      ),
    );
  }

  static TextTheme get _lightTextTheme {
    return const TextTheme(
      displayLarge: AppTextStyles.displayLarge,
      displayMedium: AppTextStyles.displayMedium,
      headlineLarge: AppTextStyles.headingLarge,
      headlineMedium: AppTextStyles.headingMedium,
      headlineSmall: AppTextStyles.headingSmall,
      titleLarge: AppTextStyles.headingMedium,
      titleMedium: AppTextStyles.headingSmall,
      bodyLarge: AppTextStyles.bodyLarge,
      bodyMedium: AppTextStyles.bodyMedium,
      bodySmall: AppTextStyles.bodySmall,
      labelLarge: AppTextStyles.labelLarge,
      labelMedium: AppTextStyles.labelMedium,
      labelSmall: AppTextStyles.labelSmall,
    );
  }

  static TextTheme get _darkTextTheme {
    return TextTheme(
      displayLarge:
      AppTextStyles.displayLarge.copyWith(
        color: AppColors.darkTextPrimary,
      ),
      displayMedium:
      AppTextStyles.displayMedium.copyWith(
        color: AppColors.darkTextPrimary,
      ),
      headlineLarge:
      AppTextStyles.headingLarge.copyWith(
        color: AppColors.darkTextPrimary,
      ),
      headlineMedium:
      AppTextStyles.headingMedium.copyWith(
        color: AppColors.darkTextPrimary,
      ),
      headlineSmall:
      AppTextStyles.headingSmall.copyWith(
        color: AppColors.darkTextPrimary,
      ),
      titleLarge:
      AppTextStyles.headingMedium.copyWith(
        color: AppColors.darkTextPrimary,
      ),
      titleMedium:
      AppTextStyles.headingSmall.copyWith(
        color: AppColors.darkTextPrimary,
      ),
      bodyLarge: AppTextStyles.bodyLarge.copyWith(
        color: AppColors.darkTextPrimary,
      ),
      bodyMedium:
      AppTextStyles.bodyMedium.copyWith(
        color: AppColors.darkTextSecondary,
      ),
      bodySmall: AppTextStyles.bodySmall.copyWith(
        color: AppColors.darkTextSecondary,
      ),
      labelLarge:
      AppTextStyles.labelLarge.copyWith(
        color: AppColors.darkTextSecondary,
      ),
      labelMedium:
      AppTextStyles.labelMedium.copyWith(
        color: AppColors.darkTextSecondary,
      ),
      labelSmall:
      AppTextStyles.labelSmall.copyWith(
        color: AppColors.darkTextMuted,
      ),
    );
  }
}