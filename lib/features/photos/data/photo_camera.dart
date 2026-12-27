import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

enum CameraFailure implements Exception {
  /// The user did not allow the app to use it.
  denied,
  unavailable,
}

/// A camera of the phone while it is in use. Hold the phone upright.
abstract interface class PhotoCamera {
  /// Whether the preview is like a mirror. The pictures never are.
  bool get isMirrored;

  /// Width over height.
  double get aspectRatio;

  Widget buildPreview();

  /// Leaves the picture in a temporary file.
  Future<File> take();

  Future<void> close();
}

/// Throws a [CameraFailure].
typedef OpenCamera = Future<PhotoCamera> Function({required bool isFront});

class PhoneCamera implements PhotoCamera {
  PhoneCamera._(this._controller);

  /// Android asks for the permission the first time.
  static Future<PhotoCamera> open({required bool isFront}) async {
    CameraController? controller;
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) throw CameraFailure.unavailable;
      final direction = isFront
          ? CameraLensDirection.front
          : CameraLensDirection.back;
      controller = CameraController(
        cameras.firstWhere(
          (camera) => camera.lensDirection == direction,
          orElse: () => cameras.first,
        ),
        // Full HD: enough detail for about 1 MB.
        ResolutionPreset.veryHigh,
        // Without it the app does not need the microphone.
        enableAudio: false,
      );
      await controller.initialize();
      await controller.lockCaptureOrientation(DeviceOrientation.portraitUp);
      // The light should be the same every month.
      await controller.setFlashMode(FlashMode.off);
      return PhoneCamera._(controller);
    } on CameraException catch (error) {
      await controller?.dispose();
      throw error.code == 'CameraAccessDenied'
          ? CameraFailure.denied
          : CameraFailure.unavailable;
    }
  }

  final CameraController _controller;

  @override
  bool get isMirrored =>
      _controller.description.lensDirection == CameraLensDirection.front;

  /// The camera gives the one of the phone on its side.
  @override
  double get aspectRatio => 1 / _controller.value.aspectRatio;

  @override
  Widget buildPreview() => CameraPreview(_controller);

  @override
  Future<File> take() async {
    try {
      return File((await _controller.takePicture()).path);
    } on CameraException {
      throw CameraFailure.unavailable;
    }
  }

  @override
  Future<void> close() => _controller.dispose();
}
