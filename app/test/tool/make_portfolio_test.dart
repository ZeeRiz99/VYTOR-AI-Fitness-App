// Composes portfolio images from the phase screenshots: a hero banner, the
// 4 themes side by side, and a feature tour. Off by default. To make:
//   $env:VYTOR_MAKE_PORTFOLIO = '1'; flutter test test/tool/make_portfolio_test.dart
// Output: ../docs/portfolio/*.png (2400 px wide).
@Tags(['tool'])
library;

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/core/theme/build_theme.dart';
import 'package:vytor_ai/core/theme/theme_settings.dart';

import '../helpers/pump_themed.dart';

const shots = '../docs/screenshots';
const bg = Color(0xFF0E0F12);
const lime = Color(0xFFC6FF3D);
const pink = Color(0xFFFF6B8B);

class Phone extends StatelessWidget {
  const Phone(this.bytes, {super.key, this.label, this.height = 520});

  final Uint8List bytes;
  final String? label;
  final double height;

  @override
  Widget build(BuildContext context) {
    final w = height * 1170 / 2532;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: w + 12,
          height: height + 12,
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: const Color(0xFF26282E),
            borderRadius: BorderRadius.circular(34),
            boxShadow: const [
              BoxShadow(
                color: Color(0x66000000),
                blurRadius: 30,
                offset: Offset(0, 14),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: Image.memory(bytes, fit: BoxFit.cover),
          ),
        ),
        if (label != null) ...[
          const SizedBox(height: 14),
          Text(
            label!,
            style: context.type.bodyStrong.copyWith(
              color: const Color(0xFFF5F7FA),
              fontSize: 15,
            ),
          ),
        ],
      ],
    );
  }
}

Widget mark(double size) =>
    CustomPaint(size: Size.square(size), painter: _Mark());

class _Mark extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.13
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawLine(
        Offset(s * .27, s * .28),
        Offset(s * .5, s * .74),
        p..color = lime,
      )
      ..drawLine(
        Offset(s * .73, s * .28),
        Offset(s * .5, s * .74),
        p..color = pink,
      );
  }

  @override
  bool shouldRepaint(_) => false;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final enabled = Platform.environment['VYTOR_MAKE_PORTFOLIO'] == '1';
  final out = Directory('../docs/portfolio');
  final key = GlobalKey();

  setUpAll(() async {
    if (!enabled) return;
    useBundledFonts();
    out.createSync(recursive: true);
  });

  Uint8List shot(String path) => File('$shots/$path').readAsBytesSync();

  Future<void> compose(
    WidgetTester tester,
    String name,
    Widget Function(BuildContext) build,
  ) async {
    tester.view
      ..physicalSize = const Size(1200, 675) * 2
      ..devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: themeFor(SplitMode.men, Brightness.dark),
          home: Builder(
            builder: (c) => Material(color: bg, child: build(c)),
          ),
        ),
      ),
    );
    await settleFonts(tester);
    // Decode every Image.memory before capturing.
    await tester.runAsync(() async {
      for (final e in find.byType(Image).evaluate()) {
        await precacheImage((e.widget as Image).image, e);
      }
    });
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      final b = tester.renderObject<RenderRepaintBoundary>(find.byKey(key));
      final img = await b.toImage(pixelRatio: 2);
      final data = await img.toByteData(format: ui.ImageByteFormat.png);
      img.dispose();
      File('${out.path}/$name.png')
          .writeAsBytesSync(data!.buffer.asUint8List());
    });
  }

  testWidgets('hero', skip: !enabled, (tester) async {
    final a = shot('phase6/men-dark-home-dashboard.png');
    final b = shot('phase6/women-light-workout-3-active.png');
    final c = shot('phase10/women-dark-progress-top.png');
    await compose(tester, '1-hero', (context) {
      final t = context.type;
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 70),
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  mark(84),
                  const SizedBox(height: 18),
                  Text(
                    'VYTOR AI',
                    style: t.display.copyWith(
                      color: Colors.white,
                      fontSize: 56,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Personal workouts, meal plans and an AI coach, '
                    'built around your body and goals.',
                    style: t.title.copyWith(
                      color: const Color(0xFFC9CDD4),
                      fontSize: 22,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Flutter · Riverpod · Drift (offline-first)\n'
                    'FastAPI · PostgreSQL · Gemini (validated AI)',
                    style: t.body.copyWith(
                      color: const Color(0xFF8A8F98),
                      fontSize: 16,
                      height: 1.6,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 30),
            Phone(b, height: 470),
            const SizedBox(width: 18),
            Phone(a, height: 560),
            const SizedBox(width: 18),
            Phone(c, height: 470),
          ],
        ),
      );
    });
  });

  testWidgets('themes', skip: !enabled, (tester) async {
    const combos = [
      ('men-dark', 'Men · Dark'),
      ('men-light', 'Men · Light'),
      ('women-dark', 'Women · Dark'),
      ('women-light', 'Women · Light'),
    ];
    final bytes = [
      for (final (k, _) in combos) shot('phase6/$k-home-dashboard.png'),
    ];
    await compose(tester, '2-split-mode-themes', (context) {
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            'Split Mode: two experiences × light and dark',
            style: context.type.h1.copyWith(color: Colors.white, fontSize: 34),
          ),
          const SizedBox(height: 30),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < 4; i++) ...[
                if (i > 0) const SizedBox(width: 34),
                Phone(bytes[i], label: combos[i].$2, height: 500),
              ],
            ],
          ),
        ],
      );
    });
  });

  testWidgets('features', skip: !enabled, (tester) async {
    const items = [
      ('phase4/women-dark-onboarding-9-summary.png', 'Safe targets'),
      ('phase6/men-light-workout-1-week.png', 'Weekly plan'),
      ('phase7/women-light-nutrition-1-day.png', 'Meal plan'),
      ('phase10/men-dark-progress-training.png', 'Progress'),
      ('phase9/women-dark-coach-chat.png', 'AI coach'),
      ('phase8/men-light-account-synced.png', 'Sync'),
    ];
    final bytes = [for (final (p, _) in items) shot(p)];
    await compose(tester, '3-feature-tour', (context) {
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            'From onboarding to progress, offline first',
            style: context.type.h1.copyWith(color: Colors.white, fontSize: 34),
          ),
          const SizedBox(height: 30),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < items.length; i++) ...[
                if (i > 0) const SizedBox(width: 22),
                Phone(bytes[i], label: items[i].$2, height: 330),
              ],
            ],
          ),
        ],
      );
    });
  });
}
