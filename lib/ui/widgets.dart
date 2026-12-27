import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart' hide Page;
import '../art/draw.dart';
import '../art/people.dart';
import '../art/pieces.dart';
import '../audio.dart';
import '../cafe.dart';
import '../game/board.dart';
import '../store.dart';

const easeOut = Cubic(.23, 1, .32, 1), spring = Cubic(.3, 1.5, .5, 1);
const _shade = [BoxShadow(color: Color(0x403A231B), blurRadius: 10, offset: Offset(0, 4))];

TextStyle head(double s, [Color c = espresso]) => TextStyle(fontFamily: 'Literata', fontWeight: FontWeight.w600, fontSize: s, color: c, height: 1.15);
TextStyle body([double s = 16, Color c = mocha]) => TextStyle(fontFamily: 'Figtree', fontWeight: FontWeight.w500, fontSize: s, color: c, height: 1.4);
TextStyle digits(double s, [Color c = espresso]) => TextStyle(fontFamily: 'Figtree', fontWeight: FontWeight.w700, fontSize: s, color: c, height: 1.1, fontFeatures: const [FontFeature.tabularFigures()]);

/// Shared by every screen.
class Game extends InheritedWidget {
  const Game({super.key, required this.store, required this.sound, required super.child});
  final Store store;
  final Sound sound;
  static Game of(BuildContext c) => c.getInheritedWidgetOfExactType<Game>()!;
  @override
  bool updateShouldNotify(Game oldWidget) => false;
}

bool calmOf(BuildContext c) => Game.of(c).store.calm || MediaQuery.disableAnimationsOf(c);

Future<T?> go<T>(BuildContext c, Widget page) => Navigator.of(c).push(PageRouteBuilder<T>(
  transitionDuration: const Duration(milliseconds: 260), reverseTransitionDuration: const Duration(milliseconds: 180),
  pageBuilder: (_, _, _) => page,
  transitionsBuilder: (c, a, _, child) => FadeTransition(opacity: CurvedAnimation(parent: a, curve: easeOut), child: child)));

/// A card in the middle of a dimmed screen.
Future<T?> card<T>(BuildContext c, WidgetBuilder build, {bool dismissible = false}) => showGeneralDialog<T>(
  context: c, barrierDismissible: dismissible, barrierLabel: 'Close', barrierColor: const Color(0x993A231B), transitionDuration: const Duration(milliseconds: 260),
  transitionBuilder: (c, a, _, child) => FadeTransition(opacity: a, child: ScaleTransition(scale: Tween(begin: .93, end: 1.0).animate(CurvedAnimation(parent: a, curve: easeOut)), child: child)),
  pageBuilder: (c, _, _) => PopScope(canPop: dismissible, child: SafeArea(minimum: const EdgeInsets.all(20), child: Center(child: Material(type: MaterialType.transparency, child: ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 400), child: MenuCard(child: SingleChildScrollView(child: Builder(builder: build)))))))));

/// Cream card with a thin printed frame, like a cafe menu.
class MenuCard extends StatelessWidget {
  const MenuCard({super.key, required this.child, this.padding = const EdgeInsets.all(18)});
  final Widget child;
  final EdgeInsets padding;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(7),
    decoration: BoxDecoration(color: cream, borderRadius: BorderRadius.circular(22), boxShadow: const [BoxShadow(color: Color(0x553A231B), blurRadius: 24, offset: Offset(0, 10))]),
    child: Container(padding: padding, decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFDDBB8D), width: 1.6)), child: child));
}

/// Anything pressable: shrinks at once under the finger.
class Press extends StatefulWidget {
  const Press({super.key, required this.onTap, required this.child, required this.label, this.selected});
  final VoidCallback? onTap;
  final Widget child;
  final String label;
  final bool? selected;
  @override
  State<Press> createState() => _PressState();
}

class _PressState extends State<Press> {
  bool _down = false;
  void _set(bool v) => setState(() => _down = v);
  void _tap() {
    Game.of(context).sound.play('tap', .5);
    widget.onTap!();
  }

