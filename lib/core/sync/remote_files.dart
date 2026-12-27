import 'dart:io';
import 'dart:typed_data';

/// The user's pictures on the server.
abstract interface class RemoteFiles {
  /// Does nothing when it is already there.
  Future<void> upload(String path, File file);

  /// Null when there is none.
  Future<Uint8List?> download(String path);

  /// Does nothing when there is none.
  Future<void> delete(String path);
}
