import 'dart:math';
import 'package:flutter/material.dart' hide Page;
import 'package:flutter/services.dart';
import '../audio.dart';
import '../garden.dart';
import '../store.dart';
import 'scene.dart';

const ink = Color(0xFF16323D), dusk = Color(0xFF4A6470), paper = Color(0xFFFFF8E8), sand = Color(0xFFF1E0BC), gilt = Color(0xFFD9A441);
const saffron = Color(0xFFFFB62E), ruby = Color(0xFFC93247), lagoon = Color(0xFF138A83);
const easeOut = Cubic(.23, 1, .32, 1), spring = Cubic(.3, 1.5, .5, 1);
const _shade = [BoxShadow(color: Color(0x4016323D), blurRadius: 10, offset: Offset(0, 4))];

TextStyle head(double s, [Color c = ink]) => TextStyle(fontFamily: 'Oswald', fontWeight: FontWeight.w600, fontSize: s, color: c, height: 1.2, letterSpacing: .2);
TextStyle body([double s = 16, Color c = dusk]) => TextStyle(fontFamily: 'Figtree', fontWeight: FontWeight.w500, fontSize: s, color: c, height: 1.4);
TextStyle digits(double s, [Color c = ink]) => TextStyle(fontFamily: 'Figtree', fontWeight: FontWeight.w700, fontSize: s, color: c, height: 1.1, fontFeatures: const [FontFeature.tabularFigures()]);
Color tone(Color c, double k) => Color.lerp(c, k > 0 ? Colors.white : Colors.black, k.abs())!;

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
  context: c, barrierDismissible: dismissible, barrierLabel: 'Close', barrierColor: const Color(0xA616323D), transitionDuration: const Duration(milliseconds: 260),
  transitionBuilder: (c, a, _, child) => FadeTransition(opacity: a, child: ScaleTransition(scale: Tween(begin: .93, end: 1.0).animate(CurvedAnimation(parent: a, curve: easeOut)), child: child)),
  pageBuilder: (c, _, _) => PopScope(canPop: dismissible, child: SafeArea(minimum: const EdgeInsets.all(20), child: Center(child: Material(type: MaterialType.transparency, child: ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 400), child: Panel(crest: true, child: SingleChildScrollView(child: SizedBox(width: 300, child: Builder(builder: build))))))))));

/// Parchment held in a turquoise tile frame, with a star at the top when it is a [crest]ed card.
class Panel extends StatelessWidget {
  const Panel({super.key, required this.child, this.padding = const EdgeInsets.all(18), this.crest = false});
  final Widget child;
  final EdgeInsets padding;
  final bool crest;
  @override
  Widget build(BuildContext context) {
    final box = Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF1FA39A), Color(0xFF0D6E6B)]), borderRadius: BorderRadius.circular(26), boxShadow: const [BoxShadow(color: Color(0x6616323D), blurRadius: 26, offset: Offset(0, 12))]),
      child: Container(
        padding: crest ? padding + const EdgeInsets.only(top: 12) : padding,
        decoration: BoxDecoration(color: paper, borderRadius: BorderRadius.circular(21), border: Border.all(color: gilt, width: 2)), child: child));
    return crest ? Stack(clipBehavior: Clip.none, alignment: Alignment.topCenter, children: [box, const Positioned(top: -24, child: Pic('star', size: 54))]) : box;
  }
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

