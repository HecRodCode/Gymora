import 'dart:io';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/day.dart';
import '../../../core/files/photo_files.dart';
import '../domain/progress_photo.dart';

/// A picture that the camera just left in a temporary file.
class TakenPhoto {
  const TakenPhoto({
    required this.pose,
    required this.takenAt,
    required this.file,
  });

  final PhotoPose pose;
  final DateTime takenAt;
  final File file;
}

/// Saves the progress photos. Every change is marked to be uploaded.
class PhotoRepository {
  PhotoRepository(this._database, this._files);

  static const _uuid = Uuid();

  final AppDatabase _database;
  final PhotoFiles _files;

  $ProgressPhotosTable get _photos => _database.progressPhotos;

  /// Newest first.
  Stream<List<ProgressPhoto>> watchAll() {
    final query = _database.select(_photos)
      ..where((p) => p.deletedAt.isNull())
      ..orderBy([(p) => OrderingTerm.desc(p.takenAt)]);
    return query
        .map(
          (row) => ProgressPhoto(
            id: row.id,
            pose: PhotoPose.values.byName(row.pose),
            takenAt: row.takenAt.toLocal(),
          ),
        )
        .watch();
  }

  File fileOf(ProgressPhoto photo) => _files.fileOf(photo.id);

  /// Each one replaces the one of the same pose and month.
  Future<void> save(Iterable<TakenPhoto> taken) async {
    final replaced = <String>[];
    await _database.transaction(() async {
      for (final TakenPhoto(:pose, :takenAt, :file) in taken) {
        final day = dayKey(takenAt);
        final month = day.substring(0, 'yyyy-MM'.length);
        final before =
            await (_database.select(_photos)..where(
                  (p) =>
                      p.pose.equals(pose.name) &
                      p.takenOn.like('$month-%') &
                      p.deletedAt.isNull(),
                ))
                .get();
        for (final row in before) {
          await _markDeleted(row.id);
          replaced.add(row.id);
        }
        final id = _uuid.v4();
        _files.add(id, file);
        await _database
            .into(_photos)
            .insert(
              ProgressPhotosCompanion.insert(
                id: id,
                pose: pose.name,
                takenOn: day,
                takenAt: takenAt.toUtc(),
                changedAt: _changedAt,
              ),
            );
      }
    });
    replaced.forEach(_files.delete);
  }

  Future<void> delete(ProgressPhoto photo) async {
    await _markDeleted(photo.id);
    _files.delete(photo.id);
  }

  Future<void> _markDeleted(String id) =>
      (_database.update(_photos)..where((p) => p.id.equals(id))).write(
        ProgressPhotosCompanion(
          deletedAt: Value(DateTime.now().toUtc()),
          changedAt: _changedAt,
        ),
      );

  Value<int> get _changedAt => Value(DateTime.now().microsecondsSinceEpoch);
}
