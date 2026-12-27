import 'dart:ui' show Color;

/// Brand palette: the berry in the name and the yellow of its leaves.
abstract final class AppColors {
  static const berry = Color(0xFF6A1B6E);

  /// Berry for dark mode, light enough to stand out on [night].
  static const berryVivid = Color(0xFFAB4BB3);
  static const yellow = Color(0xFFF5C518);

  static const white = Color(0xFFFFFFFF);
  static const mist = Color(0xFFFAF7FA);
  static const plum = Color(0xFF655A69);
  static const plumBright = Color(0xFFB8ABBD);

  /// What is not selected in a chart, on light and dark cards.
  static const plumMid = Color(0xFF978A9C);
  static const plumDeep = Color(0xFF857889);
  static const ink = Color(0xFF1A121C);
  static const night = Color(0xFF151017);
  static const nightRaised = Color(0xFF231A26);

  /// Background of the exercise illustrations, the same in both modes.
  static const stage = Color(0xFF1F1823);
}
