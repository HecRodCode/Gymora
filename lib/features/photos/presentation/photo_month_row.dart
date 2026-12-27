import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_routes.dart';
import '../../calendar/presentation/day_text.dart';
import '../domain/progress_photo.dart';
import 'photo_frame.dart';
import 'photo_text.dart';

/// The photos of a month. The figure takes the place of the missing ones.
class PhotoMonthRow extends StatelessWidget {
  const PhotoMonthRow(this.month, {super.key});

  final PhotoMonth month;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final PhotoMonth(month: day, :photos) = month;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(monthTitle(day), style: theme.textTheme.headlineSmall),
        if (photos.isNotEmpty)
          Text(
            photoDays(photos.values),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        const SizedBox(height: 12),
        PoseRow(
          builder: (pose) => switch (photos[pose]) {
            final photo? => MergeSemantics(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  PhotoImage(photo),
                  Material(
                    type: MaterialType.transparency,
                    child: InkWell(
                      onTap: () => context.go(AppRoutes.photoFor(photo.id)),
                    ),
                  ),
                ],
              ),
            ),
            null => Semantics(
              label: 'Falta la foto ${pose.title.toLowerCase()}',
              child: Opacity(opacity: 0.3, child: PoseFigure(pose)),
            ),
          },
        ),
      ],
    );
  }
}
