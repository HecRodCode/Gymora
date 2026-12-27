import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/presentation/auth_providers.dart';
import 'photo_files.dart';

/// The private folder of the app. Overridden in `main`, because Android takes a
/// moment to say where it is.
final storageProvider = Provider<Directory>(
  (ref) => throw UnimplementedError('storageProvider was not set'),
);

/// The pictures of the signed-in user, or null when nobody is.
final photoFilesProvider = Provider<PhotoFiles?>((ref) {
  final userId = ref.watch(currentUserProvider.select((user) => user?.id));
  return userId == null
      ? null
      : PhotoFiles(ref.watch(storageProvider), userId: userId);
});