/// A glazed button: light catches its upper half, and it stands on a darker foot.
class Glaze extends StatelessWidget {
  const Glaze(this.text, {super.key, required this.onTap, this.color = lagoon, this.lead, this.big = false});
  final String text;
  final Widget? lead;
  final VoidCallback? onTap;
  final Color color;
  final bool big;
  @override
  Widget build(BuildContext context) {
    final k = onTap == null ? const Color(0xFFCFCBBE) : color, text = onTap == null ? dusk : (k.computeLuminance() > .35 ? ink : Colors.white), r = big ? 22.0 : 17.0;
    return Press(onTap: onTap, label: this.text, child: Container(
      constraints: BoxConstraints(minHeight: big ? 62 : 50, minWidth: big ? 130 : 0), padding: const EdgeInsets.only(bottom: 5),
      decoration: BoxDecoration(color: tone(k, -.36), borderRadius: BorderRadius.circular(r), boxShadow: _shade),
      child: Container(
        constraints: BoxConstraints(minHeight: big ? 57 : 45),
        padding: EdgeInsets.symmetric(horizontal: big ? 16 : 14, vertical: 6),
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(r - 1), border: Border.all(color: tone(k, .4), width: 1.5), gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, stops: const [0, .48, .52, 1], colors: [tone(k, .2), tone(k, .08), k, k])),
        child: Row(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
          if (lead != null) ...[lead!, const SizedBox(width: 8)],
          Flexible(child: big ? FittedBox(fit: BoxFit.scaleDown, child: Text(this.text, maxLines: 1, style: head(22, text))) : Text(this.text, textAlign: TextAlign.center, style: head(17, text))),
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
    width: 48, height: 48, decoration: BoxDecoration(shape: BoxShape.circle, color: paper, border: Border.all(color: gilt, width: 2), boxShadow: _shade),
    child: Icon(icon, color: ink, size: 25)));
}

/// Stars and coins, side by side.
class Purse extends StatelessWidget {
  const Purse({super.key});
  @override
  Widget build(BuildContext context) {
    final s = Game.of(context).store;
    Widget pill(String pic, int v, String label) => Semantics(label: '$v $label', excludeSemantics: true, child: Container(
      height: 42, padding: const EdgeInsets.fromLTRB(4, 0, 14, 0),
      decoration: BoxDecoration(color: paper, borderRadius: BorderRadius.circular(21), border: Border.all(color: gilt, width: 2), boxShadow: _shade),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Pic(pic, size: 34), const SizedBox(width: 5),
        TweenAnimationBuilder(tween: IntTween(begin: v, end: v), duration: const Duration(milliseconds: 600), curve: easeOut, builder: (_, n, _) => Text('$n', style: digits(18))),
      ])));
    return ListenableBuilder(listenable: s, builder: (_, _) => FittedBox(fit: BoxFit.scaleDown, child: Row(mainAxisSize: MainAxisSize.min, children: [
      pill('star', s.stars, s.stars == 1 ? 'star' : 'stars'), const SizedBox(width: 8), pill('coin', s.coins, 'coins'),
    ])));
  }
}

/// One of the rendered pictures in assets/pieces.
class Pic extends StatelessWidget {
  const Pic(this.name, {super.key, this.size = 40, this.turn = 0});
  final String name;
  final double size;
  final int turn;
  @override
  Widget build(BuildContext context) => RotatedBox(quarterTurns: turn, child: Image.asset('assets/pieces/$name.webp', width: size, height: size, filterQuality: FilterQuality.medium, excludeFromSemantics: true));
}

/// A page with a back button and a title.
class Page extends StatelessWidget {
  const Page({super.key, required this.title, required this.child});
  final String title;
  final Widget child;
  @override
  Widget build(BuildContext context) => AnnotatedRegion(value: SystemUiOverlayStyle.dark, child: Scaffold(body: SafeArea(bottom: false, minimum: const EdgeInsets.symmetric(horizontal: 16), child: Center(child: ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 640), child: Column(children: [
      Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Row(children: [
        RoundIcon(Icons.arrow_back_rounded, 'Back', onTap: () => Navigator.of(context).maybePop()),
        const SizedBox(width: 12),
        Expanded(child: Semantics(header: true, child: Text(title, style: head(26), maxLines: 1, overflow: TextOverflow.ellipsis))),
      ])),
      Expanded(child: child),
    ]))))));
}

/// A friend, head and shoulders, with the lower edge faded away.
class Portrait extends StatelessWidget {
  const Portrait(this.who, {super.key, this.size = 120, this.happy = false});
  final Who who;
  final double size;
  final bool happy;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(child: Image.asset('assets/people/${who.name}${happy ? 1 : 0}.webp', width: size, height: size, filterQuality: FilterQuality.medium, gaplessPlayback: true));
}

