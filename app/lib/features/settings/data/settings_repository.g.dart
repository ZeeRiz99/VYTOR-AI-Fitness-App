// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'settings_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(settingsRepository)
final settingsRepositoryProvider = SettingsRepositoryProvider._();

final class SettingsRepositoryProvider
    extends
        $FunctionalProvider<
          SettingsRepository,
          SettingsRepository,
          SettingsRepository
        >
    with $Provider<SettingsRepository> {
  SettingsRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'settingsRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$settingsRepositoryHash();

  @$internal
  @override
  $ProviderElement<SettingsRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  SettingsRepository create(Ref ref) {
    return settingsRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SettingsRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SettingsRepository>(value),
    );
  }
}

String _$settingsRepositoryHash() =>
    r'2de17899c89cd144d3e134172002d79d8b2f2dfd';

@ProviderFor(units)
final unitsProvider = UnitsProvider._();

final class UnitsProvider
    extends
        $FunctionalProvider<
          AsyncValue<(WeightUnit, LengthUnit)>,
          (WeightUnit, LengthUnit),
          Stream<(WeightUnit, LengthUnit)>
        >
    with
        $FutureModifier<(WeightUnit, LengthUnit)>,
        $StreamProvider<(WeightUnit, LengthUnit)> {
  UnitsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'unitsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$unitsHash();

  @$internal
  @override
  $StreamProviderElement<(WeightUnit, LengthUnit)> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<(WeightUnit, LengthUnit)> create(Ref ref) {
    return units(ref);
  }
}

String _$unitsHash() => r'3caff4e47322e2be8b94a2033bcbbaabfb1f6303';