  @override
  Widget build(BuildContext context) {
    final on = widget.onTap != null;
    return Semantics(
      button: true, enabled: on, label: widget.label, selected: widget.selected, excludeSemantics: true, onTap: on ? _tap : null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: on ? (_) => _set(true) : null, onTapCancel: () => _set(false), onTapUp: (_) => _set(false), onTap: on ? _tap : null,
        child: AnimatedScale(scale: _down ? .95 : 1, duration: Duration(milliseconds: _down ? 80 : 180), curve: easeOut, child: widget.child)));
  }
}

/// An enamel sign of a button: a dark rim and a light inner line.
class Enamel extends StatelessWidget {
  const Enamel(this.text, {super.key, required this.onTap, this.color = tomato, this.lead, this.big = false});
  final String text;
  final Widget? lead;
  final VoidCallback? onTap;
  final Color color;
  final bool big;
  @override
  Widget build(BuildContext context) {
    final k = onTap == null ? const Color(0xFFDACDBC) : color, ink = onTap == null ? mocha : (k.computeLuminance() > .35 ? espresso : Colors.white), r = big ? 20.0 : 16.0;
    return Press(onTap: onTap, label: text, child: Container(
      constraints: BoxConstraints(minHeight: big ? 60 : 48, minWidth: big ? 130 : 0), padding: const EdgeInsets.all(3.5),
      decoration: BoxDecoration(color: k, borderRadius: BorderRadius.circular(r), border: Border.all(color: tone(k, -.38), width: 2), boxShadow: _shade),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: big ? 14 : 12, vertical: 6),
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(r - 5), border: Border.all(color: tone(k, .45), width: 1.4)),
        child: Row(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
          if (lead != null) ...[lead!, const SizedBox(width: 8)],
          Flexible(child: big ? FittedBox(fit: BoxFit.scaleDown, child: Text(text, maxLines: 1, style: head(22, ink))) : Text(text, textAlign: TextAlign.center, style: head(17, ink))),
        ]))));
  }
}

class RoundIcon extends StatelessWidget {
  const RoundIcon(this.icon, this.label, {super.key, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Press(label: label, onTap: onTap, child: Container(
    width: 48, height: 48, decoration: BoxDecoration(shape: BoxShape.circle, color: cream, border: Border.all(color: const Color(0xFFDDBB8D), width: 1.6), boxShadow: _shade),
    child: Icon(icon, color: espresso, size: 25)));
}

/// Stars and coins, side by side.
class Purse extends StatelessWidget {
  const Purse({super.key});
  @override
  Widget build(BuildContext context) {
    final s = Game.of(context).store;
    Widget pill(Art art, int v, String label) => Semantics(label: '$v $label', excludeSemantics: true, child: Container(
      height: 42, padding: const EdgeInsets.fromLTRB(6, 0, 13, 0),
      decoration: BoxDecoration(color: cream, borderRadius: BorderRadius.circular(21), border: Border.all(color: const Color(0xFFDDBB8D), width: 1.6), boxShadow: _shade),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        art, const SizedBox(width: 5),
        TweenAnimationBuilder(tween: IntTween(begin: v, end: v), duration: const Duration(milliseconds: 600), curve: easeOut, builder: (_, n, _) => Text('$n', style: digits(18))),
      ])));
    return ListenableBuilder(listenable: s, builder: (_, _) => FittedBox(fit: BoxFit.scaleDown, child: Row(mainAxisSize: MainAxisSize.min, children: [
      pill(Art.star(size: 30), s.stars, s.stars == 1 ? 'star' : 'stars'), const SizedBox(width: 8), pill(Art.coin(size: 28), s.coins, 'coins'),
    ])));
  }
}

