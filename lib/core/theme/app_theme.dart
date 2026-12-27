import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

abstract final class AppTheme {
  static const _displayFont = 'Barlow Condensed';
  static const _buttonSize = Size.fromHeight(52);
  static final _inputBorder = OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
  );
  static final _buttonShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(12),
  );

  static final ThemeData light = _build(
    accent: AppColors.berry,
    colors: ColorScheme.fromSeed(
      seedColor: AppColors.berry,
      primary: AppColors.berry,
      onPrimary: AppColors.white,
      secondary: AppColors.yellow,
      onSecondary: AppColors.ink,
      surface: AppColors.mist,
      onSurface: AppColors.ink,
      onSurfaceVariant: AppColors.plum,
      surfaceContainer: AppColors.white,
    ),
  );

  static final ThemeData dark = _build(
    accent: AppColors.yellow,
    colors: ColorScheme.fromSeed(
      seedColor: AppColors.berry,
      brightness: Brightness.dark,
      primary: AppColors.berryVivid,
      onPrimary: AppColors.white,
      secondary: AppColors.yellow,
      onSecondary: AppColors.ink,
      surface: AppColors.night,
      onSurface: AppColors.mist,
      onSurfaceVariant: AppColors.plumBright,
      surfaceContainer: AppColors.nightRaised,
    ),
  );

  /// [accent] is the brand color that is readable as text on the background.
  static ThemeData _build({
    required ColorScheme colors,
    required Color accent,
  }) {
    final base = ThemeData(colorScheme: colors);
    final soft = colors.onSurface.withValues(alpha: 0.06);
    final text = base.textTheme;
    final buttonText = text.labelLarge?.copyWith(
      fontSize: 16,
      fontWeight: FontWeight.w600,
    );

    return base.copyWith(
      textTheme: text.copyWith(
        headlineLarge: text.headlineLarge?.copyWith(
          fontFamily: _displayFont,
          fontSize: 40,
          fontWeight: FontWeight.w700,
          height: 1.05,
        ),
        headlineSmall: text.headlineSmall?.copyWith(
          fontFamily: _displayFont,
          fontSize: 26,
          fontWeight: FontWeight.w600,
          height: 1.15,
        ),
        bodyLarge: text.bodyLarge?.copyWith(height: 1.45, letterSpacing: 0.15),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: _buttonSize,
          shape: _buttonShape,
          textStyle: buttonText,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: _buttonSize,
          shape: _buttonShape,
          textStyle: buttonText,
          foregroundColor: colors.onSurface,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: accent),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: accent,
        selectionHandleColor: accent,
        selectionColor: accent.withValues(alpha: 0.3),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: colors.surfaceContainer,
        border: _inputBorder,
        focusedBorder: _inputBorder.copyWith(
          borderSide: BorderSide(color: accent, width: 2),
        ),
        floatingLabelStyle: WidgetStateTextStyle.resolveWith(
          (states) => TextStyle(
            color: states.contains(WidgetState.focused)
                ? accent
                : colors.onSurfaceVariant,
          ),
        ),
      ),
      appBarTheme: AppBarThemeData(
        backgroundColor: colors.surface,
        scrolledUnderElevation: 0,
      ),
      chipTheme: ChipThemeData(
        selectedColor: AppColors.yellow,
        showCheckmark: false,
        side: WidgetStateBorderSide.resolveWith(
          (states) => BorderSide(
            color: states.contains(WidgetState.selected)
                ? AppColors.yellow
                : colors.outlineVariant,
          ),
        ),
        labelStyle: text.labelLarge?.copyWith(
          color: WidgetStateColor.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? AppColors.ink
                : colors.onSurface,
          ),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          minimumSize: const Size.fromHeight(44),
          foregroundColor: colors.onSurface,
          selectedForegroundColor: AppColors.ink,
          selectedBackgroundColor: AppColors.yellow,
          side: BorderSide(color: colors.outlineVariant),
          textStyle: buttonText,
        ),
      ),
      dialogTheme: DialogThemeData(backgroundColor: colors.surfaceContainer),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: colors.surfaceContainer,
      ),
      timePickerTheme: TimePickerThemeData(
        backgroundColor: colors.surfaceContainer,
        dialBackgroundColor: soft,
        hourMinuteColor: WidgetStateColor.resolveWith(
          (states) =>
              states.contains(WidgetState.selected) ? colors.primary : soft,
        ),
        hourMinuteTextColor: WidgetStateColor.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? colors.onPrimary
              : colors.onSurface,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colors.surfaceContainer,
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 72,
        elevation: 0,
        // The floating bar paints the background.
        backgroundColor: Colors.transparent,
        indicatorColor: AppColors.yellow,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? AppColors.ink
                : colors.onSurfaceVariant,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return text.labelMedium?.copyWith(
            color: selected ? colors.onSurface : colors.onSurfaceVariant,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          );
        }),
      ),
    );
  }
}
