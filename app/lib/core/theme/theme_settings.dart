import 'package:material_ui/material_ui.dart';

/// The two tailored experiences. A preference, not a restriction: every
/// program, exercise and meal stays available in both modes.
enum SplitMode { men, women }

/// Brightness preference chosen by the user.
enum ThemePref { dark, light, system }

/// Split Mode and brightness are independent → 4 theme combinations.
@immutable
class ThemeSettings {
  const ThemeSettings({required this.split, required this.pref});

  static const ThemeSettings defaults = ThemeSettings(
    split: SplitMode.men,
    pref: ThemePref.system,
  );

  final SplitMode split;
  final ThemePref pref;

  ThemeMode get themeMode => switch (pref) {
    ThemePref.dark => ThemeMode.dark,
    ThemePref.light => ThemeMode.light,
    ThemePref.system => ThemeMode.system,
  };

  ThemeSettings copyWith({SplitMode? split, ThemePref? pref}) =>
      ThemeSettings(split: split ?? this.split, pref: pref ?? this.pref);

  @override
  bool operator ==(Object other) =>
      other is ThemeSettings && other.split == split && other.pref == pref;

  @override
  int get hashCode => Object.hash(split, pref);

  @override
  String toString() => 'ThemeSettings(${split.name}, ${pref.name})';
}