/// A small picture drawn by the game's own art.
// ignore_for_file: prefer_const_constructors_in_immutables
class Art extends StatelessWidget {
  const Art(this.draw, {super.key, this.size = 40, this.id = ''});
  Art.star({super.key, this.size = 40, bool lit = true}) : draw = ((c, o, r) => drawStar(c, o, r, lit: lit)), id = 'star$lit';
  Art.coin({super.key, this.size = 40}) : draw = drawCoin, id = 'coin';
  Art.goal(GoalType g, int kind, {super.key, this.size = 40}) : id = '$g$kind', draw = ((c, o, r) => switch (g) {
    GoalType.tile => drawPiece(c, o, r * .92, kind),
    GoalType.cake => drawPiece(c, o, r * .92, cake),
    GoalType.crate => drawCrate(c, o, r * .92, 1),
    GoalType.foam => drawFoam(c, o, r * .84, 0),
    GoalType.stain => drawStain(c, o, r * .96, 2),
  });
  Art.power(Power p, {super.key, this.size = 40}) : id = '$p', draw = ((c, o, r) => drawPiece(c, o, r * .9, -1, p));
  final void Function(Canvas c, Offset o, double r) draw;
  final double size;
  final String id;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(child: CustomPaint(size: Size.square(size), painter: _ArtPaint(this)));
}

class _ArtPaint extends CustomPainter {
  const _ArtPaint(this.art);
  final Art art;
  @override
  void paint(Canvas c, Size z) => art.draw(c, z.center(Offset.zero), z.width / 2);
  @override
  bool shouldRepaint(_ArtPaint o) => o.art.id != art.id;
}

/// A page with a back button and a title.
class Page extends StatelessWidget {
  const Page({super.key, required this.title, required this.child});
  final String title;
  final Widget child;
  @override
  Widget build(BuildContext context) => Scaffold(body: SafeArea(bottom: false, minimum: const EdgeInsets.symmetric(horizontal: 16), child: Center(child: ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 640), child: Column(children: [
      Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Row(children: [
        RoundIcon(Icons.arrow_back_rounded, 'Back', onTap: () => Navigator.of(context).maybePop()),
        const SizedBox(width: 12),
        Expanded(child: Semantics(header: true, child: Text(title, style: head(26), maxLines: 1, overflow: TextOverflow.ellipsis))),
      ])),
      Expanded(child: child),
    ])))));
}

/// Someone from the cafe, head and shoulders.
class Portrait extends StatelessWidget {
  const Portrait(this.who, {super.key, this.size = 120, this.happy = false});
  final Who who;
  final double size;
  final bool happy;
  @override
  Widget build(BuildContext context) => Art((c, o, r) {
    c.clipRect(Rect.fromCircle(center: o, radius: r));
    if (who.look case final k?) {
      c.at(o.dx, o.dy - r * .02, r * .76, () => drawPerson(c, k, happy: happy));
    } else {
      c.at(o.dx, o.dy + r * .98, r * .54, () => drawCat(c, Pose.sit, 1, happy: happy));
    }
  }, size: size, id: '${who.name}$happy');
}

/// The cafe folk talk; tap to go on.
Future<void> talk(BuildContext context, List<(Who, String)> lines) => showGeneralDialog<void>(
  context: context, barrierColor: const Color(0x663A231B), transitionDuration: const Duration(milliseconds: 280),
  transitionBuilder: (c, a, _, child) => FadeTransition(opacity: a, child: SlideTransition(position: Tween(begin: const Offset(0, .05), end: Offset.zero).animate(CurvedAnimation(parent: a, curve: easeOut)), child: child)),
  pageBuilder: (_, _, _) => _Talk(lines));

class _Talk extends StatefulWidget {
  const _Talk(this.lines);
  final List<(Who, String)> lines;
  @override
  State<_Talk> createState() => _TalkState();
}

class _TalkState extends State<_Talk> {
  int _n = 0;
  void _next() {
    if (_n + 1 >= widget.lines.length) return Navigator.pop(context);
    setState(() => _n++);
    if (widget.lines[_n].$1 == Who.biscuit) Game.of(context).sound.play('meow', .6);
  }

