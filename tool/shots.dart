// Store screenshots, the real screens framed and captioned: flutter test tool/shots.dart
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noorabagh/garden.dart';
import 'package:noorabagh/game/board.dart';
import 'package:noorabagh/game/levels.dart';
import 'package:noorabagh/ui/home.dart';
import 'package:noorabagh/ui/play.dart';
import 'package:noorabagh/ui/scene.dart';
import 'package:noorabagh/ui/widgets.dart';
import '../test/ui_test.dart' show open, frames, save, tap, move, rest;
import 'screens.dart' show fonts, grab, pictures;

const sets = [
  ('play_phone', 1080.0, 2160.0, 390.0), ('play_tablet_7', 1200.0, 1920.0, 600.0), ('play_tablet_10', 1600.0, 2560.0, 800.0),
  ('ios_iphone_6.9', 1320.0, 2868.0, 400.0), ('ios_ipad_13', 2064.0, 2752.0, 900.0),
];
const captions = [
  'Bring a lost garden\nback to life', 'Match, dig and\nlet the water run', 'Choose every piece\nyourself', 'From dry ruins\nto running water',
  'Set off bright\nchain reactions', 'Meet Moti, the\nshow-off peacock', 'Six gardens\nto restore', 'Free, offline\nand no ads',
];
const skies = [
  (Color(0xFFF9C64F), Color(0xFFFFEFC9)), (Color(0xFF7CCBD8), Color(0xFFE9F7F0)), (Color(0xFFF4A78F), Color(0xFFFFEBD6)), (Color(0xFF8FCFC0), Color(0xFFF3F5DC)),
  (Color(0xFFFFB65C), Color(0xFFFFEBC4)), (Color(0xFFA9D08A), Color(0xFFF7F5D5)), (Color(0xFFF2B0C0), Color(0xFFFFEEDF)), (Color(0xFFB9B3E6), Color(0xFFF2EBFA)),
];

void words(Canvas c, String t, double size, Color k, Offset at, double width) =>
  (TextPainter(text: TextSpan(text: t, style: head(size, k).copyWith(height: 1.16)), textDirection: TextDirection.ltr, textAlign: TextAlign.center)..layout(minWidth: width, maxWidth: width)).paint(c, at);

