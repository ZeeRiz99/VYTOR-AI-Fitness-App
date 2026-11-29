/// Build flavor. Selected by the entry point (main_dev.dart / main_prod.dart).
enum Flavor { dev, prod }

/// Compile-time configuration. Nothing secret lives here: the app never
/// holds API keys (Gemini is called only from the backend).
///
/// Override per build with `--dart-define=API_BASE_URL=...`.
class Env {
  const Env({required this.flavor, required this.apiBaseUrl});

  factory Env.dev() => const Env(
    flavor: Flavor.dev,
    // 10.0.2.2 = the host machine from the Android emulator. On a physical
    // phone pass the laptop's LAN IP with --dart-define.
    apiBaseUrl: String.fromEnvironment(
      'API_BASE_URL',
      defaultValue: 'http://10.0.2.2:8000',
    ),
  );

  factory Env.prod() => const Env(
    flavor: Flavor.prod,
    apiBaseUrl: String.fromEnvironment(
      'API_BASE_URL',
      defaultValue: 'https://api.vytor.app',
    ),
  );

  final Flavor flavor;
  final String apiBaseUrl;

  bool get isDev => flavor == Flavor.dev;
}
