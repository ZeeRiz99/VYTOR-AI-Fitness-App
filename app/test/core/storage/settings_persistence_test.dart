import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vytor_ai/core/storage/app_database.dart';
import 'package:vytor_ai/core/storage/database_provider.dart';
import 'package:vytor_ai/core/theme/theme_controller.dart';
import 'package:vytor_ai/core/theme/theme_settings.dart';
import 'package:vytor_ai/features/settings/data/settings_repository.dart';

void main() {
  late Directory dir;
  late File dbFile;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('vytor_test_');
    dbFile = File('${dir.path}/vytor.sqlite');
  });

  tearDown(() async {
    if (dir.existsSync()) await dir.delete(recursive: true);
  });

  AppDatabase open() => AppDatabase(NativeDatabase(dbFile));

  test('first launch creates the settings row with defaults', () async {
    final db = open();
    final settings = await SettingsRepository(db).loadThemeSettings();
    expect(settings, ThemeSettings.defaults);
    expect(await db.select(db.userSettings).get(), hasLength(1));
    await db.close();
  });

  test('Split Mode and theme survive an app restart', () async {
    final first = open();
    const chosen = ThemeSettings(split: SplitMode.women, pref: ThemePref.dark);
    final repo = SettingsRepository(first);
    await repo.loadThemeSettings();
    await repo.saveThemeSettings(chosen);
    await first.close();

    // "Restart": a brand-new connection to the same file.
    final second = open();
    final loaded = await SettingsRepository(second).loadThemeSettings();
    expect(loaded, chosen);
    final rows = await second.select(second.userSettings).get();
    expect(rows, hasLength(1), reason: 'saving must update, not duplicate');
    expect(rows.single.syncState, 'dirty', reason: 'marked for Phase 8 sync');
    await second.close();
  });

  test('ThemeController updates state and persists each change', () async {
    final db = open();
    final initial = await SettingsRepository(db).loadThemeSettings();
    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        initialThemeSettingsProvider.overrideWithValue(initial),
      ],
    );
    addTearDown(container.dispose);
    final controller = container.read(themeControllerProvider.notifier);

    await controller.toggleSplit();
    await controller.setPref(ThemePref.light);

    expect(
      container.read(themeControllerProvider),
      const ThemeSettings(split: SplitMode.women, pref: ThemePref.light),
    );
    expect(
      await SettingsRepository(db).loadThemeSettings(),
      const ThemeSettings(split: SplitMode.women, pref: ThemePref.light),
    );

    await controller.toggleSplit();
    expect(container.read(themeControllerProvider).split, SplitMode.men);
    await db.close();
  });
}
