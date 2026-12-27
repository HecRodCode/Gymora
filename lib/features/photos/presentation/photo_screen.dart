import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/day.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../core/widgets/empty_state.dart';
import '../domain/progress_photo.dart';
import 'photo_frame.dart';
import 'photo_providers.dart';
import 'photo_text.dart';

/// A photo and the day it was taken.
class PhotoScreen extends ConsumerWidget {
  const PhotoScreen({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final months = ref.watch(photoMonthsProvider);
    final photo = months.value
        ?.expand((month) => month.photos.values)
        .where((photo) => photo.id == id)
        .firstOrNull;

    return Scaffold(
      appBar: AppBar(
        title: Text(photo?.pose.title ?? ''),
        actions: [
          if (photo != null)
            IconButton(
              tooltip: 'Borrar',
              onPressed: () => _delete(context, ref, photo),
              icon: const Icon(Icons.delete_outline),
            ),
        ],
      ),
      body: SafeArea(
        child: switch (photo) {
          final photo? => _photo(context, photo),
          null when months.isLoading => const Center(
            child: CircularProgressIndicator(),
          ),
          null => const Padding(
            padding: EdgeInsets.all(20),
            child: EmptyState(
              title: 'Esta foto ya no está',
              message: 'Se borró o tomaste otra ese mes.',
            ),
          ),
        },
      ),
    );
  }

  Widget _photo(BuildContext context, ProgressPhoto photo) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
    child: Column(
      spacing: 16,
      children: [
        Expanded(
          child: InteractiveViewer(
            maxScale: 4,
            child: Center(child: PhotoFrame(child: PhotoImage(photo))),
          ),
        ),
        Text(
          photoFullDay(photo.day),
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyLarge,
        ),
        // The date is always the real one, so other months cannot change.
        if (photo.day.startOfMonth == DateTime.now().startOfMonth)
          OutlinedButton.icon(
            onPressed: () => context.go(AppRoutes.retakePhoto(photo.pose.name)),
            icon: const Icon(Icons.replay),
            label: const Text('Repetir'),
          ),
      ],
    ),
  );

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    ProgressPhoto photo,
  ) async {
    final deletes = await confirm(
      context,
      title: '¿Borrar esta foto?',
      message: 'También se borra de la nube y no se puede recuperar.',
      action: 'Borrar',
      cancel: 'Cancelar',
    );
    if (!deletes || !context.mounted) return;
    context.pop();
    await ref.read(photoRepositoryProvider)?.delete(photo);
  }
}
