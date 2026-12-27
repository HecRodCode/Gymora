import 'dart:io';
import 'dart:typed_data';

import 'package:gymora/core/sync/remote_files.dart';

/// Files in memory, by their path.
class FakeRemoteFiles implements RemoteFiles {
  final files = <String, Uint8List>{};
  bool isOffline = false;
  int uploads = 0;

  void _connect() {
    if (isOffline) throw Exception('No connection');
  }

  @override
  Future<void> upload(String path, File file) async {
    _connect();
    uploads++;
    files.putIfAbsent(path, file.readAsBytesSync);
  }

  @override
  Future<Uint8List?> download(String path) async {
    _connect();
    return files[path];
  }

  @override
  Future<void> delete(String path) async {
    _connect();
    files.remove(path);
  }
}
