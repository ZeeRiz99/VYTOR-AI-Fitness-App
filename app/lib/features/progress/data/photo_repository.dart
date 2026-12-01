import 'dart:io';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:vytor_ai/core/storage/app_database.dart';
import 'package:vytor_ai/core/storage/database_provider.dart';
import 'package:vytor_ai/core/utils/id.dart';
import 'package:vytor_ai/features/home/domain/dashboard.dart';

enum PhotoPose {
  front('Front'),
  side('Side'),
  back('Back');

  PhotoPose(this.label);
  final String label;
}

/// One progress photo: metadata + the file in the private folder.
class ProgressPhoto {
  const ProgressPhoto({
    required this.id,
    required this.date,
    required this.pose,
    required this.file,
  });

  final String id;
  final DateTime date;
  final PhotoPose pose;
  final File file;
}

/// Progress photos stay on this phone, in the app's private documents
/// folder (not the gallery). Requires the `progress_photos` consent,
/// checked by the UI before anything is taken.
class PhotoRepository {
  PhotoRepository(this._db, this._dir);

  final AppDatabase _db;
  final Future<Directory> Function() _dir;

  static Future<Directory> defaultDir() async {
    final docs = await getApplicationDocumentsDirectory();
    return await Directory('${docs.path}/progress_photos')
        .create(recursive: true);
  }

  Stream<List<ProgressPhoto>> watch() async* {
    yield await load();
    await for (final _ in _db.tableUpdates(
      TableUpdateQuery.onAllTables([_db.progressPhotos]),
    )) {
      yield await load();
    }
  }

  /// Newest first.
  Future<List<ProgressPhoto>> load() async {
    final dir = await _dir();
    final rows =
        await (_db.select(_db.progressPhotos)..orderBy([
              (t) => OrderingTerm.desc(t.takenOn),
              (t) => OrderingTerm.desc(t.createdAt),
            ]))
            .get();
    return [
      for (final r in rows)
        ProgressPhoto(
          id: r.id,
          date: DateTime.parse(r.takenOn),
          pose: PhotoPose.values.byName(r.pose),
          file: File('${dir.path}/${r.fileName}'),
        ),
    ];
  }

  /// Copies [source] (from the camera or picker cache) into the private
  /// folder and records it.
  Future<void> add(File source, PhotoPose pose, {DateTime? day}) async {
    final dir = await _dir();
    final id = newId();
    final ext = source.path.toLowerCase().endsWith('.png') ? 'png' : 'jpg';
    final name = '$id.$ext';
    await source.copy('${dir.path}/$name');
    await _db
        .into(_db.progressPhotos)
        .insert(
          ProgressPhotosCompanion.insert(
            id: id,
            takenOn: dateKey(day ?? DateTime.now()),
            pose: pose.name,
            fileName: name,
          ),
        );
  }

  Future<void> delete(String id) async {
    final row = await (_db.select(
      _db.progressPhotos,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    if (row == null) return;
    final file = File('${(await _dir()).path}/${row.fileName}');
    if (file.existsSync()) await file.delete();
    await (_db.delete(_db.progressPhotos)..where((t) => t.id.equals(id))).go();
  }

  /// Removes every photo file and row (used by "Delete my data").
  Future<void> deleteAll() async {
    final dir = await _dir();
    if (dir.existsSync()) {
      for (final f in dir.listSync().whereType<File>()) {
        await f.delete();
      }
    }
    await _db.delete(_db.progressPhotos).go();
  }
}

final photoDirProvider = Provider<Future<Directory> Function()>(
  (ref) => PhotoRepository.defaultDir,
);

final photoRepositoryProvider = Provider<PhotoRepository>(
  (ref) => PhotoRepository(
    ref.watch(appDatabaseProvider),
    ref.watch(photoDirProvider),
  ),
);

final StreamProvider<List<ProgressPhoto>> progressPhotosProvider =
    StreamProvider.autoDispose<List<ProgressPhoto>>(
      (ref) => ref.watch(photoRepositoryProvider).watch(),
    );
