import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

abstract final class AppTheme {
  static const _displayFont = 'Barlow Condensed';
  static const _buttonSize = Size.fromHeight(52);
  static final _inputBorder = OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide.none,
  );
  static final _buttonShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(12),
  );

  static final ThemeData light = _build(
    accent: AppColors.berry,
    colors: ColorScheme.fromSeed(
      seedColor: AppColors.berry,
      // Grays without a tint.
      dynamicSchemeVariant: DynamicSchemeVariant.monochrome,
      primary: AppColors.berry,
      onPrimary: AppColors.white,
      secondary: AppColors.yellow,
      onSecondary: AppColors.ink,
      surface: AppColors.white,
      onSurface: AppColors.ink,
      onSurfaceVariant: AppColors.lightMuted,
      surfaceContainer: AppColors.lightCard,
      surfaceContainerHigh: AppColors.white,
      outline: AppColors.lightChart,
      outlineVariant: AppColors.lightLine,
    ),
  );

  static final ThemeData dark = _build(
    accent: AppColors.yellow,
    colors: ColorScheme.fromSeed(
      seedColor: AppColors.berry,
      brightness: Brightness.dark,
      dynamicSchemeVariant: DynamicSchemeVariant.monochrome,
      primary: AppColors.berryVivid,
      onPrimary: AppColors.white,
      secondary: AppColors.yellow,
      onSecondary: AppColors.ink,
      surface: AppColors.black,
      onSurface: AppColors.lightCard,
      onSurfaceVariant: AppColors.darkMuted,
      surfaceContainer: AppColors.darkCard,
      surfaceContainerHigh: AppColors.darkRaised,
      outline: AppColors.darkChart,
      outlineVariant: AppColors.darkLine,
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
        headlineMedium: text.headlineMedium?.copyWith(
          fontFamily: _displayFont,
          fontSize: 34,
          fontWeight: FontWeight.w700,
          height: 1.1,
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
          side: BorderSide(color: colors.outlineVariant),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: colors.onSurface),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: accent,
        selectionHandleColor: accent,
        selectionColor: accent.withValues(alpha: 0.3),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: soft,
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
        backgroundColor: soft,
        selectedColor: colors.onSurface,
        showCheckmark: false,
        side: BorderSide.none,
        shape: const StadiumBorder(),
        labelStyle: text.labelLarge?.copyWith(
          color: WidgetStateColor.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? colors.surface
                : colors.onSurface,
          ),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          minimumSize: const Size.fromHeight(44),
          backgroundColor: soft,
          foregroundColor: colors.onSurface,
          selectedForegroundColor: colors.surface,
          selectedBackgroundColor: colors.onSurface,
          side: BorderSide.none,
          textStyle: buttonText,
        ),
      ),
      // The check mark already stands out.
      listTileTheme: ListTileThemeData(selectedColor: colors.onSurface),
      dialogTheme: DialogThemeData(
        backgroundColor: colors.surfaceContainerHigh,
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: colors.surfaceContainerHigh,
      ),
      timePickerTheme: TimePickerThemeData(
        backgroundColor: colors.surfaceContainerHigh,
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
        backgroundColor: colors.surfaceContainerHigh,
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 60,
        // Each tab already has its name as a title. Holding an icon shows it, and
        // screen readers say it.
        labelBehavior: NavigationDestinationLabelBehavior.alwaysHide,
        elevation: 0,
        // The floating bar paints the background.
        backgroundColor: Colors.transparent,
        indicatorColor: Colors.transparent,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? accent
                : colors.onSurface,
          ),
        ),
      ),
    );
  }
}
