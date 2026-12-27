import '../files/photo_files.dart';
import 'remote_files.dart';
import 'remote_tables.dart';

/// Moves the pictures that go with the rows of `progress_photos`. They always
/// travel before their rows, so a row never points to a missing picture.
class PhotoSync {
  const PhotoSync(this._files, this._remote);

  final PhotoFiles _files;
  final RemoteFiles _remote;

  Future<void> upload(List<Json> rows) async {
    for (final row in rows) {
      final id = row['id']! as String;
      final path = _files.remotePathOf(id);
      if (row['deleted_at'] != null) {
        await _remote.delete(path);
      } else if (_files.fileOf(id) case final file when file.existsSync()) {
        await _remote.upload(path, file);
      }
    }
  }

  Future<void> download(List<Json> rows) async {
    for (final row in rows) {
      final id = row['id']! as String;
      if (row['deleted_at'] != null) {
        _files.delete(id);
      } else if (!_files.fileOf(id).existsSync()) {
        final picture = await _remote.download(_files.remotePathOf(id));
        if (picture != null) _files.write(id, picture);
      }
    }
  }
}
