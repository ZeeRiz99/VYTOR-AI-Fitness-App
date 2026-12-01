import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/core/storage/app_database.dart';
import 'package:vytor_ai/core/storage/database_provider.dart';
import 'package:vytor_ai/features/profile/presentation/screens/consents_screen.dart';
import 'package:vytor_ai/features/progress/data/photo_repository.dart';
import 'package:vytor_ai/features/progress/presentation/photos_section.dart';

import '../../helpers/pump_themed.dart';

/// A 1×1 PNG.
const _png = [
  137,
  80,
  78,
  71,
  13,
  10,
  26,
  10,
  0,
  0,
  0,
  13,
  73,
  72,
  68,
  82,
  0,
  0,
  0,
  1,
  0,
  0,
  0,
  1,
  8,
  6,
  0,
  0,
  0,
  31,
  21,
  196,
  137,
  0,
  0,
  0,
  13,
  73,
  68,
  65,
  84,
  120,
  156,
  99,
  248,
  207,
  192,
  240,
  31,
  0,
  5,
  0,
  1,
  255,
  137,
  153,
  61,
  29,
  0,
  0,
  0,
  0,
  73,
  69,
  78,
  68,
  174,
  66,
  96,
  130,
];

void main() {
  late Directory tmp;
  setUp(() => tmp = Directory.systemTemp.createTempSync('vytor_photos'));
  tearDown(() => tmp.deleteSync(recursive: true));

  File source(String name) => File('${tmp.path}/$name')..writeAsBytesSync(_png);

  test(
    'add copies into the private folder; delete removes file and row',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final dir = Directory('${tmp.path}/private')..createSync();
      final repo = PhotoRepository(db, () async => dir);

      await repo.add(source('a.jpg'), PhotoPose.front, day: DateTime(2026, 11));
      await repo.add(source('b.png'), PhotoPose.side, day: DateTime(2026, 12));
      final photos = await repo.load();
      expect(photos.map((p) => p.pose), [
        PhotoPose.side,
        PhotoPose.front,
      ], reason: 'newest first');
      expect(photos.every((p) => p.file.existsSync()), isTrue);
      expect(photos.first.file.path, endsWith('.png'));
      expect(dir.listSync(), hasLength(2));

      await repo.delete(photos.first.id);
      expect(await repo.load(), hasLength(1));
      expect(dir.listSync(), hasLength(1));

      await repo.deleteAll();
      expect(await repo.load(), isEmpty);
      expect(dir.listSync(), isEmpty);
    },
  );

  Future<AppDatabase> pump(
    WidgetTester tester, {
    required Set<String> consents,
    bool withPhotos = false,
  }) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(() => closeDb(tester, db));
    final dir = Directory('${tmp.path}/private')..createSync();
    if (withPhotos) {
      await tester.runAsync(() async {
        final repo = PhotoRepository(db, () async => dir);
        await repo.add(
          source('1.png'),
          PhotoPose.front,
          day: DateTime(2026, 10),
        );
        await repo.add(
          source('2.png'),
          PhotoPose.front,
          day: DateTime(2026, 12),
        );
      });
    }
    await pumpThemed(
      tester,
      const Scaffold(body: SingleChildScrollView(child: PhotosSection())),
      combo: allThemes.first,
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        photoDirProvider.overrideWithValue(() async => dir),
        activeConsentsProvider.overrideWith((ref) => Stream.value(consents)),
      ],
    );
    for (var i = 0; i < 4; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pump();
    }
    return db;
  }

  testWidgets('without consent: explains privacy, no Add button', (
    tester,
  ) async {
    await pump(tester, consents: const {});
    expect(find.text('Turn on progress photos'), findsOneWidget);
    expect(find.textContaining('never uploaded'), findsOneWidget);
    expect(find.text('Add'), findsNothing);
  });

  testWidgets('with consent and photos: thumbnails and compare', (
    tester,
  ) async {
    await pump(tester, consents: const {'progress_photos'}, withPhotos: true);
    expect(find.text('Add'), findsOneWidget);
    expect(find.text('Front, 1 Dec'), findsOneWidget);
    expect(find.text('Front, 1 Oct'), findsOneWidget);
    expect(find.text('Compare first and latest'), findsOneWidget);
  });
}
