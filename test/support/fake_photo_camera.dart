import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:gymora/features/photos/data/photo_camera.dart';

/// A camera that writes "photo 1", "photo 2"... in its files.
class FakePhotoCamera implements PhotoCamera {
  final _folder = Directory.systemTemp.createTempSync('gymora-camera');

  /// When set, it cannot be opened.
  CameraFailure? failure;

  /// Instead of the text.
  List<int> Function(int number)? picture;

  /// How many times it was opened and not closed yet.
  int open = 0;
  int taken = 0;

  Future<PhotoCamera> call({required bool isFront}) async {
    if (failure case final failure?) throw failure;
    open++;
    isMirrored = isFront;
    return this;
  }

  /// The ones that nobody deleted.
  List<FileSystemEntity> get files => _folder.listSync();

  void dispose() => _folder.deleteSync(recursive: true);

  @override
  bool isMirrored = true;

  @override
  double get aspectRatio => 9 / 16;

  @override
  Widget buildPreview() => const ColoredBox(color: Color(0xFF6B6259));

  @override
  Future<File> take() async {
    taken++;
    return File('${_folder.path}/$taken.jpg')
      ..writeAsBytesSync(picture?.call(taken) ?? 'photo $taken'.codeUnits);
  }

  @override
  Future<void> close() async => open--;
}
