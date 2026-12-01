import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/features/account/application/account_controller.dart';
import 'package:vytor_ai/features/account/data/account_store.dart';
import 'package:vytor_ai/features/account/presentation/account_screen.dart';
import 'package:vytor_ai/features/tracking/data/tracking_repository.dart';

import '../../helpers/pump_themed.dart';
import 'sync_service_test.dart' show FakeServer, device, sameDeviceOn;

class _Switching extends AccountController {
  @override
  AccountState build() => const AccountState(
    email: 'b@example.com',
    switchingFrom: 'a@example.com',
  );
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test(
    "replace: this phone's synced data is removed, B's is downloaded",
    () async {
      final serverA = FakeServer();
      final (db, syncA) = await device(serverA);
      addTearDown(db.close);
      await TrackingRepository(db).addWater();
      await syncA.run();

      // Account B already has data (from B's other phone).
      final serverB = FakeServer();
      final (other, syncOther) = await device(serverB);
      addTearDown(other.close);
      await TrackingRepository(other).addWater(ml: 500);
      await syncOther.run();

      final syncB = sameDeviceOn(db, syncA.store, serverB);
      await syncB.prepareForNewAccount(keepLocal: false);
      final report = await syncB.run();
      expect(report.pushed, 0, reason: "A's data is not sent to B");
      final water = await db.select(db.waterLogs).get();
      expect(water.map((w) => w.ml), [500]);
      expect(
        serverB.rows.keys.where((k) => k.startsWith('water_logs')),
        hasLength(1),
      );
    },
  );

  test(
    'keep: every row on this phone is uploaded to the new account',
    () async {
      final serverA = FakeServer();
      final (db, syncA) = await device(serverA);
      addTearDown(db.close);
      await TrackingRepository(db).addWater();
      await TrackingRepository(db).addWater();
      await syncA.run();
      expect((await syncA.run()).pushed, 0, reason: 'all clean for A');

      final serverB = FakeServer();
      final syncB = sameDeviceOn(db, syncA.store, serverB);
      await syncB.prepareForNewAccount(keepLocal: true);
      expect((await syncB.run()).pushed, 2);
    },
  );

  testWidgets('switch card explains both choices', (tester) async {
    await pumpThemed(
      tester,
      const AccountScreen(),
      combo: allThemes.first,
      overrides: [
        keyValueStoreProvider.overrideWithValue(MemoryKeyValueStore()),
        accountControllerProvider.overrideWith(_Switching.new),
      ],
    );
    await tester.pumpAndSettle();
    expect(
      find.text('This phone has data from another account'),
      findsOneWidget,
    );
    expect(find.textContaining('a@example.com'), findsOneWidget);
    expect(find.text('Use the new account’s data'), findsOneWidget);
    expect(find.text('Keep this phone’s data'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });
}
