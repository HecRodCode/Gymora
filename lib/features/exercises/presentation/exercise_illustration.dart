import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';

/// One picture of the movement. Decodes it at the size it is shown.
class ExerciseIllustration extends StatelessWidget {
  const ExerciseIllustration({super.key, required this.path, this.size});

  final String path;

  /// Side of the square. Null fills the available width.
  final double? size;

  @override
  Widget build(BuildContext context) {
    final size = this.size;
    return ColoredBox(
      color: AppColors.stage,
      child: Image.asset(
        path,
        width: size,
        height: size,
        cacheWidth: size == null
            ? null
            : (size * MediaQuery.devicePixelRatioOf(context)).round(),
        fit: BoxFit.cover,
        excludeFromSemantics: true,
        errorBuilder: (context, _, _) => SizedBox.square(dimension: size),
      ),
    );
  }
}
