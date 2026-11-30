// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'onboarding_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The in-progress onboarding answers. Kept alive across the step routes.

@ProviderFor(OnboardingController)
final onboardingControllerProvider = OnboardingControllerProvider._();

/// The in-progress onboarding answers. Kept alive across the step routes.
final class OnboardingControllerProvider
    extends $NotifierProvider<OnboardingController, OnboardingDraft> {
  /// The in-progress onboarding answers. Kept alive across the step routes.
  OnboardingControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'onboardingControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$onboardingControllerHash();

  @$internal
  @override
  OnboardingController create() => OnboardingController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(OnboardingDraft value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<OnboardingDraft>(value),
    );
  }
}

String _$onboardingControllerHash() =>
    r'fef41763162c0a29ae03f2dd238b876d568c01b6';

/// The in-progress onboarding answers. Kept alive across the step routes.

abstract class _$OnboardingController extends $Notifier<OnboardingDraft> {
  OnboardingDraft build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<OnboardingDraft, OnboardingDraft>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<OnboardingDraft, OnboardingDraft>,
              OnboardingDraft,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The plan for the current draft, or null while the draft is incomplete.

@ProviderFor(planPreview)
final planPreviewProvider = PlanPreviewProvider._();

/// The plan for the current draft, or null while the draft is incomplete.

final class PlanPreviewProvider
    extends $FunctionalProvider<PlanPreview?, PlanPreview?, PlanPreview?>
    with $Provider<PlanPreview?> {
  /// The plan for the current draft, or null while the draft is incomplete.
  PlanPreviewProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'planPreviewProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$planPreviewHash();

  @$internal
  @override
  $ProviderElement<PlanPreview?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  PlanPreview? create(Ref ref) {
    return planPreview(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PlanPreview? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PlanPreview?>(value),
    );
  }
}

String _$planPreviewHash() => r'f848bd180fabdba1224a9dfc61c6f49f877807e8';
