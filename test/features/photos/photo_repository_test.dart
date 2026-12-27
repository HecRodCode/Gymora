import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gymora/core/files/photo_files.dart';
import 'package:gymora/features/photos/data/photo_repository.dart';
import 'package:gymora/features/photos/domain/progress_photo.dart';
import 'package:gymora/features/photos/presentation/photo_text.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../support/test_database.dart';

void main() {
  late PhotoRepository repository;
  late Directory storage;

  setUp(() {
    final database = createTestDatabase();
    addTearDown(database.close);
    storage = Directory.systemTemp.createTempSync('gymora');
    addTearDown(() => storage.deleteSync(recursive: true));
    repository = PhotoRepository(
      database,
      PhotoFiles(storage, userId: 'user-1'),
    );
  });

  Future<void> take(PhotoPose pose, DateTime at, String picture) =>
      repository.save([
        TakenPhoto(
          pose: pose,
          takenAt: at,
          file: File('${storage.path}/camera.jpg')..writeAsStringSync(picture),
        ),
      ]);

  Future<List<ProgressPhoto>> saved() => repository.watchAll().first;

  Iterable<String> pictures() =>
      Directory('${storage.path}/photos/user-1')
          .listSync()
          .map((file) => (file as File).readAsStringSync());

  test('keeps one photo of each pose every month', () async {
    await take(PhotoPose.front, DateTime(2026, 11, 30, 23), 'november');
    await take(PhotoPose.front, DateTime(2026, 12, 1, 7), 'blurry');
    await take(PhotoPose.side, DateTime(2026, 12, 1, 7), 'side');
    await take(PhotoPose.front, DateTime(2026, 12, 31, 23, 59), 'good');

    expect(
      [for (final photo in await saved()) (photo.pose, photo.takenAt)],
      [
        (PhotoPose.front, DateTime(2026, 12, 31, 23, 59)),
        (PhotoPose.side, DateTime(2026, 12, 1, 7)),
        (PhotoPose.front, DateTime(2026, 11, 30, 23)),
      ],
    );
    expect(pictures(), unorderedEquals(['november', 'side', 'good']));
  });

  test('deletes a photo together with its picture', () async {
    await take(PhotoPose.back, DateTime(2026, 12, 27), 'back');
    await repository.delete((await saved()).single);
    expect(await saved(), isEmpty);
    expect(pictures(), isEmpty);
  });

  test('groups the photos by month and knows which ones are missing', () async {
    await take(PhotoPose.front, DateTime(2026, 11, 5), 'a');
    await take(PhotoPose.back, DateTime(2026, 12, 27), 'b');
    await take(PhotoPose.side, DateTime(2026, 12, 29), 'c');

    final months = photoMonths(await saved());
    expect(
      {for (final month in months) month.month: month.missing},
      {
        DateTime(2026, 12): [PhotoPose.front],
        DateTime(2026, 11): [PhotoPose.side, PhotoPose.back],
      },
    );

    await initializeDateFormatting('es');
    expect(photoDays(months.first.photos.values), 'Del 27 al 29 de diciembre');
    expect(photoDays(months.last.photos.values), '5 de noviembre');
  });

  test('the next photos are a month later', () {
    for (final (last, next) in [
      (DateTime(2026, 12, 27), DateTime(2027, 1, 27)),
      (DateTime(2027, 1, 31), DateTime(2027, 2, 28)),
      (DateTime(2027, 3, 31), DateTime(2027, 4, 30)),
    ]) {
      expect(nextPhotoDay(last), next);
    }
  });
}
