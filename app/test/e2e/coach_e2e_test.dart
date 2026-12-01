// End-to-end coach against a real running API (FastAPI + Postgres). Without
// a Gemini key the server uses its labelled demo provider.
//
// Off by default. Start the backend (see backend/README.md), then:
//   $env:VYTOR_E2E_API = 'http://127.0.0.1:8000'; flutter test test/e2e
@Tags(['e2e'])
library;

import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vytor_ai/core/storage/app_database.dart';
import 'package:vytor_ai/features/account/data/account_store.dart';
import 'package:vytor_ai/features/account/data/api_client.dart';
import 'package:vytor_ai/features/account/data/sync_service.dart';
import 'package:vytor_ai/features/assistant/data/coach_api.dart';
import 'package:vytor_ai/features/profile/data/profile_repository.dart';
import 'package:vytor_ai/features/settings/data/settings_repository.dart';

import '../helpers/onboarding_fixtures.dart';

void main() {
  final api = Platform.environment['VYTOR_E2E_API'];
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test(
    'coach: refused before consent, answers after consent is synced',
    skip: api == null,
    () async {
      final email =
          'e2e-ai-${DateTime.now().microsecondsSinceEpoch}@example.com';
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await SettingsRepository(db).loadThemeSettings();
      final profiles = ProfileRepository(db);
      await profiles.saveOnboarding(j1, deficitPct: 15);

      final store = AccountStore(MemoryKeyValueStore());
      final client = ApiClient(baseUrl: api!, store: store);
      await client.authenticate(
        email,
        'e2e correct horse battery',
        create: true,
      );
      await SyncService(db, client, store).run();

      final coach = HttpCoachApi(client);
      await expectLater(
        coach.chat('hello'),
        throwsA(
          isA<ApiException>().having((e) => e.code, 'code', 'consent_required'),
        ),
      );

      await profiles.setConsent('ai_profile_use', granted: true);
      await SyncService(db, client, store).run();
      final first = await coach.chat('How should I start?');
      expect(first.reply, isNotEmpty);
      expect(first.conversationId, isNotEmpty);

      final second = await coach.chat(
        'My knee hurts when I squat',
        conversationId: first.conversationId,
      );
      expect(second.conversationId, first.conversationId);
      expect(second.reply, contains('doctor'), reason: 'pain gets a referral');

      await client.deleteAccount();
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
