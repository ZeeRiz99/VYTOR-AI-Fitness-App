// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'theme_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The settings loaded from disk before the first frame (bootstrap override).

@ProviderFor(initialThemeSettings)
final initialThemeSettingsProvider = InitialThemeSettingsProvider._();

/// The settings loaded from disk before the first frame (bootstrap override).

final class InitialThemeSettingsProvider
    extends $FunctionalProvider<ThemeSettings, ThemeSettings, ThemeSettings>
    with $Provider<ThemeSettings> {
  /// The settings loaded from disk before the first frame (bootstrap override).
  InitialThemeSettingsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'initialThemeSettingsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$initialThemeSettingsHash();

  @$internal
  @override
  $ProviderElement<ThemeSettings> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ThemeSettings create(Ref ref) {
    return initialThemeSettings(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ThemeSettings value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ThemeSettings>(value),
    );
  }
}

String _$initialThemeSettingsHash() =>
    r'628233c92f5037f3517a70748c7e21e2b0695d3c';

/// Current Split Mode + brightness preference, persisted on every change.

@ProviderFor(ThemeController)
final themeControllerProvider = ThemeControllerProvider._();

/// Current Split Mode + brightness preference, persisted on every change.
final class ThemeControllerProvider
    extends $NotifierProvider<ThemeController, ThemeSettings> {
  /// Current Split Mode + brightness preference, persisted on every change.
  ThemeControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'themeControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$themeControllerHash();

  @$internal
  @override
  ThemeController create() => ThemeController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ThemeSettings value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ThemeSettings>(value),
    );
  }
}

String _$themeControllerHash() => r'e464b3d3e4253312aedb8ff1b42ef940b295276e';

/// Current Split Mode + brightness preference, persisted on every change.

abstract class _$ThemeController extends $Notifier<ThemeSettings> {
  ThemeSettings build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<ThemeSettings, ThemeSettings>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<ThemeSettings, ThemeSettings>,
              ThemeSettings,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
