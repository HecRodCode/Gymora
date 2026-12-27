import 'dart:io';
import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'remote_files.dart';

class SupabaseRemoteFiles implements RemoteFiles {
  const SupabaseRemoteFiles(this._client);

  /// Longer than for rows: a picture weighs about 1 MB.
  static const _timeout = Duration(seconds: 90);

  static const _alreadyExists = '409';

  final SupabaseClient _client;

  StorageFileApi get _bucket => _client.storage.from('progress-photos');

  @override
  Future<void> upload(String path, File file) async {
    try {
      await _bucket
          .upload(
            path,
            file,
            fileOptions: const FileOptions(contentType: 'image/jpeg'),
          )
          .timeout(_timeout);
    } on StorageException catch (error) {
      // It arrived before, but the answer was lost on the way.
      if (error.statusCode != _alreadyExists) rethrow;
    }
  }

  @override
  Future<Uint8List?> download(String path) async {
    try {
      return await _bucket.download(path).timeout(_timeout);
    } on StorageException catch (error) {
      // For downloads the reason comes inside the message.
      if (error.message.contains('not_found')) return null;
      rethrow;
    }
  }

  @override
  Future<void> delete(String path) => _bucket.remove([path]).timeout(_timeout);
}