  @override
  Widget build(BuildContext context) {
    final (who, text) = widget.lines[_n];
    final last = _n + 1 == widget.lines.length;
    return PopScope(canPop: false, child: Material(type: MaterialType.transparency, child: Press(label: '${who.label}: $text. Next', onTap: _next, child: SizedBox.expand(child: SafeArea(minimum: const EdgeInsets.fromLTRB(14, 0, 14, 24), child: Align(alignment: Alignment.bottomCenter, child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 520),
      child: AnimatedSwitcher(duration: const Duration(milliseconds: 200), switchInCurve: easeOut, layoutBuilder: (now, _) => now!, child: Column(key: ValueKey(_n), mainAxisSize: MainAxisSize.min, crossAxisAlignment: who == Who.juno ? CrossAxisAlignment.start : CrossAxisAlignment.end, children: [
        Padding(padding: const EdgeInsets.symmetric(horizontal: 12), child: Portrait(who, size: 176, happy: _n.isOdd)),
        SizedBox(width: double.infinity, child: MenuCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(who.label, style: head(19, switch (who) { Who.juno => teal, Who.pip => tomato, Who.fennel => plum, Who.biscuit => const Color(0xFF9A5413) })),
          const SizedBox(height: 4),
          Text(text, style: body(17, espresso)),
          const SizedBox(height: 8),
          Align(alignment: Alignment.centerRight, child: Text(last ? 'Tap to close' : 'Tap to go on', style: body(13))),
        ]))),
      ])))))))));
  }
}

/// One restored piece close up, for the style cards.
class SlotView extends StatelessWidget {
  const SlotView(this.area, this.slot, this.style, {super.key});
  final int area, slot, style;
  @override
  Widget build(BuildContext context) => RepaintBoundary(child: ClipRRect(borderRadius: BorderRadius.circular(12), child: CustomPaint(size: Size.infinite, painter: _SlotPaint(area, slot, style))));
}

class _SlotPaint extends CustomPainter {
  const _SlotPaint(this.area, this.slot, this.style);
  final int area, slot, style;
  @override
  void paint(Canvas c, Size z) {
    final s = areas[area].slots[slot];
    c.drawRect(Offset.zero & z, down(Offset.zero & z, latte, tone(latte, -.08)));
    c.translate(z.width / 2, z.height / 2);
    c.scale(z.shortestSide / s.size * (s.cover ? 1 : .98));
    c.translate(-s.at.dx, -s.at.dy);
    paintSlot(c, s, style);
  }

  @override
  bool shouldRepaint(_SlotPaint o) => o.area != area || o.slot != slot || o.style != style;
}

