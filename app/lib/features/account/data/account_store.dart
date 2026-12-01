import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'account_store.g.dart';

/// Minimal key-value storage, so tests can swap the platform keystore for
/// memory.
abstract interface class KeyValueStore {
  Future<String?> read(String key);
  Future<void> write(String key, String? value);
}

/// Android Keystore / iOS Keychain backed storage for tokens.
class SecureKeyValueStore implements KeyValueStore {
  const SecureKeyValueStore();

  static const _storage = FlutterSecureStorage();

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String? value) => value == null
      ? _storage.delete(key: key)
      : _storage.write(key: key, value: value);
}

class MemoryKeyValueStore implements KeyValueStore {
  final Map<String, String> values = {};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String? value) async =>
      value == null ? values.remove(key) : values[key] = value;
}

/// A signed-in account on this device.
class AccountSession {
  const AccountSession({
    required this.email,
    required this.accessToken,
    required this.refreshToken,
  });

  final String email;
  final String accessToken;
  final String refreshToken;
}

/// Tokens, sync cursor and server address. Tokens only ever live in the
/// secure store, never in Drift or logs.
class AccountStore {
  AccountStore(this._kv);

  final KeyValueStore _kv;

  static const _email = 'account.email';
  static const _access = 'account.access';
  static const _refresh = 'account.refresh';
  static const _cursor = 'sync.cursor';
  static const _lastSync = 'sync.last';
  static const _server = 'api.server';
  static const _owner = 'sync.owner';

  Future<AccountSession?> session() async {
    final email = await _kv.read(_email);
    final access = await _kv.read(_access);
    final refresh = await _kv.read(_refresh);
    if (email == null || access == null || refresh == null) return null;
    return AccountSession(
      email: email,
      accessToken: access,
      refreshToken: refresh,
    );
  }

  Future<void> saveSession(AccountSession s) async {
    await _kv.write(_email, s.email);
    await _kv.write(_access, s.accessToken);
    await _kv.write(_refresh, s.refreshToken);
  }

  Future<void> saveTokens(String access, String refresh) async {
    await _kv.write(_access, access);
    await _kv.write(_refresh, refresh);
  }

  /// Signs out on this device. Local data stays (offline-first).
  Future<void> clear() async {
    for (final k in [_email, _access, _refresh, _cursor, _lastSync]) {
      await _kv.write(k, null);
    }
  }

  Future<String> cursor() async => await _kv.read(_cursor) ?? '0';
  Future<void> setCursor(String c) => _kv.write(_cursor, c);

  Future<DateTime?> lastSync() async {
    final v = await _kv.read(_lastSync);
    return v == null ? null : DateTime.tryParse(v);
  }

  Future<void> setLastSync(DateTime t) =>
      _kv.write(_lastSync, t.toUtc().toIso8601String());

  /// The account this phone's data was last synced with. Kept after sign
  /// out, so signing into a *different* account can ask before mixing data.
  Future<String?> dataOwner() => _kv.read(_owner);
  Future<void> setDataOwner(String email) => _kv.write(_owner, email);

  /// Dev builds can point at a laptop on the LAN; null = flavor default.
  Future<String?> serverUrl() => _kv.read(_server);
  Future<void> setServerUrl(String? url) => _kv.write(_server, url);
}

@Riverpod(keepAlive: true)
KeyValueStore keyValueStore(Ref ref) => const SecureKeyValueStore();

@Riverpod(keepAlive: true)
AccountStore accountStore(Ref ref) =>
    AccountStore(ref.watch(keyValueStoreProvider));
