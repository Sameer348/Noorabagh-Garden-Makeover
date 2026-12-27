// Pictures of every screen: flutter test tool/screens.dart  ->  build/shots/ui_*.png
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noorabagh/garden.dart';
import 'package:noorabagh/ui/play.dart';
import 'package:noorabagh/ui/settings.dart';
import 'package:noorabagh/sprites.dart';
import '../test/ui_test.dart' show open, frames, save;

/// Real fonts and pictures, which tests leave out by default.
Future<void> fonts(WidgetTester t) => t.runAsync(() async {
  await loadSprites();
  final figtree = FontLoader('Figtree')..addFont(rootBundle.load('assets/fonts/Figtree-500Medium.ttf'))..addFont(rootBundle.load('assets/fonts/Figtree-700Bold.ttf'));
  await figtree.load();
  await (FontLoader('Oswald')..addFont(rootBundle.load('assets/fonts/Oswald-SemiBold.ttf'))).load();
  await (FontLoader('MaterialIcons')..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
});

/// The whole screen as drawn just now.
Future<ui.Image> grab(WidgetTester t, Size size, [double ratio = 1]) async => (await t.runAsync(() => (t.binding.renderViews.first.debugLayer! as OffsetLayer).toImage(Offset.zero & size, pixelRatio: ratio)))!;

/// Decodes every picture on the screen, which a test would otherwise leave blank.
Future<void> pictures(WidgetTester t) async {
  for (final e in find.byType(Image).evaluate().toList()) {
    await t.runAsync(() => precacheImage((e.widget as Image).image, e));
  }
  await frames(t, 3);
}

void main() => testWidgets('screens', (t) async {
  await fonts(t);
  const size = Size(390, 844);
  Future<void> shot(String n) async {
    await pictures(t);
    final img = await grab(t, size);
    await t.runAsync(() async => File('build/shots/ui_$n.png')..parent.createSync(recursive: true)..writeAsBytesSync((await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List()));
  }
  Future<void> fresh() => t.pumpWidget(const SizedBox());
  await open(t, saved: save(told: 0));
  await shot('talk');
  await fresh();
  await open(t, saved: save(stars: 4, coins: 260, level: 20, told: 3, styles: '0120120'));
  await shot('home');
  await t.tap(find.text('To do'));
  await frames(t, 12);
  await shot('jobs');
  await t.tap(find.text(areas[1].slots[3].name));
  await frames(t, 25);
  await shot('styles');
  await fresh();
  await open(t, home: const Play(33, seed: 3), saved: save(coins: 240));
  await shot('start');
  await t.tap(find.text('Play'));
  await frames(t, 20);
  await shot('play');
  await fresh();
  await open(t, home: const Play(45, seed: 3), saved: save(), size: const Size(360, 640));
  await t.tap(find.text('Play'));
  await frames(t, 20);
  await shot('small');
  await fresh();
  await open(t, home: const Play(82, seed: 5), saved: save());
  await t.tap(find.text('Play'));
  await frames(t, 20);
  await shot('late');
  await fresh();
  await open(t, home: const Settings(), saved: save());
  await shot('settings');
  await fresh();
});
