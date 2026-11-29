import 'dart:developer' as developer;

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:vytor_ai/core/theme/theme_settings.dart';
import 'package:vytor_ai/features/settings/data/settings_repository.dart';

part 'theme_controller.g.dart';

/// The settings loaded from disk before the first frame (bootstrap override).
@Riverpod(keepAlive: true)
ThemeSettings initialThemeSettings(Ref ref) => ThemeSettings.defaults;

/// Current Split Mode + brightness preference, persisted on every change.
@Riverpod(keepAlive: true)
class ThemeController extends _$ThemeController {
  @override
  ThemeSettings build() => ref.watch(initialThemeSettingsProvider);

  Future<void> setSplit(SplitMode split) =>
      _update(state.copyWith(split: split));

  Future<void> toggleSplit() =>
      setSplit(state.split == SplitMode.men ? SplitMode.women : SplitMode.men);

  Future<void> setPref(ThemePref pref) => _update(state.copyWith(pref: pref));

  Future<void> _update(ThemeSettings next) async {
    if (next == state) return;
    // Update the UI immediately; the write is a few milliseconds behind.
    state = next;
    try {
      await ref.read(settingsRepositoryProvider).saveThemeSettings(next);
    } on Exception catch (e, s) {
      // The in-memory choice still applies; it just won't survive a restart.
      developer.log(
        'Could not persist theme settings',
        name: 'theme',
        error: e,
        stackTrace: s,
      );
    }
  }
}
