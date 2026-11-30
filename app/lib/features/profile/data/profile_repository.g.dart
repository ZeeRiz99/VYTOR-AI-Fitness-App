// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'profile_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(profileRepository)
final profileRepositoryProvider = ProfileRepositoryProvider._();

final class ProfileRepositoryProvider
    extends
        $FunctionalProvider<
          ProfileRepository,
          ProfileRepository,
          ProfileRepository
        >
    with $Provider<ProfileRepository> {
  ProfileRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'profileRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$profileRepositoryHash();

  @$internal
  @override
  $ProviderElement<ProfileRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ProfileRepository create(Ref ref) {
    return profileRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ProfileRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ProfileRepository>(value),
    );
  }
}

String _$profileRepositoryHash() => r'0f5f97ef9d40d8079c3c0c7e4fadb6764100ce66';

@ProviderFor(savedPlan)
final savedPlanProvider = SavedPlanProvider._();

final class SavedPlanProvider
    extends
        $FunctionalProvider<
          AsyncValue<SavedPlan?>,
          SavedPlan?,
          FutureOr<SavedPlan?>
        >
    with $FutureModifier<SavedPlan?>, $FutureProvider<SavedPlan?> {
  SavedPlanProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'savedPlanProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$savedPlanHash();

  @$internal
  @override
  $FutureProviderElement<SavedPlan?> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<SavedPlan?> create(Ref ref) {
    return savedPlan(ref);
  }
}

String _$savedPlanHash() => r'20bb9ab9814f2d45ee95fd45c53076de7686ac57';

/// Today's estimated targets (null before onboarding).

@ProviderFor(currentTargets)
final currentTargetsProvider = CurrentTargetsProvider._();

/// Today's estimated targets (null before onboarding).

final class CurrentTargetsProvider
    extends
        $FunctionalProvider<
          AsyncValue<EnergyTargets?>,
          EnergyTargets?,
          FutureOr<EnergyTargets?>
        >
    with $FutureModifier<EnergyTargets?>, $FutureProvider<EnergyTargets?> {
  /// Today's estimated targets (null before onboarding).
  CurrentTargetsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'currentTargetsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$currentTargetsHash();

  @$internal
  @override
  $FutureProviderElement<EnergyTargets?> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<EnergyTargets?> create(Ref ref) {
    return currentTargets(ref);
  }
}

String _$currentTargetsHash() => r'163b12def027dc73166f55e10aa16b8676031a70';