/// The friends talk; tap to go on.
Future<void> talk(BuildContext context, List<(Who, String)> lines) => showGeneralDialog<void>(
  context: context, barrierColor: const Color(0x6616323D), transitionDuration: const Duration(milliseconds: 280),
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
    if (widget.lines[_n].$1 == Who.moti) Game.of(context).sound.play('call', .5);
  }

  @override
  Widget build(BuildContext context) {
    final (who, text) = widget.lines[_n];
    final last = _n + 1 == widget.lines.length;
    return PopScope(canPop: false, child: Material(type: MaterialType.transparency, child: Press(label: '${who.label}: $text. Next', onTap: _next, child: SizedBox.expand(child: SafeArea(minimum: const EdgeInsets.fromLTRB(14, 0, 14, 24), child: Align(alignment: Alignment.bottomCenter, child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 520),
      child: AnimatedSwitcher(duration: const Duration(milliseconds: 200), switchInCurve: easeOut, layoutBuilder: (now, _) => now!, child: Column(key: ValueKey(_n), mainAxisSize: MainAxisSize.min, crossAxisAlignment: who == Who.laleh ? CrossAxisAlignment.start : CrossAxisAlignment.end, children: [
        Portrait(who, size: 210, happy: _n.isOdd),
        Transform.translate(offset: const Offset(0, -4), child: SizedBox(width: double.infinity, child: Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(who.label, style: head(19, who.color)),
          const SizedBox(height: 4),
          Text(text, style: body(17, ink)),
          const SizedBox(height: 8),
          Align(alignment: Alignment.centerRight, child: Text(last ? 'Tap to close' : 'Tap to go on', style: body(13))),
        ])))),
      ])))))))));
  }
}

/// One garden piece close up, for the style cards.
class SlotView extends StatelessWidget {
  const SlotView(this.area, this.slot, this.style, {super.key});
  final int area, slot, style;
  @override
  Widget build(BuildContext context) => ClipRRect(borderRadius: BorderRadius.circular(12), child: DecoratedBox(
    decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [areas[area].low, tone(const Color(0xFF8DB04E), area == 5 ? -.35 : .1)])),
    // Paving is far wider than a card, so its star is shown instead of all of it.
    child: slot == 0 && style != undone
      ? ClipRect(child: Transform.scale(scale: 2.1, alignment: const Alignment(0, -.36), child: layerImage(area, slot, style, width: 480, fit: BoxFit.cover)))
      : Padding(padding: const EdgeInsets.all(5), child: layerImage(area, slot, style, width: 360, fit: BoxFit.contain))));
}

/// Drifting petals by day and fireflies by night.
class Drift extends StatefulWidget {
  const Drift(this.night, {super.key});
  final bool night;
  @override
  State<Drift> createState() => _DriftState();
}

class _DriftState extends State<Drift> with SingleTickerProviderStateMixin {
  late final _t = AnimationController(vsync: this, duration: const Duration(seconds: 60));
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    calmOf(context) ? _t.stop() : _t.repeat();
  }

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(child: RepaintBoundary(child: CustomPaint(size: Size.infinite, painter: _DriftPaint(_t, widget.night))));
}

class _DriftPaint extends CustomPainter {
  _DriftPaint(this.t, this.night) : super(repaint: t);
  final Animation<double> t;
  final bool night;
  static const _petals = [Color(0xE6FFFFFF), Color(0xE6F9B8CC), Color(0xE6FFD36A)];
  @override
  void paint(Canvas c, Size z) {
    final r = Random(3);
    for (var n = 0; n < 16; n++) {
      final x = r.nextDouble(), y = r.nextDouble(), turns = 1 + n % 4, a = 2 * pi * (t.value * turns * 2 + x);
      if (night) {
        final o = Offset((x + .05 * sin(a)) * z.width, (.35 + y * .5 + .03 * cos(a * 2)) * z.height), glow = .5 + .5 * sin(a * 3 + n);
        c.drawCircle(o, 7, Paint()..color = const Color(0xFFFFE07A).withValues(alpha: .22 * glow));
        c.drawCircle(o, 2.2, Paint()..color = const Color(0xFFFFF3B8).withValues(alpha: glow));
      } else {
        final p = (y + t.value * turns) % 1.0;
        c.save();
        c.translate((x + .06 * sin(a) + p * .12) * z.width, (p * 1.1 - .05) * z.height);
        c.rotate(a);
        c.scale(1, .35 + .65 * cos(a * 2).abs());
        c.drawOval(const Rect.fromLTWH(-4.5, -3, 9, 6), Paint()..color = _petals[n % 3]);
        c.restore();
      }
    }
  }

  @override
  bool shouldRepaint(_DriftPaint o) => o.night != night;
}
