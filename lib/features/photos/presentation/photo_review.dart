import 'package:material_ui/material_ui.dart';

import '../data/photo_repository.dart';
import '../domain/progress_photo.dart';
import 'photo_frame.dart';
import 'photo_text.dart';

/// The photos just taken, to save them or take one again.
class PhotoReview extends StatelessWidget {
  const PhotoReview({
    super.key,
    required this.photos,
    required this.onRetake,
    required this.onSave,
    required this.onClose,
  });

  final List<TakenPhoto> photos;
  final ValueChanged<PhotoPose> onRetake;

  /// Null while it saves them.
  final VoidCallback? onSave;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isOne = photos.length == 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: IconButton(
              tooltip: 'Cerrar',
              onPressed: onClose,
              icon: const Icon(Icons.close),
            ),
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            children: [
              Text(
                isOne ? '¿Quedó bien?' : '¿Quedaron bien?',
                style: theme.textTheme.headlineLarge,
              ),
              const SizedBox(height: 4),
              Text(
                isOne ? 'Tócala para repetirla.' : 'Toca una para repetirla.',
                style: theme.textTheme.bodyLarge,
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 8,
                children: [
                  for (final photo in photos)
                    Flexible(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 220),
                        child: _Photo(photo, onTap: () => onRetake(photo.pose)),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          child: FilledButton(onPressed: onSave, child: const Text('Guardar')),
        ),
      ],
    );
  }
}

class _Photo extends StatelessWidget {
  const _Photo(this.photo, {required this.onTap});

  final TakenPhoto photo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Repetir la foto ${photo.pose.title.toLowerCase()}',
    excludeSemantics: true,
    onTap: onTap,
    child: GestureDetector(
      onTap: onTap,
      child: Column(
        spacing: 6,
        children: [
          PhotoFrame(child: Picture(photo.file)),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 4,
            children: [
              const Icon(Icons.replay, size: 16),
              Flexible(child: Text(photo.pose.label)),
            ],
          ),
        ],
      ),
    ),
  );
}
