import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

abstract final class AppTheme {
  static const _displayFont = 'Barlow Condensed';

  static final ThemeData light = _build(
    ColorScheme.fromSeed(
      seedColor: AppColors.plateBlue,
      primary: AppColors.plateBlue,
      onPrimary: AppColors.white,
      surface: AppColors.chalk,
      onSurface: AppColors.rubber,
      onSurfaceVariant: AppColors.steel,
      surfaceContainer: AppColors.white,
    ),
  );

  static final ThemeData dark = _build(
    ColorScheme.fromSeed(
      seedColor: AppColors.plateBlue,
      brightness: Brightness.dark,
      primary: AppColors.plateBlueBright,
      onPrimary: AppColors.rubber,
      surface: AppColors.rubber,
      onSurface: AppColors.chalk,
      onSurfaceVariant: AppColors.steelBright,
      surfaceContainer: AppColors.rubberRaised,
    ),
  );

  static ThemeData _build(ColorScheme colors) {
    final base = ThemeData(colorScheme: colors);
    final text = base.textTheme;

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
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: colors.surfaceContainer,
        indicatorColor: AppColors.plateYellow,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? AppColors.rubber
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
