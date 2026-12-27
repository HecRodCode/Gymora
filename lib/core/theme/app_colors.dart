import 'dart:ui' show Color;

/// Brand palette: the berry in the name and the yellow of its leaves, over pure
/// white or pure black. Berry is for what to touch and yellow for what is done.
abstract final class AppColors {
  static const berry = Color(0xFF6A1B6E);

  /// Berry for dark mode, light enough to stand out on black.
  static const berryVivid = Color(0xFFAB4BB3);
  static const yellow = Color(0xFFF5C518);

  static const white = Color(0xFFFFFFFF);
  static const black = Color(0xFF000000);

  /// Text over white and over [yellow].
  static const ink = Color(0xFF111111);

  /// Grays of the light mode: cards, lines, charts and secondary text.
  static const lightCard = Color(0xFFF5F5F5);
  static const lightLine = Color(0xFFE2E2E2);
  static const lightChart = Color(0xFF8C8C8C);
  static const lightMuted = Color(0xFF5C5C5C);

  /// Grays of the dark mode.
  static const darkCard = Color(0xFF161616);
  static const darkRaised = Color(0xFF1E1E1E);
  static const darkLine = Color(0xFF303030);
  static const darkChart = Color(0xFF757575);
  static const darkMuted = Color(0xFFA6A6A6);

  /// Background of the exercise illustrations, the same in both modes.
  static const stage = darkCard;
}
