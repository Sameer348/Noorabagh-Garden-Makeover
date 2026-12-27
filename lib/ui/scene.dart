import 'package:flutter/material.dart' hide Page;
import '../garden.dart';
import '../spots.dart';
import 'widgets.dart';

String layerPath(int area, String name) => 'assets/garden/${area}_$name.webp';
Image layerImage(int area, int slot, int style, {int? width, BoxFit fit = BoxFit.fill}) => Image.asset(layerPath(area, '$slot$style'), cacheWidth: width, fit: fit, gaplessPlayback: true, filterQuality: FilterQuality.medium, excludeFromSemantics: true);

/// The part of [canvas] that a screen of size [z] shows, so touches can find what was touched.
Offset toCanvas(Offset p, Size z) {
  final k = _scale(z);
  return Offset((p.dx - z.width / 2) / k + canvas.width / 2, (p.dy - z.height * _lift) / k + canvas.height * _lift);
}

// Tall screens crop the sides and wide ones the top and bottom, around the heart of the garden.
const _lift = .48;
double _scale(Size z) => z.width / canvas.width > z.height / canvas.height ? z.width / canvas.width : z.height / canvas.height;

/// A garden, built from rendered layers: the backdrop, each piece with its shadow, and the friends.
class Scene extends StatefulWidget {
  const Scene(this.area, this.styles, {super.key, required this.placed});
  final int area;
  final List<int> styles;

  /// Counts up when a job has been done, to celebrate it.
  final (int count, int area, int slot) placed;
  @override
  State<Scene> createState() => _SceneState();
}

class _SceneState extends State<Scene> with TickerProviderStateMixin {
  late final _place = AnimationController(vsync: this, duration: const Duration(milliseconds: 620), value: 1);
  late final _party = AnimationController(vsync: this, duration: const Duration(milliseconds: 2600), value: 1);
  late final _life = AnimationController(vsync: this, duration: const Duration(milliseconds: 3400));
  int _moving = -1;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    calmOf(context) ? _life.stop() : _life.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(Scene old) {
    super.didUpdateWidget(old);
    if (calmOf(context)) return;
    final (count, area, slot) = widget.placed;
    final changed = [for (var n = 0; n < slotsPerArea; n++) if (old.area == widget.area && old.styles[n] != widget.styles[n]) n];
    if (count != old.placed.$1 && area == widget.area) {
      _moving = slot;
      _place.forward(from: 0);
      _party.forward(from: 0);
    } else if (changed.length == 1) {
      _moving = changed.single;
      _place.forward(from: .45);
    }
  }

  @override
  void dispose() {
    _place.dispose();
    _party.dispose();
    _life.dispose();
    super.dispose();
  }

  Widget _layer(String name, Widget Function(Widget) move) {
    final (x, y, w, h) = spots[widget.area][name]!;
    return Positioned(left: x, top: y, width: w, height: h, child: move(Image.asset(layerPath(widget.area, name), fit: BoxFit.fill, gaplessPlayback: true, filterQuality: FilterQuality.medium, excludeFromSemantics: true)));
  }

  /// Pieces are set down with a little weight: they arrive small and squat, then settle. Paving spreads out.
  Widget _slot(int n) => _layer('$n${widget.styles[n]}', (image) => n != _moving ? image : AnimatedBuilder(animation: _place, child: image, builder: (_, child) {
    final t = _place.value;
    if (n == 0) return ClipRect(clipper: _Spread(easeOut.transform(t)), child: child);
    final p = spring.transform(t);
    return Transform(alignment: const Alignment(0, .8), transform: Matrix4.diagonal3Values(.8 + .2 * p, .66 + .34 * p, 1), child: child);
  }));

  /// Moti opens his fan and Laleh waves whenever something is finished.
  Widget _friend(int calm, int glad) => ListenableBuilder(listenable: Listenable.merge([_party, _life]), builder: (_, _) {
    final t = _party.value, on = t < 1;
    return _layer('$friends${on ? glad : calm}', (image) => Transform(
      alignment: const Alignment(0, .9), transform: Matrix4.diagonal3Values(1, 1 + .012 * _life.value + (on ? .05 * (1 - t) * (4 * t * 6 % 2 - 1).abs() : 0), 1), child: image));
  });

  @override
  Widget build(BuildContext context) {
    final done = widget.styles.where((s) => s != undone).length;
    return Semantics(image: true, label: '${areas[widget.area].name}, $done of $slotsPerArea jobs done', child: LayoutBuilder(builder: (_, box) {
      final z = box.biggest, k = _scale(z);
      return ClipRect(child: Stack(fit: StackFit.expand, children: [
        Positioned(
          left: z.width / 2 - canvas.width / 2 * k, top: z.height * _lift - canvas.height * _lift * k, width: canvas.width * k, height: canvas.height * k,
          child: FittedBox(fit: BoxFit.fill, child: SizedBox.fromSize(size: canvas, child: Stack(clipBehavior: Clip.none, children: [
            Positioned.fill(child: Image.asset(layerPath(widget.area, 'back'), fit: BoxFit.fill, gaplessPlayback: true, filterQuality: FilterQuality.medium, excludeFromSemantics: true)),
            for (var n = 0; n < slotsPerArea; n++) _slot(n),
            _friend(2, 3),
            _friend(0, 1),
          ])))),
        Drift(widget.area == 5),
      ]));
    }));
  }
}

class _Spread extends CustomClipper<Rect> {
  const _Spread(this.t);
  final double t;
  @override
  Rect getClip(Size z) => Rect.fromCenter(center: z.center(Offset.zero), width: z.width * t, height: z.height * t);
  @override
  bool shouldReclip(_Spread o) => o.t != t;
}
