import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_provider.dart';
import '../../../core/files/photo_files_provider.dart';
import '../data/photo_camera.dart';
import '../data/photo_repository.dart';
import '../domain/progress_photo.dart';

/// Null when nobody is signed in.
final photoRepositoryProvider = Provider<PhotoRepository?>((ref) {
  final database = ref.watch(databaseProvider);
  final files = ref.watch(photoFilesProvider);
  return database == null || files == null
      ? null
      : PhotoRepository(database, files);
});

/// Newest first.
final photoMonthsProvider = StreamProvider<List<PhotoMonth>>(
  (ref) =>
      ref.watch(photoRepositoryProvider)?.watchAll().map(photoMonths) ??
      Stream.value(const []),
);

final openCameraProvider = Provider<OpenCamera>((ref) => PhoneCamera.open);
