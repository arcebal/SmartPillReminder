import 'package:flutter/material.dart';

abstract final class PillBoxColors {
  static const background = Color(0xFFF4F7FA);
  static const surface = Color(0xFFFFFFFF);
  static const raised = Color(0xFFE8EFF5);
  static const silver = Color(0xFF27445F);
  static const muted = Color(0xFF52697D);
  static const yellow = Color(0xFF926A12);
  static const goldTint = Color(0xFFF5E7BE);
  static const navy = Color(0xFF244A6B);
  static const outline = Color(0xFFBCCAD6);
  static const disabled = Color(0xFFDCE5EC);
  static const disabledText = Color(0xFF657A8D);

  static Color stateBackground(String state) => switch (state) {
        'alert' => const Color(0xFFFCE8E6),
        'opened' => const Color(0xFFFFF3D8),
        'taken' => const Color(0xFFE5F2E9),
        'missed' => const Color(0xFFF9DEDE),
        _ => const Color(0xFFE9EFF4),
      };

  static Color stateForeground(String state) => switch (state) {
        'alert' => const Color(0xFF9E3732),
        'opened' => const Color(0xFF755000),
        'taken' => const Color(0xFF276A43),
        'missed' => const Color(0xFF9B2525),
        _ => silver,
      };

  static Color stateAccent(String state) => switch (state) {
        'alert' => const Color(0xFFB8443D),
        'opened' => const Color(0xFFB17B13),
        'taken' => const Color(0xFF348655),
        'missed' => const Color(0xFFC23A35),
        _ => muted,
      };
}

class PillBoxTheme {
  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: PillBoxColors.navy,
      brightness: Brightness.light,
      surface: PillBoxColors.surface,
    ).copyWith(
      primary: PillBoxColors.navy,
      onPrimary: Colors.white,
      secondary: PillBoxColors.yellow,
      onSecondary: PillBoxColors.navy,
      surface: PillBoxColors.surface,
      onSurface: PillBoxColors.silver,
      surfaceContainerHighest: PillBoxColors.raised,
      error: PillBoxColors.stateAccent('alert'),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: scheme,
      scaffoldBackgroundColor: PillBoxColors.background,
      appBarTheme: const AppBarTheme(
        backgroundColor: PillBoxColors.background,
        foregroundColor: PillBoxColors.navy,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: PillBoxColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: PillBoxColors.surface,
        labelStyle: const TextStyle(color: PillBoxColors.muted),
        hintStyle: const TextStyle(color: PillBoxColors.muted),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: PillBoxColors.outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: PillBoxColors.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: PillBoxColors.navy, width: 1.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size.fromHeight(48)),
          shape: WidgetStatePropertyAll(
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
          backgroundColor: WidgetStateProperty.resolveWith((states) =>
              states.contains(WidgetState.disabled)
                  ? PillBoxColors.disabled
                  : PillBoxColors.navy),
          foregroundColor: WidgetStateProperty.resolveWith((states) =>
              states.contains(WidgetState.disabled)
                  ? PillBoxColors.disabledText
                  : Colors.white),
          textStyle: const WidgetStatePropertyAll(
              TextStyle(fontWeight: FontWeight.w600)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size.fromHeight(48)),
          shape: WidgetStatePropertyAll(
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
          foregroundColor: WidgetStateProperty.resolveWith((states) =>
              states.contains(WidgetState.disabled)
                  ? PillBoxColors.disabledText
                  : PillBoxColors.navy),
          side: WidgetStateProperty.resolveWith((states) => BorderSide(
              color: states.contains(WidgetState.disabled)
                  ? PillBoxColors.disabled
                  : PillBoxColors.outline)),
          textStyle: const WidgetStatePropertyAll(
              TextStyle(fontWeight: FontWeight.w600)),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected)
                ? PillBoxColors.navy
                : PillBoxColors.muted),
        trackColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected)
                ? PillBoxColors.goldTint
                : PillBoxColors.raised),
        trackOutlineColor: const WidgetStatePropertyAll(PillBoxColors.outline),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 76,
        backgroundColor: PillBoxColors.surface,
        indicatorColor: PillBoxColors.goldTint,
        labelTextStyle: WidgetStateProperty.resolveWith((states) => TextStyle(
              color: states.contains(WidgetState.selected)
                  ? PillBoxColors.navy
                  : PillBoxColors.muted,
              fontSize: 12,
              fontWeight: states.contains(WidgetState.selected)
                  ? FontWeight.w600
                  : FontWeight.w500,
            )),
        iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
              color: PillBoxColors.navy,
            )),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          foregroundColor: WidgetStateProperty.resolveWith((states) =>
              states.contains(WidgetState.selected)
                  ? PillBoxColors.navy
                  : PillBoxColors.silver),
          backgroundColor: WidgetStateProperty.resolveWith((states) =>
              states.contains(WidgetState.selected)
                  ? PillBoxColors.goldTint
                  : PillBoxColors.surface),
          side: const WidgetStatePropertyAll(
              BorderSide(color: PillBoxColors.outline)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: PillBoxColors.navy,
        contentTextStyle: const TextStyle(color: Colors.white),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      progressIndicatorTheme:
          const ProgressIndicatorThemeData(color: PillBoxColors.navy),
    );
  }
}
