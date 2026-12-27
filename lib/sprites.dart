import 'dart:ui' as ui;
import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'game/board.dart';

const _names = ['t0', 't1', 't2', 't3', 't4', 't5', 'jet', 'lantern', 'mosaic', 'kite', 'jar1', 'jar2', 'vine', 'koi', 'bulb', 'lotus', 'spring'];
final _images = <String, ui.Image>{};

/// The board draws these sixty times a frame, so they are decoded once at the start.
Future<void> loadSprites() async {
  for (final n in _names) {
    if (_images.containsKey(n)) continue;
    final data = await rootBundle.load('assets/pieces/$n.webp');
    final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
    _images[n] = (await codec.getNextFrame()).image;
  }
}

String pieceName(int kind, Power p) => switch (p) { Power.none => kind == koi ? 'koi' : 't$kind', Power.row || Power.col => 'jet', Power.bomb => 'lantern', Power.rainbow => 'mosaic', Power.kite => 'kite' };

/// Draws a sprite centred on [o]; [r] is half its side.
void sprite(Canvas c, String name, Offset o, double r, {double turn = 0, double sy = 1, double alpha = 1}) {
  final img = _images[name];
  if (img == null) return;
  final from = Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()), paint = Paint()..filterQuality = FilterQuality.medium..color = Color.fromRGBO(0, 0, 0, alpha);
  if (turn == 0) return c.drawImageRect(img, from, Rect.fromCenter(center: o, width: r * 2 * (2 - sy), height: r * 2 * sy), paint);
  c..save()..translate(o.dx, o.dy)..rotate(turn);
  c.drawImageRect(img, from, Rect.fromCenter(center: Offset.zero, width: r * 2, height: r * 2), paint);
  c.restore();
}
