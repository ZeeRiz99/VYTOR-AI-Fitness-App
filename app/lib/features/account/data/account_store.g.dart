// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'account_store.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(keyValueStore)
final keyValueStoreProvider = KeyValueStoreProvider._();

final class KeyValueStoreProvider
    extends $FunctionalProvider<KeyValueStore, KeyValueStore, KeyValueStore>
    with $Provider<KeyValueStore> {
  KeyValueStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'keyValueStoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$keyValueStoreHash();

  @$internal
  @override
  $ProviderElement<KeyValueStore> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  KeyValueStore create(Ref ref) {
    return keyValueStore(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(KeyValueStore value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<KeyValueStore>(value),
    );
  }
}

String _$keyValueStoreHash() => r'8fefb9c73cced671900c3c7e25088db33c596f9b';

@ProviderFor(accountStore)
final accountStoreProvider = AccountStoreProvider._();

final class AccountStoreProvider
    extends $FunctionalProvider<AccountStore, AccountStore, AccountStore>
    with $Provider<AccountStore> {
  AccountStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'accountStoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$accountStoreHash();

  @$internal
  @override
  $ProviderElement<AccountStore> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AccountStore create(Ref ref) {
    return accountStore(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AccountStore value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AccountStore>(value),
    );
  }
}

String _$accountStoreHash() => r'5bcb538a4ba51460328549197fbf81b177fb0717';
