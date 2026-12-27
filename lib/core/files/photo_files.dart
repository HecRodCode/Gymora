import 'dart:io';
import 'dart:typed_data';

/// The pictures on the phone, in a folder that only the app can open. Each one
/// is named after its row in `progress_photos` and never changes.
class PhotoFiles {
  PhotoFiles(Directory storage, {required this._userId})
    : _folder = Directory('${storage.path}/photos/$_userId');

  final String _userId;
  final Directory _folder;

  File fileOf(String id) => File('${_folder.path}/$id.jpg');

  /// Where the picture is on the server.
  String remotePathOf(String id) => '$_userId/$id.jpg';

  void add(String id, File picture) {
    _folder.createSync(recursive: true);
    picture.copySync(fileOf(id).path);
  }

  void write(String id, Uint8List bytes) {
    _folder.createSync(recursive: true);
    // Renaming it at the end never leaves half a picture.
    File('${_folder.path}/$id.part')
      ..writeAsBytesSync(bytes, flush: true)
      ..renameSync(fileOf(id).path);
  }

  void delete(String id) {
    final file = fileOf(id);
    if (file.existsSync()) file.deleteSync();
  }
}
