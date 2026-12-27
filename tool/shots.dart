// Store screenshots, the real screens framed and captioned: flutter test tool/shots.dart && python3 tool/flat.py
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noorabagh/art/draw.dart';
import 'package:noorabagh/cafe.dart';
import 'package:noorabagh/game/board.dart';
import 'package:noorabagh/ui/home.dart';
import 'package:noorabagh/ui/play.dart';
import '../test/ui_test.dart' show open, frames, save;
import 'art.dart' show words, back, scene;
import 'screens.dart' show fonts, grab;
import 'sheet.dart' as sheet;

const sets = [
  ('play_phone', 1080.0, 2160.0, 390.0), ('play_tablet_7', 1200.0, 1920.0, 600.0), ('play_tablet_10', 1600.0, 2560.0, 800.0),
  ('ios_iphone_6.9', 1320.0, 2868.0, 400.0), ('ios_ipad_13', 2064.0, 2752.0, 900.0),
];
const captions = [
  'Give an old cafe\na new life', 'Relaxing match-3\nwith no timers', 'Choose every piece\nyourself', 'From dusty\nto darling',
  'Set off tasty\nchain reactions', 'Cook up a bakery\nof your own', 'Six cosy places\nto restore', 'Free, offline\nand no ads',
];
const skies = [
  (Color(0xFFF7B7A0), Color(0xFFFFEBCB)), (Color(0xFF9FD3C7), Color(0xFFFFF1D6)), (Color(0xFFFFD27A), Color(0xFFFFF1D6)), (Color(0xFFE7C3A2), Color(0xFFFFF1DC)),
  (Color(0xFFB9D7F0), Color(0xFFFFF1D6)), (Color(0xFFF6C0B4), Color(0xFFFFF1D6)), (Color(0xFFC6DDA2), Color(0xFFFFF1D6)), (Color(0xFFC9B3E0), Color(0xFFFFE6CF)),
];

void main() {
  for (final (dir, w, h, logical) in sets) {
    testWidgets(dir, (t) async {
      await fonts(t);
      final top = h * .15, side = w * .055, frame = Rect.fromLTRB(side, top, w - side, h - side * .7), ratio = frame.width / logical, size = Size(logical, frame.height / ratio);
      var n = 0;

      Future<void> compose(void Function(Canvas) draw) async {
        final at = n++;
        await t.runAsync(() => sheet.save('store/screenshots/$dir/${at + 1}.png', w, h, (c) {
          back(c, w, h, skies[at].$1, skies[at].$2);
          final font = [h * .043, w * .084].reduce((a, b) => a < b ? a : b);
          words(c, captions[at], font, espresso, Offset(w * .04, (top - font * 2.24) * .55), w * .92, align: TextAlign.center);
          draw(c);
        }));
      }

      Future<void> shot() async {
        final img = await grab(t, size, ratio);
        await compose((c) {
          final r = RRect.fromRectAndRadius(frame, Radius.circular(w * .055));
          c.drawRRect(r.shift(Offset(0, h * .006)), soft(const Color(0x553A231B), w * .018));
          c.drawRRect(r.inflate(w * .012), fill(espresso));
          c.save();
          c.clipRRect(r);
          c.drawImageRect(img, Offset.zero & Size(img.width.toDouble(), img.height.toDouble()), frame, Paint()..filterQuality = FilterQuality.high);
          c.restore();
        });
        img.dispose();
        await t.pumpWidget(const SizedBox());
      }

      String upTo(int areas, String now) => [for (var a = 0; a < areas; a++) '${a % 3}' * slotsPerArea].join() + now;
      Future<void> at(int areas, String now, {int stars = 3, Widget home = const Home()}) => open(t, home: home, saved: save(stars: stars, coins: 860, level: areas * 15 + 6, told: areas * 2 + 1, styles: upTo(areas, now)), size: size, ratio: 1);
      Future<void> finished(int area) async {
        await open(t, saved: save(stars: 5, coins: 1240, level: 88, told: 12, styles: upTo(6, '')), size: size);
        t.widget<PageView>(find.byType(PageView)).controller!.jumpToPage(area);
        await frames(t, 25);
      }

      Future<PlayState> game(int level, int seed) async {
        await at(level ~/ 15, '000', home: Play(level, seed: seed));
        await t.tap(find.text('Play'));
        await frames(t, 20);
        return t.state<PlayState>(find.byType(Play));
      }

      await finished(0);
      await shot();

      await game(22, 8);
      await shot();

      await at(1, '1110', stars: 6);
      await t.tap(find.text('To do'));
      await frames(t, 12);
      await t.tap(find.text('Pastry case').first);
      await frames(t, 25);
      await t.tap(find.text(areas[1].slots.firstWhere((s) => s.name == 'Pastry case').styles[1]));
      await frames(t, 25);
      await shot();

      await compose((c) {
        final a = Rect.fromLTRB(side, top, w - side, top + (h - top - side) * .485), b = Rect.fromLTRB(side, a.bottom + side * .5, w - side, h - side * .7);
        for (final (r, style, label, k) in [(a, undone, 'Before', mocha), (b, 0, 'After', teal)]) {
          c.save();
          c.clipRRect(RRect.fromRectAndRadius(r, Radius.circular(w * .055)));
          scene(c, 2, style, r, zoom: r.width / r.height * 1.42 < 1.15 ? 1.15 : r.width / r.height * 1.42);
          c.restore();
          final tag = Rect.fromLTWH(r.left + side * .5, r.top + side * .5, w * .26, w * .085);
          c.drawRRect(RRect.fromRectAndRadius(tag, Radius.circular(tag.height / 2)), fill(k));
          words(c, label, tag.height * .56, Colors.white, tag.topLeft + Offset(0, tag.height * .17), tag.width, align: TextAlign.center);
        }
      });

      final p = await game(6, 5), box = t.getRect(find.byWidgetPredicate((w) => w is CustomPaint && w.painter is BoardPaint)), z = box.width / cols;
      for (final (i, q) in const [(35, Power.bomb), (36, Power.row), (17, Power.rainbow), (53, Power.col), (46, Power.bomb), (12, Power.mouse)]) {
        p.board.tiles[i]!..kind = -1..power = q;
      }
      p.view.sync();
      await t.dragFrom(box.topLeft + Offset(3.5 * z, 4.5 * z), Offset(z, 0));
      await frames(t, 12);
      await shot();

      for (final a in const [3, 4, 5]) {
        await finished(a);
        await shot();
      }
      File('store/screenshots/captions.md').writeAsStringSync('# Screenshot captions\n\n${[for (final (i, x) in captions.indexed) '${i + 1}. ${x.replaceAll('\n', ' ')}'].join('\n')}\n');
    });
  }
}
