// Generates the app icon (Android legacy + adaptive layer, iOS set, 512 px
// store/portfolio image) by drawing it with dart:ui, so no image tool or
// extra package is needed. Off by default. To regenerate:
//   $env:VYTOR_MAKE_ICONS = '1'; flutter test test/tool/make_icons_test.dart
@Tags(['tool'])
library;

import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const bg = Color(0xFF0E0F12);
const lime = Color(0xFFC6FF3D); // Men accent (dark)
const pink = Color(0xFFFF6B8B); // Women accent (dark)

/// The "V" mark in a unit box: two strokes meeting at the bottom, one per
/// Split palette. [scale] < 1 leaves room (adaptive icons need a safe zone).
void paintMark(Canvas canvas, double size, {double scale = 1}) {
  final s = size * scale;
  final o = (size - s) / 2;
  Offset p(double x, double y) => Offset(o + x * s, o + y * s);
  final stroke = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = s * 0.13
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  canvas
    ..drawLine(p(0.27, 0.28), p(0.5, 0.74), stroke..color = lime)
    ..drawLine(p(0.73, 0.28), p(0.5, 0.74), stroke..color = pink);
}

Future<void> writePng(
  String path,
  int px,
  void Function(Canvas c, double size) draw,
) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  draw(canvas, px.toDouble());
  final image = await recorder.endRecording().toImage(px, px);
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  File(path)
    ..createSync(recursive: true)
    ..writeAsBytesSync(bytes!.buffer.asUint8List());
}

/// Full square, opaque (iOS rejects alpha; launchers mask Android ones).
void fullIcon(Canvas c, double size) {
  c.drawRect(Offset.zero & Size(size, size), Paint()..color = bg);
  paintMark(c, size, scale: 0.86);
}

/// Adaptive-icon foreground: transparent 108 dp canvas, mark inside the
/// 66 dp safe circle.
void foreground(Canvas c, double size) => paintMark(c, size, scale: 0.58);

void main() {
  final enabled = Platform.environment['VYTOR_MAKE_ICONS'] == '1';

  test('generate icons', skip: !enabled, () async {
    const res = 'android/app/src/main/res';
    const legacy = {
      'mdpi': 48,
      'hdpi': 72,
      'xhdpi': 96,
      'xxhdpi': 144,
      'xxxhdpi': 192,
    };
    const adaptive = {
      'mdpi': 108,
      'hdpi': 162,
      'xhdpi': 216,
      'xxhdpi': 324,
      'xxxhdpi': 432,
    };
    for (final e in legacy.entries) {
      await writePng('$res/mipmap-${e.key}/ic_launcher.png', e.value, fullIcon);
    }
    for (final e in adaptive.entries) {
      await writePng(
        '$res/mipmap-${e.key}/ic_launcher_foreground.png',
        e.value,
        foreground,
      );
    }

    const ios = 'ios/Runner/Assets.xcassets/AppIcon.appiconset';
    final contents =
        jsonDecode(File('$ios/Contents.json').readAsStringSync()) as Map;
    for (final img
        in (contents['images'] as List).cast<Map<String, dynamic>>()) {
      final name = img['filename'] as String?;
      if (name == null) continue;
      final pt = double.parse((img['size'] as String).split('x').first);
      final scale = int.parse((img['scale'] as String).replaceAll('x', ''));
      await writePng('$ios/$name', (pt * scale).round(), fullIcon);
    }

    await writePng('../docs/brand/icon-512.png', 512, fullIcon);
  });
}
