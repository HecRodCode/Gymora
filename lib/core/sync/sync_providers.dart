import 'dart:async';

import 'package:drift/drift.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database/database_provider.dart';
import '../files/photo_files_provider.dart';
import 'photo_sync.dart';
import 'remote_files.dart';
import 'remote_tables.dart';
import 'sync_service.dart';

/// Overridden in `main` with the Supabase implementation.
final remoteTablesProvider = Provider<RemoteTables>(
  (ref) => throw UnimplementedError('remoteTablesProvider was not set'),
);

/// Overridden in `main` with the Supabase implementation.
final remoteFilesProvider = Provider<RemoteFiles>(
  (ref) => throw UnimplementedError('remoteFilesProvider was not set'),
);

enum SyncStatus {
  /// First sync since the app opened: the phone may lack data.
  loading('Buscando tus datos en la nube…'),
  saving('Guardando en la nube…'),
  synced('Todo está guardado en la nube.'),
  pending(
    'Tus cambios están en el teléfono. Se guardan en la nube cuando haya '
    'internet.',
  );

  const SyncStatus(this.message);

  final String message;
}

/// Syncs when the app opens or returns, and shortly after every change. It
/// keeps trying while there is no connection.
final syncProvider = NotifierProvider<SyncNotifier, SyncStatus>(
  SyncNotifier.new,
);

class SyncNotifier extends Notifier<SyncStatus> {
  static const _delayAfterChange = Duration(seconds: 2);
  static const _retryDelay = Duration(minutes: 1);

  SyncService? _service;
  Timer? _timer;
  bool _running = false;
  bool _runAgain = false;

  @override
  SyncStatus build() {
    final database = ref.watch(databaseProvider);
    final photos = ref.watch(photoFilesProvider);
    ref.onDispose(() {
      _service = null;
      _timer?.cancel();
    });
    if (database == null || photos == null) return SyncStatus.synced;

    final service = _service = SyncService(
      database,
      ref.watch(remoteTablesProvider),
      PhotoSync(photos, ref.watch(remoteFilesProvider)),
    );
    final changes = database
        .tableUpdates(TableUpdateQuery.onAllTables(database.syncedTables))
        .listen((_) => _onChange(service));
    final lifecycle = AppLifecycleListener(onResume: () => _schedule());
    ref
      ..onDispose(changes.cancel)
      ..onDispose(lifecycle.dispose);
    _schedule();
    return SyncStatus.loading;
  }

  Future<void> _onChange(SyncService service) async {
    // Downloads also change the tables, but leave nothing to upload.
    if (_running || !await service.hasPendingChanges()) return;
    if (service != _service) return;
    if (state == SyncStatus.synced) state = SyncStatus.saving;
    _schedule(_delayAfterChange);
  }

  void _schedule([Duration delay = Duration.zero]) {
    _timer?.cancel();
    _timer = Timer(delay, _run);
  }

  Future<void> _run() async {
    final service = _service;
    if (service == null) return;
    if (_running) {
      _runAgain = true;
      return;
    }
    _running = true;
    _runAgain = false;
    var status = SyncStatus.synced;
    try {
      await service.run();
      // Something may have changed in the meantime.
      if (await service.hasPendingChanges()) _runAgain = true;
    } on Object catch (error) {
      debugPrint('Sync failed: $error');
      status = SyncStatus.pending;
    }
    _running = false;
    // Signed out, or a different user signed in.
    if (service != _service) {
      if (_service != null) _schedule();
      return;
    }
    state = status;
    if (status == SyncStatus.pending) {
      _schedule(_retryDelay);
    } else if (_runAgain) {
      _schedule(_delayAfterChange);
    }
  }
}
