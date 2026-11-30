// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'consents_screen.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(activeConsents)
final activeConsentsProvider = ActiveConsentsProvider._();

final class ActiveConsentsProvider
    extends
        $FunctionalProvider<
          AsyncValue<Set<String>>,
          Set<String>,
          Stream<Set<String>>
        >
    with $FutureModifier<Set<String>>, $StreamProvider<Set<String>> {
  ActiveConsentsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'activeConsentsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$activeConsentsHash();

  @$internal
  @override
  $StreamProviderElement<Set<String>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<Set<String>> create(Ref ref) {
    return activeConsents(ref);
  }
}

String _$activeConsentsHash() => r'587bfef8eb63397e30a120cb84c4950e4a6595fa';
