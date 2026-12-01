// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'coach_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The coach API for the signed-in account.

@ProviderFor(coachApi)
final coachApiProvider = CoachApiProvider._();

/// The coach API for the signed-in account.

final class CoachApiProvider
    extends
        $FunctionalProvider<AsyncValue<CoachApi>, CoachApi, FutureOr<CoachApi>>
    with $FutureModifier<CoachApi>, $FutureProvider<CoachApi> {
  /// The coach API for the signed-in account.
  CoachApiProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'coachApiProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$coachApiHash();

  @$internal
  @override
  $FutureProviderElement<CoachApi> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<CoachApi> create(Ref ref) {
    return coachApi(ref);
  }
}

String _$coachApiHash() => r'72aff34ee3990a91659aa6d47bd2ce19ddbb733b';

/// One chat thread for this app session. History lives on the server
/// (deleted with the account, included in the export).

@ProviderFor(CoachController)
final coachControllerProvider = CoachControllerProvider._();

/// One chat thread for this app session. History lives on the server
/// (deleted with the account, included in the export).
final class CoachControllerProvider
    extends $NotifierProvider<CoachController, CoachState> {
  /// One chat thread for this app session. History lives on the server
  /// (deleted with the account, included in the export).
  CoachControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'coachControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$coachControllerHash();

  @$internal
  @override
  CoachController create() => CoachController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CoachState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CoachState>(value),
    );
  }
}

String _$coachControllerHash() => r'0aff5e7730b66d684870b6316857c6a143650b11';

/// One chat thread for this app session. History lives on the server
/// (deleted with the account, included in the export).

abstract class _$CoachController extends $Notifier<CoachState> {
  CoachState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<CoachState, CoachState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<CoachState, CoachState>,
              CoachState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
