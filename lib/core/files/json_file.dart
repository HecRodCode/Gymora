import 'dart:convert';
import 'dart:io';

/// Something small that belongs to this phone, so it is not uploaded.
class JsonFile {
  JsonFile(Directory storage, String name)
    : _file = File('${storage.path}/$name');

  final File _file;

  /// Null when there is nothing saved or it is damaged, for example because the
  /// phone ran out of space.
  T? read<T>(T Function(Map<String, Object?> json) parse) {
    if (!_file.existsSync()) return null;
    try {
      return parse(
        jsonDecode(_file.readAsStringSync()) as Map<String, Object?>,
      );
    } on Object {
      return null;
    }
  }

  void write(Map<String, Object?> json) =>
      _file.writeAsStringSync(jsonEncode(json), flush: true);
}
