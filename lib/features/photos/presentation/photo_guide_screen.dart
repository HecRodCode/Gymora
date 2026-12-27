import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../domain/progress_photo.dart';
import 'photo_frame.dart';
import 'photo_text.dart';

/// Where to leave the phone and how to stand, before opening the camera.
class PhotoGuideScreen extends StatelessWidget {
  const PhotoGuideScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Cómo tomarlas')),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                children: [
                  const _Setup(),
                  const SizedBox(height: 20),
                  const _Step(
                    Icons.phone_android,
                    'Apoya el teléfono a la altura de tu cintura.',
                  ),
                  const _Step(
                    Icons.straighten,
                    'Aléjate hasta verte de la cabeza a los pies.',
                  ),
                  const _Step(
                    Icons.light_mode_outlined,
                    'Cada mes, el mismo lugar y la misma luz.',
                  ),
                  const _Step(
                    Icons.volume_up_outlined,
                    'Sube el volumen: un pitido te avisa de cada foto.',
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Son 3 seguidas, sin tocar el teléfono',
                    style: theme.textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 12),
                  PoseRow(builder: PoseFigure.new),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
              child: Column(
                spacing: 12,
                children: [
                  Text(
                    'Gymora usa la cámara solo para estas fotos. Solo tú las '
                    'ves y no salen en tu galería.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  FilledButton(
                    onPressed: () => context.go(AppRoutes.takePhotos),
                    child: const Text('Abrir la cámara'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step(this.icon, this.text);

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      spacing: 16,
      children: [
        Icon(icon),
        Expanded(
          child: Text(text, style: Theme.of(context).textTheme.bodyLarge),
        ),
      ],
    ),
  );
}

/// The phone at one side and the person at the other.
class _Setup extends StatelessWidget {
  const _Setup();

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'El teléfono a 2 metros de ti, a la altura de tu cintura',
    excludeSemantics: true,
    child: AspectRatio(
      aspectRatio: 4 / 3,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: ColoredBox(
          color: AppColors.stage,
          child: Stack(
            children: [
              Positioned(
                right: 0,
                top: 0,
                bottom: 0,
                child: AspectRatio(
                  aspectRatio: PhotoFrame.aspectRatio,
                  child: Transform.flip(
                    flipX: true,
                    child: Image.asset(PhotoPose.side.figure),
                  ),
                ),
              ),
              const Positioned.fill(
                child: CustomPaint(painter: _PhonePainter()),
              ),
              const Align(
                alignment: Alignment(-0.12, 0.62),
                child: Text(
                  '2 metros',
                  textScaler: TextScaler.noScaling,
                  style: TextStyle(
                    color: AppColors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// The phone on a table, what it sees and how far it is.
class _PhonePainter extends CustomPainter {
  const _PhonePainter();

  @override
  void paint(Canvas canvas, Size size) {
    Offset at(double x, double y) => Offset(x * size.width, y * size.height);
    final unit = size.height / 100;
    final line = Paint()
      ..color = AppColors.plumBright
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = unit;

    // What the camera sees: from the head to the feet.
    canvas.drawPath(
      Path()
        ..addPolygon([at(0.15, 0.46), at(0.88, 0.06), at(0.88, 0.94)], true),
      Paint()..color = AppColors.yellow.withValues(alpha: 0.12),
    );
    // The table.
    canvas
      ..drawLine(at(0.05, 0.56), at(0.22, 0.56), line)
      ..drawLine(at(0.08, 0.56), at(0.08, 0.895), line)
      ..drawLine(at(0.19, 0.56), at(0.19, 0.895), line);
    final phone = Rect.fromLTRB(
      at(0.125, 0).dx,
      at(0, 0.38).dy,
      at(0.15, 0).dx,
      at(0, 0.552).dy,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(phone, Radius.circular(unit)),
      Paint()..color = AppColors.yellow,
    );
    // The distance.
    final (from, to) = (at(0.24, 0.895), at(0.7, 0.895));
    canvas.drawLine(from, to, line..color = AppColors.yellow);
    for (final (end, side) in [(from, 1.0), (to, -1.0)]) {
      for (final up in [-1.0, 1.0]) {
        canvas.drawLine(
          end,
          end + Offset(side * 3 * unit, up * 2 * unit),
          line,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_PhonePainter oldDelegate) => false;
}