/// The living scene. The furniture is painted once into a picture; only the cat and visitors move.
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
  late final _life = AnimationController.unbounded(vsync: this), _place = AnimationController(vsync: this, duration: const Duration(milliseconds: 620), value: 1);
  Size _size = Size.zero;
  double _ratio = 1;
  List<ui.Image> _layers = [];
  int? _moving;
  List<int> _old = [];
  bool _party = false;

  @override
  void initState() {
    super.initState();
    _place.addStatusListener((s) {
      if (s == AnimationStatus.completed) setState(() => _bake(null));
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final size = MediaQuery.sizeOf(context), ratio = min(3.0, MediaQuery.devicePixelRatioOf(context));
    if (size != _size || ratio != _ratio) {
      _size = size;
      _ratio = ratio;
      _bake(null);
    }
    _run();
  }

  void _run() {
    final still = calmOf(context);
    if (still) _life.stop();
    if (!still && !_life.isAnimating) _life.repeat(min: 0, max: 3600, period: const Duration(hours: 1));
  }

  @override
  void didUpdateWidget(Scene old) {
    super.didUpdateWidget(old);
    _run();
    final (count, area, slot) = widget.placed;
    if (count != old.placed.$1 && area == widget.area && !calmOf(context)) return _show(slot, [...widget.styles]..[slot] = undone, true);
    if (listEquals(old.styles, widget.styles)) return;
    final n = [for (var i = 0; i < slotsPerArea; i++) if (old.styles[i] != widget.styles[i]) i];
    if (n.length == 1 && !calmOf(context)) return _show(n.single, old.styles, false);
    _place.value = 1;
    _bake(null);
  }

  /// A quick look at a style, or the full celebration once the job is done.
  void _show(int slot, List<int> before, bool party) {
    _old = before;
    _party = party;
    _bake(slot);
    _place.duration = Duration(milliseconds: party ? 700 : 260);
    _place.forward(from: 0);
  }

  ui.Image _paint(void Function(Canvas) f) {
    final r = ui.PictureRecorder(), c = Canvas(r)..scale(_ratio);
    fitScene(c, _size);
    f(c);
    final p = r.endRecording(), img = p.toImageSync((_size.width * _ratio).ceil(), (_size.height * _ratio).ceil());
    p.dispose();
    return img;
  }

  /// One finished picture, or two with a gap between them for the piece that is moving.
  void _bake(int? moving) {
    for (final l in _layers) {
      l.dispose();
    }
    final a = widget.area, s = widget.styles;
    _moving = moving;
    if (moving == null) {
      _layers = [_paint((c) => paintArea(c, a, s))];
    } else if (areas[a].slots[moving].cover) {
      _layers = [_paint((c) => paintArea(c, a, _old)), _paint((c) => paintArea(c, a, s))];
    } else {
      _layers = [_paint((c) => paintArea(c, a, s, end: moving)), _paint((c) => paintArea(c, a, s, first: moving + 1))];
    }
  }

  @override
  void dispose() {
    _life.dispose();
    _place.dispose();
    for (final l in _layers) {
      l.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final done = widget.styles.where((s) => s != undone).length;
    return Semantics(image: true, label: '${areas[widget.area].name}, $done of $slotsPerArea jobs done', child: RepaintBoundary(child: CustomPaint(size: _size, painter: _ScenePaint(this, done))));
  }
}

class _ScenePaint extends CustomPainter {
  _ScenePaint(this.s, this.done) : super(repaint: Listenable.merge([s._life, s._place]));
  final _SceneState s;
  final int done;

  @override
  void paint(Canvas c, Size z) {
    final t = s._place.value, layers = s._layers, moving = s._moving;
    void layer(int n) => c.drawImageRect(layers[n], Rect.fromLTWH(0, 0, layers[n].width.toDouble(), layers[n].height.toDouble()), Offset.zero & z, Paint()..filterQuality = FilterQuality.low);
    c.save();
    c.clipRect(Offset.zero & z);
    layer(0);
    if (moving != null) {
      final slot = areas[s.widget.area].slots[moving];
      if (slot.cover) {
        c.save();
        c.clipRect(Rect.fromLTWH(0, 0, z.width * easeOut.transform(t), z.height));
        layer(1);
        c.restore();
      } else {
        c.save();
        fitScene(c, z);
        final p = spring.transform(t), foot = slot.at.dy + slot.size * .3;
        c.translate(slot.at.dx, foot);
        c.scale(.8 + .2 * p, .68 + .32 * p);
        c.translate(-slot.at.dx, -foot);
        paintSlot(c, slot, s.widget.styles[moving]);
        c.restore();
        layer(1);
      }
    }
    fitScene(c, z);
    paintLife(c, s.widget.area, done, s._life.value % 3600, happy: s._party && t < 1);
    if (moving != null && s._party && t < 1) {
      final slot = areas[s.widget.area].slots[moving];
      for (var n = 0; n < 14; n++) {
        final o = slot.at + polar(n * .449, (slot.cover ? 46 : slot.size * .5) * easeOut.transform(t));
        n % 3 == 0 ? drawStar(c, o, 3.4 * (1 - t)) : c.drawCircle(o, 3.6 * (1 - t), fill(Colors.white.withValues(alpha: .8 * (1 - t))));
      }
    }
    c.restore();
  }

  @override
  bool shouldRepaint(_ScenePaint o) => true;
}
