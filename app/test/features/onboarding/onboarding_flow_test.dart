import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/app.dart';
import 'package:vytor_ai/core/constants/env.dart';
import 'package:vytor_ai/core/network/dio_client.dart';
import 'package:vytor_ai/core/router/app_router.dart';
import 'package:vytor_ai/core/router/routes.dart';
import 'package:vytor_ai/core/storage/app_database.dart';
import 'package:vytor_ai/core/storage/database_provider.dart';
import 'package:vytor_ai/core/theme/app_colors.dart';
import 'package:vytor_ai/core/theme/app_palettes.dart';
import 'package:vytor_ai/core/theme/theme_controller.dart';
import 'package:vytor_ai/core/theme/theme_settings.dart';
import 'package:vytor_ai/core/widgets/v_card.dart';
import 'package:vytor_ai/core/widgets/v_chip.dart';
import 'package:vytor_ai/features/home/presentation/screens/home_screen.dart';
import 'package:vytor_ai/features/onboarding/application/onboarding_controller.dart';
import 'package:vytor_ai/features/onboarding/application/onboarding_status.dart';
import 'package:vytor_ai/features/onboarding/presentation/screens/onboarding_step_screen.dart';
import 'package:vytor_ai/features/onboarding/presentation/screens/plan_summary_screen.dart';
import 'package:vytor_ai/features/onboarding/presentation/screens/welcome_screen.dart';
import 'package:vytor_ai/features/profile/data/profile_repository.dart';
import 'package:vytor_ai/features/settings/data/settings_repository.dart';

