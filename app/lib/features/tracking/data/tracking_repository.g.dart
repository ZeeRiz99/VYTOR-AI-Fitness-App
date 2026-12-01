// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'tracking_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(trackingRepository)
final trackingRepositoryProvider = TrackingRepositoryProvider._();

final class TrackingRepositoryProvider
    extends
        $FunctionalProvider<
          TrackingRepository,
          TrackingRepository,
          TrackingRepository
        >
    with $Provider<TrackingRepository> {
  TrackingRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'trackingRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$trackingRepositoryHash();

  @$internal
  @override
  $ProviderElement<TrackingRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  TrackingRepository create(Ref ref) {
    return trackingRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TrackingRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TrackingRepository>(value),
    );
  }
}

String _$trackingRepositoryHash() =>
    r'd9ff0deeeac517c1bf71c83408aabd59e88a9de9';

@ProviderFor(waterToday)
final waterTodayProvider = WaterTodayProvider._();

final class WaterTodayProvider
    extends $FunctionalProvider<AsyncValue<int>, int, Stream<int>>
    with $FutureModifier<int>, $StreamProvider<int> {
  WaterTodayProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'waterTodayProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$waterTodayHash();

  @$internal
  @override
  $StreamProviderElement<int> $createElement($ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<int> create(Ref ref) {
    return waterToday(ref);
  }
}

String _$waterTodayHash() => r'2d4ddcaf64583c629cc81b390e309c761710d9a0';

@ProviderFor(weighIns)
final weighInsProvider = WeighInsProvider._();

final class WeighInsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<WeighIn>>,
          List<WeighIn>,
          Stream<List<WeighIn>>
        >
    with $FutureModifier<List<WeighIn>>, $StreamProvider<List<WeighIn>> {
  WeighInsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'weighInsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$weighInsHash();

  @$internal
  @override
  $StreamProviderElement<List<WeighIn>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<WeighIn>> create(Ref ref) {
    return weighIns(ref);
  }
}

String _$weighInsHash() => r'f74356e553fe699b39feb8ec5ccb30b8952fe034';

@ProviderFor(tapeEntries)
final tapeEntriesProvider = TapeEntriesProvider._();

final class TapeEntriesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<TapeEntry>>,
          List<TapeEntry>,
          Stream<List<TapeEntry>>
        >
    with $FutureModifier<List<TapeEntry>>, $StreamProvider<List<TapeEntry>> {
  TapeEntriesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'tapeEntriesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$tapeEntriesHash();

  @$internal
  @override
  $StreamProviderElement<List<TapeEntry>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<TapeEntry>> create(Ref ref) {
    return tapeEntries(ref);
  }
}

String _$tapeEntriesHash() => r'cc2f847e24f343a4a88ff24eb1ae4eef5fc85eb3';
