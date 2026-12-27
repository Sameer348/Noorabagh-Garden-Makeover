// Icons, launch pictures, banners and website pictures from the game's own art: flutter test tool/art.dart && python3 tool/flat.py
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noorabagh/art/draw.dart';
import 'package:noorabagh/art/people.dart';
import 'package:noorabagh/art/pieces.dart';
import 'package:noorabagh/cafe.dart';
import 'screens.dart' show fonts;
import 'sheet.dart' show save;

void back(Canvas c, double w, double h, Color a, Color b) => c.drawRect(Rect.fromLTWH(0, 0, w, h), down(Rect.fromLTWH(0, 0, w, h), a, b));

void words(Canvas c, String t, double size, Color k, Offset at, double width, {TextAlign align = TextAlign.left}) =>
  (TextPainter(text: TextSpan(text: t, style: TextStyle(fontFamily: 'Literata', fontWeight: FontWeight.w600, fontSize: size, height: 1.12, color: k)), textDirection: TextDirection.ltr, textAlign: align)..layout(minWidth: width, maxWidth: width)).paint(c, at);

/// A finished or worn area, filling [r].
void scene(Canvas c, int area, int style, Rect r, {double zoom = 1, Offset shift = Offset.zero, bool happy = true}) {
  c.save();
  c.clipRect(r);
  c.translate(r.center.dx + shift.dx, r.center.dy + shift.dy);
  c.scale(zoom);
  c.translate(-r.width / 2, -r.height / 2);
  fitScene(c, r.size);
  paintArea(c, area, List.filled(slotsPerArea, style));
  if (style != undone) paintLife(c, area, slotsPerArea, 1, happy: happy);
  c.restore();
}

/// Biscuit looking out of a cup, in a square of side 2 round the origin.
void catCup(Canvas c) {
  c.shadow(0, .86, 1.7, .2, .3);
  c.drawPath(Path()..addOval(Rect.fromCenter(center: const Offset(.78, .42), width: .56, height: .56)), line(tone(teal, -.05), .15));
  c.at(0, -.2, .74, () => catFace(c));
  final cup = Path()..moveTo(-.82, .16)..lineTo(.82, .16)..cubicTo(.82, .62, .6, .86, .34, .86)..lineTo(-.34, .86)..cubicTo(-.6, .86, -.82, .62, -.82, .16)..close();
  c.shape(cup, teal, .14);
  c.flat(-.88, .1, .88, .24, tone(teal, .16), .07);
  c.at(0, .54, .2, () => c.drawPath(Path()..moveTo(0, .9)..cubicTo(-1.5, -.1, -.8, -1.1, 0, -.35)..cubicTo(.8, -1.1, 1.5, -.1, 0, .9), fill(cream)));
  for (final s in const [-1.0, 1.0]) {
    c.oval(s * .46, .16, .36, .28, tone(ginger, .05));
    for (final x in const [-.07, .07]) {
      c.seg(s * .46 + x, .2, s * .46 + x, .27, const Color(0xFFC96A23), .03);
    }
  }
}

void iconBack(Canvas c, double s) {
  back(c, s, s, const Color(0xFFFFD98A), const Color(0xFFF2994A));
  c.lit(s * .5, s * .44, s * .52, const Color(0xFFFFF6DC), .85);
}

void hero(Canvas c, double s, double k) => c.at(s * (.5 - .035 * k), s * (.5 + .11 * k), s * k / 2, () => catCup(c));

void banner(Canvas c, double w, double h) {
  scene(c, 1, 0, Rect.fromLTWH(w * .4, 0, w * .6, h), zoom: 1.06, shift: Offset(w * .03, -h * .035));
  final fade = Rect.fromLTWH(0, 0, w, h);
  c.drawRect(fade, Paint()..shader = const LinearGradient(colors: [Color(0xFFFFE9C4), Color(0xFFFFE9C4), Color(0x00FFE9C4)], stops: [0, .42, .6]).createShader(fade));
  words(c, 'Noorabagh', h * .14, espresso, Offset(w * .05, h * .215), w * .6);
  words(c, 'Cafe Makeover', h * .092, const Color(0xFFA83022), Offset(w * .053, h * .405), w * .5);
  for (var n = 0; n < 5; n++) {
    drawPiece(c, Offset(w * (.085 + n * .078), h * .7), h * .082, n);
  }
}

void main() => testWidgets('art', (t) async {
  await fonts(t);
  await t.runAsync(() async {
    const res = 'android/app/src/main/res', ios = 'ios/Runner/Assets.xcassets';
    void full(Canvas c, double s) {
      iconBack(c, s);
      hero(c, s, .8);
    }

    await save('store/icon_1024.png', 1024, 1024, (c) => full(c, 1024));
    await save('store/play_icon_512.png', 512, 512, (c) => full(c, 512));
    for (final f in Directory('$ios/AppIcon.appiconset').listSync().whereType<File>().where((f) => f.path.endsWith('.png')).toList()) {
      final s = f.readAsBytesSync().buffer.asByteData().getUint32(16).toDouble();
      await save(f.path, s, s, (c) => full(c, s));
    }
    for (final (n, k) in const [('', 1.0), ('@2x', 2.0), ('@3x', 3.0)]) {
      await save('$ios/LaunchImage.imageset/LaunchImage$n.png', 168 * k, 168 * k, (c) => hero(c, 168 * k, .95));
    }
    for (final (d, k) in const [('mdpi', 1.0), ('hdpi', 1.5), ('xhdpi', 2.0), ('xxhdpi', 3.0), ('xxxhdpi', 4.0)]) {
      await save('$res/mipmap-$d/ic_launcher.png', 48 * k, 48 * k, (c) => full(c, 48 * k));
      await save('$res/mipmap-$d/ic_launcher_background.png', 108 * k, 108 * k, (c) => iconBack(c, 108 * k));
      await save('$res/mipmap-$d/ic_launcher_foreground.png', 108 * k, 108 * k, (c) => hero(c, 108 * k, .56));
    }
    await save('store/feature_graphic_1024x500.png', 1024, 500, (c) => banner(c, 1024, 500));
    await save('docs/img/icon.png', 256, 256, (c) => full(c, 256));
    await save('docs/img/share.png', 1200, 630, (c) => banner(c, 1200, 630));
    for (var a = 0; a < areas.length; a++) {
      await save('docs/img/area$a.png', 600, 990, (c) => scene(c, a, a % 3, const Rect.fromLTWH(0, 0, 600, 990)));
    }
    await save('docs/img/before.png', 600, 990, (c) => scene(c, 0, undone, const Rect.fromLTWH(0, 0, 600, 990)));
    for (var k = 0; k < 6; k++) {
      await save('docs/img/piece$k.png', 128, 128, (c) => drawPiece(c, const Offset(64, 64), 56, k));
    }
  });
});
