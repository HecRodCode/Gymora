import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

class DoneMark extends StatelessWidget {
  const DoneMark({super.key});

  static const size = 32.0;

  @override
  Widget build(BuildContext context) => const DecoratedBox(
    decoration: BoxDecoration(color: AppColors.yellow, shape: BoxShape.circle),
    child: SizedBox.square(
      dimension: size,
      child: Icon(Icons.check, size: 20, color: AppColors.ink),
    ),
  );
}
