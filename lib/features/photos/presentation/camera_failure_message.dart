import 'package:material_ui/material_ui.dart';

import '../data/photo_camera.dart';

/// Takes the place of the camera and tells how to get it back.
class CameraFailureMessage extends StatelessWidget {
  const CameraFailureMessage(
    this.failure, {
    super.key,
    required this.onRetry,
    required this.onOpenSettings,
  });

  final CameraFailure failure;
  final VoidCallback onRetry;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (title, message, action, onPressed) = switch (failure) {
      CameraFailure.denied => (
        'Falta el permiso de la cámara',
        'Actívalo en los ajustes del teléfono, en "Permisos".',
        'Abrir ajustes',
        onOpenSettings,
      ),
      CameraFailure.unavailable => (
        'No se pudo usar la cámara',
        'Cierra las otras apps que la estén usando.',
        'Reintentar',
        onRetry,
      ),
    };
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        spacing: 12,
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineSmall,
          ),
          Text(
            message,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge,
          ),
          const SizedBox(height: 4),
          FilledButton(onPressed: onPressed, child: Text(action)),
        ],
      ),
    );
  }
}
