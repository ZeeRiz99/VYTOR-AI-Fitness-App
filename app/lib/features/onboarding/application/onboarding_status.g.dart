// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'onboarding_status.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Whether onboarding was completed, read from Drift before the first frame
/// (bootstrap override), so the router never flashes the wrong screen.

@ProviderFor(initialOnboarded)
final initialOnboardedProvider = InitialOnboardedProvider._();

/// Whether onboarding was completed, read from Drift before the first frame
/// (bootstrap override), so the router never flashes the wrong screen.

final class InitialOnboardedProvider
    extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
  /// Whether onboarding was completed, read from Drift before the first frame
  /// (bootstrap override), so the router never flashes the wrong screen.
  InitialOnboardedProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'initialOnboardedProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$initialOnboardedHash();

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    return initialOnboarded(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$initialOnboardedHash() => r'2eaa5d383f80c393512bf329faea1e87ee822894';

/// Drives the router's onboarding guard.

@ProviderFor(OnboardingStatus)
final onboardingStatusProvider = OnboardingStatusProvider._();

/// Drives the router's onboarding guard.
final class OnboardingStatusProvider
    extends $NotifierProvider<OnboardingStatus, bool> {
  /// Drives the router's onboarding guard.
  OnboardingStatusProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'onboardingStatusProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$onboardingStatusHash();

  @$internal
  @override
  OnboardingStatus create() => OnboardingStatus();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$onboardingStatusHash() => r'675df8c58c39276089f8e7112521b75c762cc952';

/// Drives the router's onboarding guard.

abstract class _$OnboardingStatus extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// True while an onboarded user re-runs the steps from "Edit plan"
/// (SET-1). Lets the guard allow onboarding routes until the summary.

@ProviderFor(PlanEditing)
final planEditingProvider = PlanEditingProvider._();

/// True while an onboarded user re-runs the steps from "Edit plan"
/// (SET-1). Lets the guard allow onboarding routes until the summary.
final class PlanEditingProvider extends $NotifierProvider<PlanEditing, bool> {
  /// True while an onboarded user re-runs the steps from "Edit plan"
  /// (SET-1). Lets the guard allow onboarding routes until the summary.
  PlanEditingProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'planEditingProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$planEditingHash();

  @$internal
  @override
  PlanEditing create() => PlanEditing();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$planEditingHash() => r'c92ba4e11f036e978698e0ed244b4d639e60aab5';

/// True while an onboarded user re-runs the steps from "Edit plan"
/// (SET-1). Lets the guard allow onboarding routes until the summary.

abstract class _$PlanEditing extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