void main() {
  for (final (dir, w, h, logical) in sets) {
    testWidgets(dir, (t) async {
      await fonts(t);
      final top = h * .15, side = w * .055, frame = Rect.fromLTRB(side, top, w - side, h - side * .7), ratio = frame.width / logical, size = Size(logical, frame.height / ratio);
      var n = 0;

      void framed(Canvas c, ui.Image img, Rect to) {
        final r = RRect.fromRectAndRadius(to, Radius.circular(w * .055));
        c.drawRRect(r.shift(Offset(0, h * .006)), Paint()..color = const Color(0x5516323D)..maskFilter = MaskFilter.blur(BlurStyle.normal, w * .018));
        c.drawRRect(r.inflate(w * .012), Paint()..color = ink);
        c..save()..clipRRect(r);
        c.drawImageRect(img, Offset.zero & Size(img.width.toDouble(), img.height.toDouble()), to, Paint()..filterQuality = FilterQuality.high);
        c.restore();
      }

      Future<void> compose(void Function(Canvas) draw) async {
        final at = n++, rec = ui.PictureRecorder(), c = Canvas(rec), all = Rect.fromLTWH(0, 0, w, h);
        c.drawRect(all, Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [skies[at].$1, skies[at].$2]).createShader(all));
        final font = [h * .043, w * .09].reduce((a, b) => a < b ? a : b);
        words(c, captions[at], font, ink, Offset(w * .04, (top - font * 2.32) * .5), w * .92);
        draw(c);
        await t.runAsync(() async {
          final img = await rec.endRecording().toImage(w.toInt(), h.toInt());
          File('store/screenshots/$dir/${at + 1}.png')..parent.createSync(recursive: true)..writeAsBytesSync((await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
          img.dispose();
        });
      }

      Future<void> shot() async {
        await pictures(t);
        final img = await grab(t, size, ratio);
        await compose((c) => framed(c, img, frame));
        img.dispose();
        await t.pumpWidget(const SizedBox());
      }

      String upTo(int areas, String now) => [for (var a = 0; a < areas; a++) '${a % 3}' * slotsPerArea].join() + now;
      Future<void> at(int area, String now, {int stars = 3, Widget home = const Home()}) => open(t, home: home, saved: save(stars: stars, coins: 860, level: area * 15 + 6, told: area * 2 + 1, styles: upTo(area, now)), size: size);
      Future<void> finished(int area) async {
        await open(t, saved: save(stars: 5, coins: 1240, level: 88, told: 12, styles: upTo(6, '')), size: size);
        t.widget<PageView>(find.byType(PageView)).controller!.jumpToPage(area);
        await frames(t, 25);
      }

      Future<PlayState> game(int level, int seed) async {
        await at(level ~/ 15, '000', home: Play(level, seed: seed));
        await tap(t, 'Play', 20);
        return t.state<PlayState>(find.byType(Play));
      }

      await finished(0);
      await shot();

      // Really played until the water has reached a bulb or two.
      final q = await game(22, 8);
      for (var n = 0; n < 9 && [for (var i = 0; i < cells; i++) if (q.board.bulb[i] && q.board.wet[i]) i].length < 2; n++) {
        final (a, b) = botMove(q.board);
        await move(t, a, b);
        await rest(t, q);
      }
      await frames(t, 4);
      await shot();

      await at(1, '1110', stars: 6);
      await tap(t, 'To do');
      await tap(t, areas[1].slots[4].name, 25);
      await tap(t, areas[1].slots[4].styles[0], 25);
      await shot();

      final half = Rect.fromLTRB(side, top, w - side, top + (h - top - side) * .485), low = Rect.fromLTRB(side, half.bottom + side * .5, w - side, h - side * .7), pics = <ui.Image>[];
      for (final (r, style) in [(half, undone), (low, 0)]) {
        final z = Size(logical, r.height / r.width * logical);
        await open(t, home: Scene(2, List.filled(slotsPerArea, style), placed: const (0, 0, 0)), size: z);
        await pictures(t);
        pics.add(await grab(t, z, ratio));
        await t.pumpWidget(const SizedBox());
      }
      await compose((c) {
        for (final (r, img, label, k) in [(half, pics[0], 'Before', dusk), (low, pics[1], 'After', ruby)]) {
          framed(c, img, r);
          final tag = Rect.fromLTWH(r.left + side * .5, r.top + side * .5, w * .26, w * .085);
          c.drawRRect(RRect.fromRectAndRadius(tag, Radius.circular(tag.height / 2)), Paint()..color = k);
          words(c, label, tag.height * .56, Colors.white, tag.topLeft + Offset(0, tag.height * .16), tag.width);
        }
      });

      final p = await game(6, 5), open_ = [for (var i = 0; i < cells; i++) if (p.board.tiles[i] != null) i];
      final a = open_.firstWhere((i) => i ~/ cols == 4 && i % cols > 1 && i % cols < 5 && open_.contains(i + 1));
      for (final (i, power) in [(a, Power.bomb), (a + 1, Power.row), (a + cols, Power.col), (a + cols + 1, Power.kite)]) {
        p.board.tiles[i]?..kind = -1..power = power;
      }
      p.view.sync();
      await move(t, a, a + 1);
      await frames(t, 10);
      await shot();

      for (final a in const [4, 2, 5]) {
        await finished(a);
        await shot();
      }
      File('store/screenshots/captions.md').writeAsStringSync('# Screenshot captions\n\n${[for (final (i, x) in captions.indexed) '${i + 1}. ${x.replaceAll('\n', ' ')}'].join('\n')}\n');
    });
  }
}
