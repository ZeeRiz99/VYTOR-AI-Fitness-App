import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:vytor_ai/core/storage/app_database.dart';

part 'database_provider.g.dart';

/// Opened once in `bootstrap()` and injected with an override, so the theme
/// can be read before the first frame (no wrong-theme flash on start-up).
@Riverpod(keepAlive: true)
AppDatabase appDatabase(Ref ref) =>
    throw UnimplementedError('appDatabaseProvider is overridden in bootstrap');
