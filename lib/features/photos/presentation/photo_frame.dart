import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../domain/progress_photo.dart';
import 'photo_providers.dart';
import 'photo_text.dart';

/// The shape of a camera picture held upright.
class PhotoFrame extends StatelessWidget {
  const PhotoFrame({super.key, required this.child});

  static const aspectRatio = 9 / 16;

  final Widget child;

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: aspectRatio,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: ColoredBox(color: AppColors.stage, child: child),
    ),
  );
}

/// A picture that fills its space. Decodes it at the size it is shown.
class Picture extends StatelessWidget {
  const Picture(this.file, {super.key, this.fit = BoxFit.cover});

  final File file;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => Image.file(
      file,
      width: constraints.maxWidth,
      height: constraints.maxHeight,
      fit: fit,
      cacheWidth:
          (constraints.maxWidth * MediaQuery.devicePixelRatioOf(context))
              .round(),
      excludeFromSemantics: true,
      errorBuilder: (context, _, _) => const Center(
        child: Icon(
          Icons.image_not_supported_outlined,
          color: AppColors.plumBright,
        ),
      ),
    ),
  );
}

/// A saved photo.
class PhotoImage extends ConsumerWidget {
  const PhotoImage(this.photo, {super.key, this.fit = BoxFit.cover});

  final ProgressPhoto photo;
  final BoxFit fit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final file = ref.watch(photoRepositoryProvider)?.fileOf(photo);
    return Semantics(
      image: true,
      label: 'Foto ${photo.pose.title.toLowerCase()}, ${photoDay(photo.day)}',
      child: file == null ? null : Picture(file, fit: fit),
    );
  }
}

/// How to stand for a photo.
class PoseFigure extends StatelessWidget {
  const PoseFigure(this.pose, {super.key});

  final PhotoPose pose;

  @override
  Widget build(BuildContext context) =>
      Image.asset(pose.figure, fit: BoxFit.cover, excludeFromSemantics: true);
}

/// The three poses side by side, each one with its name.
class PoseRow extends StatelessWidget {
  const PoseRow({super.key, required this.builder});

  final Widget Function(PhotoPose pose) builder;

  @override
  Widget build(BuildContext context) => Row(
    spacing: 8,
    children: [
      for (final pose in PhotoPose.values)
        Expanded(
          child: Column(
            spacing: 6,
            children: [
              PhotoFrame(child: builder(pose)),
              Text(pose.label, style: Theme.of(context).textTheme.bodyMedium),
            ],
          ),
        ),
    ],
  );
}
