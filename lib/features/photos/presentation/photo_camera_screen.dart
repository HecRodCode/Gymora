import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/day.dart';
import '../../../core/device.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/system_bars.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../data/photo_camera.dart';
import '../data/photo_repository.dart';
import '../domain/progress_photo.dart';
import 'camera_failure_message.dart';
import 'photo_providers.dart';
import 'photo_review.dart';
import 'photo_text.dart';
import 'pose_guide.dart';

/// Takes the photos of the month one after another. The phone is far away, so
/// it is only touched to start and to save.
class PhotoCameraScreen extends ConsumerStatefulWidget {
  const PhotoCameraScreen({super.key, this.pose});

  /// The only one to take. Null for the ones that are missing this month.
  final PhotoPose? pose;

  @override
  ConsumerState<PhotoCameraScreen> createState() => _PhotoCameraScreenState();
}

class _PhotoCameraScreenState extends ConsumerState<PhotoCameraScreen> {
  static const _delays = [3, 5, 10];

  /// The last seconds that are also heard.
  static const _beeps = 3;

  final _thisMonth = DateTime.now().startOfMonth;
  late final Device _device;
  late final AppLifecycleListener _lifecycle;

  PhotoCamera? _camera;
  CameraFailure? _failure;
  Future<void> _closing = Future.value();

  /// Which time it is being opened, to ignore the ones that arrive late.
  int _opening = 0;

  // The front one, to see oneself while getting in place.
  bool _isFront = true;

  /// Enough to walk away from the phone.
  int _delay = _delays.last;

  /// Seconds left, zero while it takes the photo and null when it is stopped.
  int? _left;
  Timer? _timer;

  List<PhotoPose> _poses = const [];
  final Map<PhotoPose, TakenPhoto> _taken = {};

  /// The one that did not look good.
  PhotoPose? _retaken;
  bool _isSaving = false;

  /// Null when all were taken.
  PhotoPose? get _current =>
      _retaken ?? _poses.where((pose) => !_taken.containsKey(pose)).firstOrNull;

  @override
  void initState() {
    super.initState();
    _device = ref.read(deviceProvider)..keepScreenOn(true);
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    // Other apps can use the camera meanwhile. The permission dialog does not
    // hide the app.
    _lifecycle = AppLifecycleListener(
      onHide: () => setState(_release),
      onShow: _open,
    );
    _open();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _release();
    _device.keepScreenOn(false);
    SystemChrome.setPreferredOrientations([]);
    for (final photo in _taken.values) {
      _discard(photo.file);
    }
    super.dispose();
  }

  Future<void> _open() async {
    // While choosing which ones to keep it is not needed.
    if (_taken.isNotEmpty && _current == null) return;
    final opening = ++_opening;
    setState(() => _failure = null);
    await _closing;
    try {
      final camera = await ref.read(openCameraProvider)(isFront: _isFront);
      if (mounted && opening == _opening) {
        setState(() => _camera = camera);
      } else {
        await camera.close();
      }
    } on CameraFailure catch (failure) {
      if (mounted && opening == _opening) setState(() => _failure = failure);
    }
  }

  void _release() {
    _opening++;
    _timer?.cancel();
    _left = null;
    _closing = _camera?.close() ?? _closing;
    _camera = null;
  }

  void _switchCamera() {
    setState(() {
      _release();
      _isFront = !_isFront;
    });
    _open();
  }

