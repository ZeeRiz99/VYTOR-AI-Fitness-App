import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/features/account/application/account_controller.dart';
import 'package:vytor_ai/features/account/data/account_store.dart';
import 'package:vytor_ai/features/account/data/api_client.dart';
import 'package:vytor_ai/features/assistant/application/coach_controller.dart';
import 'package:vytor_ai/features/assistant/data/coach_api.dart';
import 'package:vytor_ai/features/assistant/presentation/assistant_screen.dart';
import 'package:vytor_ai/features/profile/presentation/screens/consents_screen.dart';

import '../../helpers/pump_themed.dart';

/// Scripted coach: each call takes the next answer (or error).
class FakeCoachApi implements CoachApi {
  FakeCoachApi(this.answers);

  final List<Object> answers;
  final sent = <(String, String?)>[];

  @override
  Future<CoachReply> chat(String message, {String? conversationId}) async {
    sent.add((message, conversationId));
    final next = answers.removeAt(0);
    if (next is ApiException) throw next;
    return next as CoachReply;
  }
}

class SignedInAccount extends AccountController {
  int syncs = 0;

  @override
  AccountState build() => const AccountState(email: 'ayesha@example.com');

  @override
  Future<void> syncNow() async => syncs++;
}

class SignedOutAccount extends AccountController {
  @override
  AccountState build() => const AccountState();
}

const reply = CoachReply(
  conversationId: 'c1',
  reply: 'Your target is an estimate from your height, weight and activity.',
  suggestions: ['How much protein?'],
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(useBundledFonts);

  List<Override> overrides({
    required AccountController Function() account,
    Set<String> consents = const {'ai_profile_use'},
    CoachApi? api,
  }) => [
    keyValueStoreProvider.overrideWithValue(MemoryKeyValueStore()),
    accountControllerProvider.overrideWith(account),
    activeConsentsProvider.overrideWith((ref) => Stream.value(consents)),
    if (api != null) coachApiProvider.overrideWith((ref) async => api),
  ];

  testWidgets('signed out: asks to sign in, no chat', (tester) async {
    await pumpThemed(
      tester,
      const AssistantScreen(),
      combo: allThemes.first,
      overrides: overrides(account: SignedOutAccount.new),
    );
    await tester.pumpAndSettle();
    expect(find.text('Sign in to use the coach'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('signed in without consent: explains what is shared', (
    tester,
  ) async {
    await pumpThemed(
      tester,
      const AssistantScreen(),
      combo: allThemes.first,
      overrides: overrides(account: SignedInAccount.new, consents: const {}),
    );
    await tester.pumpAndSettle();
    expect(find.text('Allow the coach to use your profile?'), findsOneWidget);
    expect(find.textContaining('never'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('chat: starter question gets a labelled answer + follow-ups', (
    tester,
  ) async {
    final api = FakeCoachApi([
      reply,
      const CoachReply(conversationId: 'c1', reply: 'About 120 g a day.'),
    ]);
    await pumpThemed(
      tester,
      const AssistantScreen(),
      combo: allThemes[3],
      overrides: overrides(account: SignedInAccount.new, api: api),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('not medical advice'), findsOneWidget);

    await tester.tap(find.text(AssistantScreen.starters.first));
    await tester.pumpAndSettle();
    expect(find.text(reply.reply), findsOneWidget);
    expect(find.text('AI-generated · estimates'), findsOneWidget);
    expect(find.text(AssistantScreen.starters.first), findsOneWidget);

    // Follow-up chip continues the same conversation.
    await tester.tap(find.text('How much protein?'));
    await tester.pumpAndSettle();
    expect(find.text('About 120 g a day.'), findsOneWidget);
    expect(api.sent.last, ('How much protein?', 'c1'));
  });

  testWidgets('consent not yet synced: syncs once and retries', (tester) async {
    final account = SignedInAccount();
    final api = FakeCoachApi([
      const ApiException('consent_required', 'x', status: 403),
      const CoachReply(conversationId: 'c2', reply: 'Hi!', demo: true),
    ]);
    await pumpThemed(
      tester,
      const AssistantScreen(),
      combo: allThemes.first,
      overrides: overrides(account: () => account, api: api),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'hello');
    await tester.tap(find.byTooltip('Send'));
    await tester.pumpAndSettle();
    expect(account.syncs, 1);
    expect(find.text('Hi!'), findsOneWidget);
    expect(find.text('Demo AI · estimates'), findsOneWidget);
  });

  testWidgets('offline: plain message, the question stays visible', (
    tester,
  ) async {
    final api = FakeCoachApi([const ApiException('offline', 'x')]);
    await pumpThemed(
      tester,
      const AssistantScreen(),
      combo: allThemes.first,
      overrides: overrides(account: SignedInAccount.new, api: api),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'meal idea?');
    await tester.tap(find.byTooltip('Send'));
    await tester.pumpAndSettle();
    expect(find.textContaining("You're offline"), findsOneWidget);
    expect(find.text('meal idea?'), findsOneWidget);
  });

  for (final combo in allThemes) {
    testWidgets('no overflow at 360 dp, 1.3x text, ${themeName(combo)}', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpThemed(
        tester,
        const AssistantScreen(),
        combo: combo,
        size: const Size(360, 740),
        overrides: overrides(
          account: SignedInAccount.new,
          api: FakeCoachApi([reply]),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(AssistantScreen.starters[1]));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
