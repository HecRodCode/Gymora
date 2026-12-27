import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/day.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/sync/sync_providers.dart';
import '../../../core/widgets/empty_state.dart';
import '../domain/progress_photo.dart';
import 'photo_frame.dart';
import 'photo_month_row.dart';
import 'photo_providers.dart';
import 'photo_text.dart';

/// The photos of the body, month by month.
class PhotosSection extends ConsumerWidget {
  const PhotosSection({super.key, required this.today});

  final DateTime today;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // On a new phone they may still be on their way.
    final isLoading = ref.watch(syncProvider) == SyncStatus.loading;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: switch (ref.watch(photoMonthsProvider)) {
        AsyncValue(value: final months?) when months.isNotEmpty => _months(
          context,
          months,
        ),
        AsyncValue(hasValue: true) when !isLoading => [
          const EmptyState(
            title: 'Tus fotos',
            message: 'Tómate estas 3 cada mes y aquí verás cómo cambias.',
          ),
          const SizedBox(height: 20),
          PoseRow(builder: PoseFigure.new),
          const SizedBox(height: 20),
          FilledButton.icon(
            // The first time it is explained before opening the camera.
            onPressed: () => context.go(AppRoutes.photoGuide),
            icon: const Icon(Icons.photo_camera_outlined),
            label: const Text('Tomar fotos'),
          ),
        ],
        AsyncValue(hasError: true) => const [
          EmptyState(
            title: 'No se pudieron abrir tus fotos',
            message: 'Cierra la app y ábrela otra vez.',
          ),
        ],
        _ => const [
          Padding(
            padding: EdgeInsets.all(40),
            child: Center(child: CircularProgressIndicator()),
          ),
        ],
      },
    );
  }

  List<Widget> _months(BuildContext context, List<PhotoMonth> months) {
    final theme = Theme.of(context);
    final thisMonth = today.startOfMonth;
    final hasSome = months.first.month == thisMonth;
    final current = hasSome ? months.first : PhotoMonth(thisMonth, const {});
    final missing = current.missing.length;
    final next = nextPhotoDay(
      months.first.photos.values
          .map((photo) => photo.day)
          .reduce((a, b) => a.isAfter(b) ? a : b),
    );
    final canCompare = PhotoPose.values.any(
      (pose) =>
          months.where((month) => month.photos.containsKey(pose)).length > 1,
    );

    return [
      PhotoMonthRow(current),
      const SizedBox(height: 16),
      if (missing > 0) ...[
        FilledButton.icon(
          onPressed: () => context.go(AppRoutes.takePhotos),
          icon: const Icon(Icons.photo_camera_outlined),
          label: Text(switch (missing) {
            1 => 'Tomar la que falta',
            2 => 'Tomar las que faltan',
            _ => 'Tomar fotos',
          }),
        ),
        TextButton(
          onPressed: () => context.go(AppRoutes.photoGuide),
          child: const Text('Cómo tomarlas'),
        ),
      ],
      if ((missing == 0 || !hasSome) && next.isAfter(today))
        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Text(
            'Las próximas te tocan el ${photoDay(next)}.',
            textAlign: missing == 0 ? TextAlign.start : TextAlign.center,
            style: theme.textTheme.bodyLarge,
          ),
        ),
      if (canCompare)
        OutlinedButton.icon(
          onPressed: () => context.go(AppRoutes.comparePhotos),
          icon: const Icon(Icons.compare_outlined),
          label: const Text('Comparar meses'),
        ),
      for (final month in months.skip(hasSome ? 1 : 0)) ...[
        const SizedBox(height: 28),
        PhotoMonthRow(month),
      ],
    ];
  }
}
