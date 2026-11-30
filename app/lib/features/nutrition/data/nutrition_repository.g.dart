// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'nutrition_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(nutritionRepository)
final nutritionRepositoryProvider = NutritionRepositoryProvider._();

final class NutritionRepositoryProvider
    extends
        $FunctionalProvider<
          NutritionRepository,
          NutritionRepository,
          NutritionRepository
        >
    with $Provider<NutritionRepository> {
  NutritionRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'nutritionRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$nutritionRepositoryHash();

  @$internal
  @override
  $ProviderElement<NutritionRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  NutritionRepository create(Ref ref) {
    return nutritionRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(NutritionRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<NutritionRepository>(value),
    );
  }
}

String _$nutritionRepositoryHash() =>
    r'f64d0448f85d2d1f7e854181e594edb3aaa4e389';

/// This week's meal plan, generated on first read. Null before onboarding.

@ProviderFor(currentMealPlan)
final currentMealPlanProvider = CurrentMealPlanProvider._();

/// This week's meal plan, generated on first read. Null before onboarding.

final class CurrentMealPlanProvider
    extends
        $FunctionalProvider<
          AsyncValue<NutritionPlanView?>,
          NutritionPlanView?,
          Stream<NutritionPlanView?>
        >
    with
        $FutureModifier<NutritionPlanView?>,
        $StreamProvider<NutritionPlanView?> {
  /// This week's meal plan, generated on first read. Null before onboarding.
  CurrentMealPlanProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'currentMealPlanProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$currentMealPlanHash();

  @$internal
  @override
  $StreamProviderElement<NutritionPlanView?> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<NutritionPlanView?> create(Ref ref) {
    return currentMealPlan(ref);
  }
}

String _$currentMealPlanHash() => r'0dc68becf64e44f8f73340f978bba064d30ae4e7';

@ProviderFor(groceryChecks)
final groceryChecksProvider = GroceryChecksFamily._();

final class GroceryChecksProvider
    extends
        $FunctionalProvider<
          AsyncValue<Set<String>>,
          Set<String>,
          Stream<Set<String>>
        >
    with $FutureModifier<Set<String>>, $StreamProvider<Set<String>> {
  GroceryChecksProvider._({
    required GroceryChecksFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'groceryChecksProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$groceryChecksHash();

  @override
  String toString() {
    return r'groceryChecksProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<Set<String>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<Set<String>> create(Ref ref) {
    final argument = this.argument as String;
    return groceryChecks(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is GroceryChecksProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$groceryChecksHash() => r'e15f64b994d8e7c0f70a96d0267a4c155ab91e13';

final class GroceryChecksFamily extends $Family
    with $FunctionalFamilyOverride<Stream<Set<String>>, String> {
  GroceryChecksFamily._()
    : super(
        retry: null,
        name: r'groceryChecksProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  GroceryChecksProvider call(String weekKey) =>
      GroceryChecksProvider._(argument: weekKey, from: this);

  @override
  String toString() => r'groceryChecksProvider';
}
