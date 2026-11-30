import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/app.dart';
import 'package:vytor_ai/core/constants/env.dart';
import 'package:vytor_ai/core/network/dio_client.dart';
import 'package:vytor_ai/core/storage/app_database.dart';
import 'package:vytor_ai/core/storage/database_provider.dart';
import 'package:vytor_ai/core/theme/theme_controller.dart';
import 'package:vytor_ai/core/theme/theme_settings.dart';
import 'package:vytor_ai/features/onboarding/application/onboarding_status.dart';
import 'package:vytor_ai/features/profile/data/profile_repository.dart';
import 'package:vytor_ai/features/settings/data/settings_repository.dart';

/// Shared start-up for every flavor.
Future<void> bootstrap(Env env) async {
  WidgetsFlutterBinding.ensureInitialized();

  // Fonts are bundled in assets/fonts; never download at runtime.
  GoogleFonts.config.allowRuntimeFetching = false;
  LicenseRegistry.addLicense(_fontLicenses);

  final db = AppDatabase();
  // Read the theme before the first frame so it never flashes the wrong one.
  var settings = ThemeSettings.defaults;
  var onboarded = false;
  try {
    settings = await SettingsRepository(db).loadThemeSettings();
    // Same idea for the router guard: no flash of Welcome for returning users.
    onboarded = await ProfileRepository(db).isOnboarded();
  } on Exception catch (e, s) {
    developer.log(
      'Settings load failed',
      name: 'boot',
      error: e,
      stackTrace: s,
    );
  }

  runApp(
    ProviderScope(
      overrides: [
        envProvider.overrideWithValue(env),
        appDatabaseProvider.overrideWithValue(db),
        initialThemeSettingsProvider.overrideWithValue(settings),
        initialOnboardedProvider.overrideWithValue(onboarded),
      ],
      child: const VytorApp(),
    ),
  );
}

Stream<LicenseEntry> _fontLicenses() async* {
  for (final (family, file) in [('Sora', 'sora'), ('Inter', 'inter')]) {
    final text = await rootBundle.loadString('assets/fonts/OFL-$file.txt');
    yield LicenseEntryWithLineBreaks([family], text);
  }
  // CC0 needs no attribution, but crediting photographers is good practice.
  yield const LicenseEntryWithLineBreaks(
    ['Photos (StockSnap, CC0 1.0)'],
    '''
Hero and onboarding photos by Bruce Mars, Scott Webb, Matt Moloney and Direct Media,
via StockSnap.io, dedicated to the public domain under CC0 1.0 Universal.
https://creativecommons.org/publicdomain/zero/1.0/''',
  );
}
