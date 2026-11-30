// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'workout_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(workoutRepository)
final workoutRepositoryProvider = WorkoutRepositoryProvider._();

final class WorkoutRepositoryProvider
    extends
        $FunctionalProvider<
          WorkoutRepository,
          WorkoutRepository,
          WorkoutRepository
        >
    with $Provider<WorkoutRepository> {
  WorkoutRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'workoutRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$workoutRepositoryHash();

  @$internal
  @override
  $ProviderElement<WorkoutRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  WorkoutRepository create(Ref ref) {
    return workoutRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(WorkoutRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<WorkoutRepository>(value),
    );
  }
}

String _$workoutRepositoryHash() => r'bd5a6c25aad91f666b7d32e4863eb06026ea0248';

/// This week's plan, generated on first read. Null before onboarding.

@ProviderFor(currentPlan)
final currentPlanProvider = CurrentPlanProvider._();

/// This week's plan, generated on first read. Null before onboarding.

final class CurrentPlanProvider
    extends
        $FunctionalProvider<AsyncValue<PlanView?>, PlanView?, Stream<PlanView?>>
    with $FutureModifier<PlanView?>, $StreamProvider<PlanView?> {
  /// This week's plan, generated on first read. Null before onboarding.
  CurrentPlanProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'currentPlanProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$currentPlanHash();

  @$internal
  @override
  $StreamProviderElement<PlanView?> $createElement($ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<PlanView?> create(Ref ref) {
    return currentPlan(ref);
  }
}

String _$currentPlanHash() => r'dd8b7f18384ef939e630e767ce5b4c559e51274c';

@ProviderFor(sessionsThisWeek)
final sessionsThisWeekProvider = SessionsThisWeekProvider._();

final class SessionsThisWeekProvider
    extends $FunctionalProvider<AsyncValue<int>, int, Stream<int>>
    with $FutureModifier<int>, $StreamProvider<int> {
  SessionsThisWeekProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sessionsThisWeekProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sessionsThisWeekHash();

  @$internal
  @override
  $StreamProviderElement<int> $createElement($ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<int> create(Ref ref) {
    return sessionsThisWeek(ref);
  }
}

String _$sessionsThisWeekHash() => r'88d2649d2744dadb0db8edc6768a98955bbfead8';

@ProviderFor(sessionView)
final sessionViewProvider = SessionViewFamily._();

final class SessionViewProvider
    extends
        $FunctionalProvider<
          AsyncValue<SessionView?>,
          SessionView?,
          Stream<SessionView?>
        >
    with $FutureModifier<SessionView?>, $StreamProvider<SessionView?> {
  SessionViewProvider._({
    required SessionViewFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'sessionViewProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$sessionViewHash();

  @override
  String toString() {
    return r'sessionViewProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<SessionView?> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<SessionView?> create(Ref ref) {
    final argument = this.argument as String;
    return sessionView(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is SessionViewProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$sessionViewHash() => r'bdbf42e49384fb0b4f6f3f8df3d2d2887c739748';

final class SessionViewFamily extends $Family
    with $FunctionalFamilyOverride<Stream<SessionView?>, String> {
  SessionViewFamily._()
    : super(
        retry: null,
        name: r'sessionViewProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  SessionViewProvider call(String sessionId) =>
      SessionViewProvider._(argument: sessionId, from: this);

  @override
  String toString() => r'sessionViewProvider';
}