  void _start() {
    setState(() => _left = _delay);
    _beep();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() => _left = _left! - 1);
      if (_left == 0) {
        timer.cancel();
        _take();
      } else {
        _beep();
      }
    });
  }

  void _beep() {
    if (_left! <= _beeps) _device.beep();
  }

  void _stop() {
    _timer?.cancel();
    setState(() => _left = null);
  }

  Future<void> _take() async {
    final opening = _opening;
    final pose = _current!;
    final File file;
    try {
      file = await _camera!.take();
    } on CameraFailure catch (failure) {
      if (mounted && opening == _opening) {
        setState(() {
          _release();
          _failure = failure;
        });
      }
      return;
    }
    // It was closed in the meantime.
    if (!mounted || opening != _opening) return _discard(file);

    _device.beep(isLong: true);
    if (_taken[pose] case final before?) _discard(before.file);
    setState(() {
      _taken[pose] = TakenPhoto(
        pose: pose,
        takenAt: DateTime.now(),
        file: file,
      );
      _retaken = null;
      _left = null;
      if (_current == null) _release();
    });
    if (_current != null) _start();
  }

  void _retake(PhotoPose pose) {
    setState(() => _retaken = pose);
    _open();
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);
    try {
      await ref.read(photoRepositoryProvider)?.save(_taken.values);
      if (mounted) context.pop();
    } on FileSystemException {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se guardaron. Libera espacio en el teléfono.'),
        ),
      );
    }
  }

  Future<void> _leave() async {
    if (_retaken != null && _taken.containsKey(_retaken)) {
      // Back to the ones that were already taken.
      return setState(() {
        _release();
        _retaken = null;
      });
    }
    final leaves =
        _taken.isEmpty ||
        await confirm(
          context,
          title: '¿Salir sin guardar?',
          message: 'Se borran las fotos que acabas de tomar.',
          action: 'Salir',
          cancel: 'Seguir aquí',
        );
    if (leaves && mounted) context.pop();
  }

  void _discard(File file) {
    if (file.existsSync()) file.deleteSync();
  }

  @override
  Widget build(BuildContext context) {
    final months = ref.watch(photoMonthsProvider);
    if (_poses.isEmpty && !months.isLoading) {
      _poses = _posesToTake(months.value ?? const []);
    }
    final pose = _current;

    return Theme(
      data: AppTheme.dark,
      child: PopScope(
        canPop: _taken.isEmpty,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _leave();
        },
        child: SystemBars(
          child: Scaffold(
            body: SafeArea(
              child: pose != null
                  ? _viewfinder(
                      pose,
                      _previousOf(pose, months.value ?? const []),
                    )
                  : _taken.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : PhotoReview(
                      photos: [for (final pose in _poses) _taken[pose]!],
                      onRetake: _retake,
                      onSave: _isSaving ? null : _save,
                      onClose: _leave,
                    ),
            ),
          ),
        ),
      ),
    );
  }

  List<PhotoPose> _posesToTake(List<PhotoMonth> months) {
    if (widget.pose case final pose?) return [pose];
    final missing = months
        .where((month) => month.month == _thisMonth)
        .firstOrNull
        ?.missing;
    return missing == null || missing.isEmpty ? PhotoPose.values : missing;
  }

  File? _previousOf(PhotoPose pose, List<PhotoMonth> months) {
    final photo = months
        .where((month) => month.month.isBefore(_thisMonth))
        .map((month) => month.photos[pose])
        .nonNulls
        .firstOrNull;
    final file = photo == null
        ? null
        : ref.read(photoRepositoryProvider)?.fileOf(photo);
    return file != null && file.existsSync() ? file : null;
  }

  Widget _viewfinder(PhotoPose pose, File? previous) {
    final camera = _camera;
    final left = _left;
    final isStopped = left == null;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(4),
          child: Row(
            children: [
              IconButton(
                tooltip: 'Cerrar',
                onPressed: _leave,
                icon: const Icon(Icons.close),
              ),
              Expanded(
                // Larger would leave no room for the camera.
                child: MediaQuery.withClampedTextScaling(
                  maxScaleFactor: 1.4,
                  child: _PoseTitle(pose),
                ),
              ),
              IconButton(
                tooltip: 'Cambiar de cámara',
                onPressed: isStopped && camera != null ? _switchCamera : null,
                icon: const Icon(Icons.cameraswitch_outlined),
              ),
            ],
          ),
        ),
        Expanded(
          child: Center(
            child: switch ((camera, _failure)) {
              (_, final failure?) => CameraFailureMessage(
                failure,
                onRetry: _open,
                onOpenSettings: _device.openSettings,
              ),
              (final camera?, _) => AspectRatio(
                aspectRatio: camera.aspectRatio,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      camera.buildPreview(),
                      PoseGuide(
                        pose: pose,
                        previous: previous,
                        isMirrored: camera.isMirrored,
                      ),
                      if (left != null && left > 0) _Countdown(left),
                    ],
                  ),
                ),
              ),
              _ => const CircularProgressIndicator(),
            },
          ),
        ),
        // Always the same size, so that the camera does not move.
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          child: Column(
            spacing: 12,
            children: [
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<int>(
                  showSelectedIcon: false,
                  segments: [
                    for (final seconds in _delays)
                      ButtonSegment(
                        value: seconds,
                        label: Text(
                          '$seconds s',
                          semanticsLabel: '$seconds segundos',
                        ),
                      ),
                  ],
                  selected: {_delay},
                  onSelectionChanged: isStopped
                      ? (selection) => setState(() => _delay = selection.single)
                      : null,
                ),
              ),
              if (isStopped)
                FilledButton.icon(
                  onPressed: camera == null || _failure != null ? null : _start,
                  icon: const Icon(Icons.timer_outlined),
                  label: const Text('Empezar'),
                )
              else
                OutlinedButton(
                  onPressed: left > 0 ? _stop : null,
                  child: const Text('Detener'),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PoseTitle extends StatelessWidget {
  const _PoseTitle(this.pose);

  final PhotoPose pose;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      liveRegion: true,
      child: Column(
        children: [
          Text(
            pose.title,
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineLarge,
          ),
          Text(
            pose.hint,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge,
          ),
        ],
      ),
    );
  }
}

/// Large enough to read it from the other side of the room.
class _Countdown extends StatelessWidget {
  const _Countdown(this.seconds);

  final int seconds;

  @override
  Widget build(BuildContext context) => Center(
    child: Text(
      '$seconds',
      textScaler: TextScaler.noScaling,
      style: Theme.of(context).textTheme.headlineLarge?.copyWith(
        fontSize: 200,
        color: Colors.white,
        shadows: const [Shadow(color: Colors.black54, blurRadius: 24)],
      ),
    ),
  );
}
