import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../files/json_file.dart';
import '../files/photo_files_provider.dart';
import 'settings_repository.dart';

/// A group of settings. A file on the phone has them ready when the app opens,
/// and the account brings them back on another phone.
abstract class SettingNotifier<T> extends Notifier<T> {
  late JsonFile _file;
  SettingsRepository? _repository;
  int _saving = 0;

  /// In the account, and of the file on the phone.
  String get name;

  /// Until something is chosen.
  T get initial;

  Map<String, Object?> encode(T value);

  /// Throws when it cannot be understood.
  T decode(Map<String, Object?> json);

  /// Without what depends on each phone.
  Map<String, Object?> toAccount(T value) => encode(value);

  T fromAccount(Map<String, Object?> json, T current) => decode(json);

  @override
  T build() {
    _file = JsonFile(ref.watch(storageProvider), '$name.json');
    _repository = ref.watch(settingsRepositoryProvider);
    final account = _repository?.watch(name).listen(_onAccount);
    if (account != null) ref.onDispose(account.cancel);
    return _file.read(decode) ?? initial;
  }

  void save(T value) {
    final isNew = !_isSame(value, state);
    state = value;
    _file.write(encode(value));
    // What only matters to this phone must not replace what the account has.
    if (isNew) _saveToAccount();
  }

  void _onAccount(Map<String, Object?>? json) {
    // An older value, there is a newer one on its way.
    if (_saving > 0) return;
    if (json == null) {
      // Chosen before signing in, or before the account kept the settings.
      if (!_isSame(state, initial)) _saveToAccount();
      return;
    }
    final T value;
    try {
      value = fromAccount(json, state);
    } on Object {
      // Another version of the app wrote it.
      return;
    }
    if (_isSame(value, state)) return;
    state = value;
    _file.write(encode(value));
  }

  Future<void> _saveToAccount() async {
    _saving++;
    try {
      await _repository?.save(name, toAccount(state));
    } finally {
      _saving--;
    }
  }

  bool _isSame(T a, T b) =>
      jsonEncode(toAccount(a)) == jsonEncode(toAccount(b));
}
