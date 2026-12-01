@Tags(['tool'])
library;

import 'dart:io';
import 'dart:ui' as ui;

import 'package:alalay/config/theme.dart';
import 'package:alalay/views/widgets/alalay_logo.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Writes the Android launcher, adaptive, monochrome and notification icons
/// from the brand logo painter (the dark app icon of the brand sheet).
///   flutter test test/tool --dart-define=ICON_OUT=android/app/src/main/res
const _out = String.fromEnvironment('ICON_OUT');

const _densities = {
  'mdpi': 1.0,
  'hdpi': 1.5,
  'xhdpi': 2.0,
  'xxhdpi': 3.0,
  'xxxhdpi': 4.0,
};

Future<void> _loadLogoFont() async {
  final bytes = await File('assets/fonts/Baloo2-ExtraBold-logo.ttf')
      .readAsBytes();
  final loader = FontLoader(AlalayLogoPainter.fontFamily)
    ..addFont(Future.value(ByteData.sublistView(bytes)));
  await loader.load();
}

/// Draws the mark's visible bounds [markHeight] px tall, centred in a
/// [size] px square, over an optional rounded [background].
Future<void> _write(
  String path,
  int size, {
  required double markHeight,
  required Color letter,
  required Color mark,
  Color? background,
  double radius = 0,
}) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final s = size.toDouble();
  if (background != null) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(0, 0, s, s),
        Radius.circular(radius),
      ),
      Paint()..color = background,
    );
  }
  final w = markHeight * AlalayLogoPainter.markAspect;
  canvas.translate((s - w) / 2, (s - markHeight) / 2);
  AlalayLogoPainter(
    letter: letter,
    mark: mark,
  ).paint(canvas, Size(w, markHeight));
  final image = await recorder.endRecording().toImage(size, size);
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  File(path)
    ..createSync(recursive: true)
    ..writeAsBytesSync(png!.buffer.asUint8List());
}

void main() {
  if (!const bool.hasEnvironment('ICON_OUT')) {
    test(
      'brand icons',
      () {},
      skip: 'pass --dart-define=ICON_OUT=android/app/src/main/res',
    );
    return;
  }
  testWidgets('brand icons', (tester) async {
    await tester.runAsync(() async {
      await _loadLogoFont();
      for (final MapEntry(key: d, value: k) in _densities.entries) {
        // Legacy launcher icon: the dark app icon (brand sheet 140 dp box,
        // 32 dp corners, mark 112 dp box).
        final legacy = (48 * k).round();
        await _write(
          '$_out/mipmap-$d/ic_launcher.png',
          legacy,
          markHeight: legacy * 0.62,
          letter: AlalayTheme.brandPaper,
          mark: AlalayTheme.brandGold,
          background: AlalayTheme.brandInk,
          radius: legacy * 32 / 140,
        );
        // Adaptive layers: 108 dp canvas, mark inside the 66 dp safe zone.
        final layer = (108 * k).round();
        await _write(
          '$_out/drawable-$d/ic_launcher_foreground.png',
          layer,
          markHeight: 50 * k,
          letter: AlalayTheme.brandPaper,
          mark: AlalayTheme.brandGold,
        );
        await _write(
          '$_out/drawable-$d/ic_launcher_monochrome.png',
          layer,
          markHeight: 50 * k,
          letter: AlalayTheme.brandPaper,
          mark: AlalayTheme.brandPaper,
        );
        // Notification small icon: white silhouette on transparent, 24 dp.
        final stat = (24 * k).round();
        await _write(
          '$_out/drawable-$d/ic_stat_alalai.png',
          stat,
          markHeight: 20 * k,
          letter: AlalayTheme.brandPaper,
          mark: AlalayTheme.brandPaper,
        );
      }
    });
  });
}