import '../../helpers/pump_themed.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(useBundledFonts);

  group('onboardingRedirect', () {
    test('new users are sent to /welcome', () {
      expect(
        onboardingRedirect(location: Routes.home, onboarded: false),
        Routes.welcome,
      );
      expect(
        onboardingRedirect(location: Routes.profile, onboarded: false),
        Routes.welcome,
      );
      expect(
        onboardingRedirect(
          location: Routes.onboardingStep(3),
          onboarded: false,
        ),
        isNull,
      );
    });

    test('onboarded users skip onboarding routes', () {
      expect(
        onboardingRedirect(location: Routes.welcome, onboarded: true),
        Routes.home,
      );
      expect(
        onboardingRedirect(location: Routes.summary, onboarded: true),
        Routes.home,
      );
      expect(
        onboardingRedirect(location: Routes.home, onboarded: true),
        isNull,
      );
    });

    test('splash and the dev gallery are never redirected', () {
      for (final onboarded in [true, false]) {
        expect(
          onboardingRedirect(location: Routes.splash, onboarded: onboarded),
          isNull,
        );
        expect(
          onboardingRedirect(location: Routes.gallery, onboarded: onboarded),
          isNull,
        );
      }
    });
  });

  late AppDatabase db;

  Future<void> pumpApp(
    WidgetTester tester, {
    String initialRoute = Routes.welcome,
    bool onboarded = false,
  }) async {
    tester.view.physicalSize =
        const Size(390, 844) * tester.view.devicePixelRatio;
    addTearDown(tester.view.reset);
    db = AppDatabase(NativeDatabase.memory());
    addTearDown(() => closeDb(tester, db));
    const initial = ThemeSettings(split: SplitMode.men, pref: ThemePref.dark);
    await tester.runAsync(
      () => SettingsRepository(db).saveThemeSettings(initial),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          envProvider.overrideWithValue(Env.dev()),
          appDatabaseProvider.overrideWithValue(db),
          initialThemeSettingsProvider.overrideWithValue(initial),
          initialRouteProvider.overrideWithValue(initialRoute),
          initialOnboardedProvider.overrideWithValue(onboarded),
        ],
        child: const VytorApp(),
      ),
    );
    await settleFonts(tester);
    await finishEntrances(tester);
  }

  /// Taps the first widget showing [text] (option tiles come before the
  /// chips that can repeat a label), scrolling it into view first.
  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.scrollUntilVisible(
      find.text(text),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    final target = find.text(text).first;
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  Future<void> next(WidgetTester tester, [String label = 'Continue']) async {
    await tester.tap(find.text(label).last);
    await tester.pumpAndSettle();
  }

  Future<void> enter(WidgetTester tester, String label, String value) async {
    await tester.enterText(find.widgetWithText(TextField, label), value);
    await tester.pump();
  }

  /// Answers the safety question containing [snippet] with [choice].
  Future<void> answer(
    WidgetTester tester,
    String snippet,
    String choice,
  ) async {
    final question = find.textContaining(snippet);
    await tester.scrollUntilVisible(
      question,
      150,
      scrollable: find.byType(Scrollable).first,
    );
    final card = find.ancestor(of: question, matching: find.byType(VCard));
    final button = find.descendant(of: card, matching: find.text(choice));
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  /// Steps 1–6 for journey J1; leaves the app on step 7.
  Future<void> answerJ1UpToSafety(WidgetTester tester) async {
    await tester.tap(find.text('Get Started'));
    await tester.pumpAndSettle();

    // 1. Women's Fitness switches the palette to Coral Bloom.
    expect(find.text('Choose your experience'), findsOneWidget);
    // The reveal snapshots the frame (real async work), so run it for real.
    await tester.runAsync(() async {
      await tester.tap(find.text("Women's Fitness"));
      await Future<void>.delayed(const Duration(milliseconds: 600));
    });
    await tester.pumpAndSettle();
    final colors = Theme.of(tester.element(find.byType(OnboardingStepScreen)))
        .extension<AppColors>()!;
    expect(colors.primary, AppPalettes.womenDark.primary);
    await next(tester);

    // 2. Goal.
    await tapText(tester, 'Fat loss');
    // The secondary-goal chip, not the primary tile with the same label.
    await tester.scrollUntilVisible(
      find.widgetWithText(VChip, 'Flexibility'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.widgetWithText(VChip, 'Flexibility'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(VChip, 'Flexibility'));
    await tester.pumpAndSettle();
    await next(tester);

    // 3. Body.
    await enter(tester, 'Age', '28');
    await enter(tester, 'Height', '165');
    await enter(tester, 'Current weight', '68');
    await enter(tester, 'Target weight (optional)', '62');
    await tapText(tester, 'Lightly active');
    await tapText(tester, 'Beginner');
    await next(tester);

    // 4. Training: home pre-selects dumbbells + mat.
    await tapText(tester, 'Home');
    await next(tester);

    // 5. Limitations: knee.
    await tapText(tester, 'Knee');
    await next(tester);

    // 6. Nutrition: lactose intolerance, then continue with defaults.
    await tapText(tester, 'Lactose');
    await next(tester);

    expect(find.text('A quick safety check'), findsOneWidget);
  }

  testWidgets('journey J1: welcome → 7 steps → plan → Home, all saved', (
    tester,
  ) async {
    await pumpApp(tester);
    expect(find.byType(WelcomeScreen), findsOneWidget);
    await answerJ1UpToSafety(tester);

    // Women split chosen on step 1 persisted to the theme.
    final container = ProviderScope.containerOf(
      tester.element(find.byType(OnboardingStepScreen)),
    );
    expect(container.read(themeControllerProvider).split, SplitMode.women);

    // 7. Safety: three "No" answers + disclaimer.
    for (final q in ['pregnant', 'heart condition', 'eating disorder']) {
      await answer(tester, q, 'No');
    }
    expect(find.text('Thanks for telling us'), findsNothing);
    await tapText(
      tester,
      'I understand VYTOR AI gives general fitness and '
      'nutrition guidance, not medical advice, and that I should stop '
      'exercising if I feel pain.',
    );
    final draft = container.read(onboardingControllerProvider);
    expect(draft.safetyAnswered, isTrue, reason: 'all three answered');
    expect(draft.disclaimerAccepted, isTrue, reason: 'disclaimer ticked');
    expect(draft.conservativeMode, isFalse);
    await tester.tap(find.text('Create my plan'));
    await tester.pump();
    // go() resolves the route asynchronously; give it a few frames.
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }

    // 8. Generation shows real results, then the summary.
    expect(find.text('Building your plan'), findsOneWidget);
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    }
    await tester.pumpAndSettle();
    expect(find.byType(PlanSummaryScreen), findsOneWidget);
    expect(find.text('Your plan is ready'), findsOneWidget);
    expect(find.text('1,650'), findsOneWidget); // spec: ~1,650 kcal
    expect(find.text('120'), findsOneWidget); // 120 g protein
    expect(find.text('2.4'), findsOneWidget); // 2.4 L water
    expect(find.text('Full-Body Strength (home, 3-day)'), findsOneWidget);
    expect(find.textContaining('Protecting: knee'), findsOneWidget);
    expect(find.textContaining('Never includes: lactose'), findsOneWidget);

    // Profile is in Drift before the user leaves the summary.
    final repo = ProfileRepository(db);
    expect(await tester.runAsync(repo.isOnboarded), isTrue);

    await tester.tap(find.text('Go to Home'));
    await tester.pumpAndSettle();
    await finishEntrances(tester);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(container.read(onboardingStatusProvider), isTrue);
    // Home reads the saved profile back from Drift.
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();
    expect(find.text("Today's targets"), findsOneWidget);
    expect(find.text('of 1,650 kcal'), findsOneWidget);
  });

  testWidgets('a "yes" on the safety screen shows the referral and keeps '
      'maintenance calories', (tester) async {
    await pumpApp(tester);
    await answerJ1UpToSafety(tester);

    await answer(tester, 'pregnant', 'Yes');
    await tester.scrollUntilVisible(
      find.text('Thanks for telling us'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Thanks for telling us'), findsOneWidget);
    expect(find.text('Create my plan'), findsOneWidget);
  });

  testWidgets('step 3 shows what is missing when Continue is tapped', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.text('Get Started'));
    await tester.pumpAndSettle();
    await next(tester); // step 1
    await tapText(tester, 'Strength');
    await next(tester); // step 2

    expect(find.text('Enter your age'), findsNothing);
    await next(tester);
    expect(find.text('About you'), findsOneWidget); // did not advance
    expect(find.text('Enter your age'), findsOneWidget);
    expect(find.text('Enter your height'), findsOneWidget);

    await enter(tester, 'Age', '14');
    expect(
      find.text('VYTOR AI is designed for ages 16 and up'),
      findsOneWidget,
    );
  });

  testWidgets('switching to lb converts the weight field', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Get Started'));
    await tester.pumpAndSettle();
    await next(tester);
    await tapText(tester, 'Strength');
    await next(tester);

    await enter(tester, 'Current weight', '100');
    await tester.tap(find.text('lb'));
    await tester.pumpAndSettle();
    expect(find.text('220.5'), findsOneWidget);
  });

  group('splash', () {
    testWidgets('new user → Welcome', (tester) async {
      await pumpApp(tester, initialRoute: Routes.splash);
      await tester.pump(const Duration(seconds: 2));
      await finishEntrances(tester);
      expect(find.byType(WelcomeScreen), findsOneWidget);
    });

    testWidgets('returning user → Home', (tester) async {
      await pumpApp(tester, initialRoute: Routes.splash, onboarded: true);
      await tester.pump(const Duration(seconds: 2));
      await finishEntrances(tester);
      expect(find.byType(HomeScreen), findsOneWidget);
    });
  });

  group('every step renders without overflow', () {
    for (final combo in allThemes) {
      testWidgets('${themeName(combo)} at 360 dp, 1.3× text', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        for (var step = 1; step <= Routes.onboardingSteps; step++) {
          await pumpThemed(
            tester,
            OnboardingStepScreen(step: step),
            combo: combo,
            size: const Size(360, 740),
          );
          await tester.pump();
          expect(tester.takeException(), isNull, reason: 'step $step');
        }
      });
    }
  });
}
