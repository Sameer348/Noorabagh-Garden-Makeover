import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/material.dart' hide Page;
import 'package:flutter/scheduler.dart';
import '../art/draw.dart';
import '../art/people.dart';
import '../art/pieces.dart';
import '../cafe.dart' show Who;
import '../game/board.dart';
import '../game/levels.dart';
import '../store.dart';
import 'widgets.dart';

/// Pieces to clear before the cat is ready to pounce.
const catFull = 50;

/// What is new, shown before the level that brings it in, with a picture of it.
final _tips = <int, (Art, String)>{
  0: (Art.goal(GoalType.tile, 0, size: 52), 'Slide two neighbours to line up three of a kind.'),
  1: (Art.power(Power.row, size: 52), 'Line up four to make a rolling pin. Tap it or slide it to clear a whole line.'),
  2: (Art.power(Power.mouse, size: 52), 'A square of four winds up a mouse. It runs to something you need.'),
  3: (Art.power(Power.bomb, size: 52), 'An L or T shape makes a kettle. Five in a line make a rainbow latte.'),
  4: (Art((c, o, r) => c.at(o.dx, o.dy + r * .16, r * .72, () => catFace(c)), size: 52, id: 'cat'), 'Every match fills Biscuit\'s meter. When it is full, tap him and he pounces!'),
  5: (Art.goal(GoalType.stain, 0, size: 52), 'Coffee stains hide under some pieces. Match on top to wipe them up.'),
  8: (Art.power(Power.rainbow, size: 52), 'Slide two special pieces together for a much bigger effect.'),
  15: (Art.goal(GoalType.crate, 0, size: 52), 'Match beside a crate to open it.'),
  30: (Art.goal(GoalType.cake, 0, size: 52), 'Cakes cannot be matched. Clear the way and bring them down to the counter.'),
  45: (Art.goal(GoalType.foam, 0, size: 52), 'Milk foam creeps along if you leave it alone. Match beside it to pop it.'),
  60: (Art((c, o, r) => drawCrate(c, o, r * .9, 2), size: 52, id: 'strapped'), 'Strapped crates need two matches beside them.'),
  62: (Art.goal(GoalType.stain, 0, size: 52), 'Dark stains need two wipes.'),
};

const _backs = [
  (Color(0xFF8CCBE0), Color(0xFFFBE9CF)), (Color(0xFF7DB0A6), Color(0xFFF6E8CF)), (Color(0xFFE9A78D), Color(0xFFFBEBD3)),
  (Color(0xFFF0B79C), Color(0xFFFFF1DC)), (Color(0xFF8FCFE0), Color(0xFFDDEBBB)), (Color(0xFF6A5C9C), Color(0xFFF7B08E)),
];

/// Where every piece is drawn right now, and the short-lived effects on top.
class BoardView extends ChangeNotifier {
  BoardView(this.b, this.calm) {
    sync();
  }
  final Board b;
  final bool calm;
  final _rng = Random();
  final tiles = <Tile, Spot>{};
  late List<int> box, stain;
  late List<bool> foam;
  final bits = <Bit>[];
  final fx = <(Fx, double start, double life)>[];
  double clock = 0, shake = 0;
  int? held;
  (int, int)? hint;
  bool aiming = false;
  void Function(double)? _job;
  double _from = 0, _dur = 0;
  Completer<void>? _done;

  /// Plain pieces painted once, since a board shows sixty of them in every frame.
  final _sprites = <int, ui.Image>{};
  double _spriteSize = 0;
  ui.Image sprite(int kind, double r, double ratio) {
    final px = r * ratio;
    if ((px - _spriteSize).abs() > .5) {
      _clearSprites();
      _spriteSize = px;
    }
    return _sprites[kind] ??= () {
      final rec = ui.PictureRecorder(), side = (px * 2.6).ceil();
      drawPiece(Canvas(rec), Offset(side / 2, side / 2), px, kind);
      final p = rec.endRecording(), img = p.toImageSync(side, side);
      p.dispose();
      return img;
    }();
  }

  void _clearSprites() {
    for (final i in _sprites.values) {
      i.dispose();
    }
    _sprites.clear();
  }

  @override
  void dispose() {
    _clearSprites();
    super.dispose();
  }

  void sync() {
    tiles
      ..clear()
      ..addAll({for (var i = 0; i < cells; i++) if (b.tiles[i] != null) b.tiles[i]!: Spot((i % cols).toDouble(), (i ~/ cols).toDouble())});
    box = [...b.box];
    stain = [...b.stain];
    foam = [...b.foam];
  }

  void step(double dt) {
    clock += dt;
    shake = max(0, shake - dt * 3);
    for (final p in bits) {
      p.life -= dt;
      p.at += p.v * dt;
      p.v += const Offset(0, 14) * dt;
    }
    bits.removeWhere((p) => p.life <= 0);
    fx.removeWhere((f) => clock - f.$2 > f.$3);
    if (_job case final job?) {
      final t = _dur <= 0 ? 1.0 : min(1.0, (clock - _from) / _dur);
      job(t);
      if (t >= 1) {
        _job = null;
        _done!.complete();
      }
    }
    notifyListeners();
  }

  Future<void> run(double seconds, void Function(double t) f) {
    _from = clock;
    _dur = seconds;
    _job = f;
    return (_done = Completer()).future;
  }

  void burst(int cell, Color k, [int n = 6]) {
    for (var q = 0; q < (calm ? 2 : n); q++) {
      final a = _rng.nextDouble() * 2 * pi;
      bits.add(Bit(Offset(cell % cols + .5, cell ~/ cols + .5), Offset(cos(a), sin(a) - .6) * (2 + _rng.nextDouble() * 3), k, .35 + _rng.nextDouble() * .3));
    }
  }
}

class Spot {
  Spot(this.x, this.y);
  double x, y, scale = 1, sy = 1, alpha = 1;
}

class Bit {
  Bit(this.at, this.v, this.color, this.life);
  Offset at, v;
  final Color color;
  double life;
}

class Play extends StatefulWidget {
  const Play(this.level, {super.key, this.seed});
  final int level;
  final int? seed;
  @override
  State<Play> createState() => PlayState();
}

class PlayState extends State<Play> with SingleTickerProviderStateMixin {
  late final _store = Game.of(context).store, _sound = Game.of(context).sound;
  late final int _id = levelFor(widget.level);
  late Board board = openLevel(_id, seed: widget.seed);
  late BoardView view = BoardView(board, calmOf(context));
  late int moves = movesFor(_id);
  late List<int> _left = [for (final g in board.goals) g.left];
  int meter = 0;
  late final Ticker _ticker = createTicker(_tick);
  Duration _last = Duration.zero;
  bool busy = true;
  double _idle = 0;
  Offset? _down;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _ticker.start();
      _sound.music('puzzle');
      _begin();
    });
  }

  @override
  void dispose() {
    _ticker.dispose();
    view.dispose();
    super.dispose();
  }

  void _tick(Duration t) {
    final dt = min(.05, (t - _last).inMicroseconds / 1e6);
    _last = t;
    if (!busy && !view.aiming) {
      _idle += dt;
      if (_idle > (widget.level == 0 ? 1.2 : 6) && view.hint == null) view.hint = botMove(board);
    }
    view.step(dt);
  }

  Future<void> _begin() async {
    await card<void>(context, (c) => _Start(widget.level, board.goals, _tips[widget.level]));
    if (mounted) setState(() => busy = false);
  }

  void _wake() {
    _idle = 0;
    view.hint = null;
  }

  // Input ---------------------------------------------------------------

  int? _cell(Offset p, double s) {
    final c = (p.dx / s).floor(), r = (p.dy / s).floor();
    return c < 0 || r < 0 || c >= cols || r >= rows ? null : r * cols + c;
  }

  void _press(Offset p, double s) {
    if (busy) return;
    _wake();
    final i = _cell(p, s);
    if (i == null) return;
    if (view.aiming) {
      if ((board.tiles[i] != null && board.tiles[i]!.kind != cake) || board.box[i] > 0) _spoon(i);
      return;
    }
    if (board.tiles[i] == null) return;
    final h = view.held;
    if (h != null && h != i && Board.adjacent(h, i)) {
      view.held = null;
      _move(h, i);
      return;
    }
    view.held = i;
    _down = p;
  }

  void _drag(Offset p, double s) {
    final d = _down, h = view.held;
    if (d == null || h == null || busy) return;
    final v = p - d;
    if (v.distance < s * .4) return;
    _down = null;
    view.held = null;
    final to = v.dx.abs() > v.dy.abs() ? (v.dx > 0 ? (h % cols < cols - 1 ? h + 1 : null) : (h % cols > 0 ? h - 1 : null)) : h + (v.dy > 0 ? cols : -cols);
    to != null && to >= 0 && to < cells ? _move(h, to) : _sound.play('nope', .5);
  }

  void _lift() {
    final h = view.held;
    if (_down == null || h == null || busy) return;
    _down = null;
    // A plain tap sets off a power piece; on anything else it selects.
    if (board.tiles[h]!.power != Power.none) {
      view.held = null;
      _move(h, h);
    }
  }

  // Turns ---------------------------------------------------------------

  Future<void> _move(int a, int b) async {
    if (busy || board.tiles[a] == null) return;
    if (board.tiles[b] == null) return _sound.play('nope', .5); // a crate or a gap: say so
    busy = true;
    final x = view.tiles[board.tiles[a]!]!, y = view.tiles[board.tiles[b]!]!, ok = a == b || board.canSwap(a, b);
    if (a != b) {
      final x0 = Offset(x.x, x.y), y0 = Offset(y.x, y.y);
      _sound.play(ok ? 'swap' : 'nope', .5);
      void slide(double t) {
        final p = Offset.lerp(x0, y0, t)!, q = Offset.lerp(y0, x0, t)!;
        x..x = p.dx..y = p.dy;
        y..x = q.dx..y = q.dy;
      }
      await view.run(ok ? .16 : .24, ok ? (t) => slide(easeOut.transform(t)) : (t) => slide(sin(t * pi) * .55));
      if (!mounted) return;
      if (!ok) {
        slide(0);
        busy = false;
        return;
      }
    }
    setState(() => moves--);
    await _show(board.play(a, b));
    if (mounted) await _settle();
  }

  Future<void> _show(List<Beat> beats) async {
    for (final (n, beat) in beats.indexed) {
      await _clear(beat, n);
      if (!mounted) return;
      await _fall(beat);
      if (!mounted) return;
    }
    view.sync();
  }

  Future<void> _clear(Beat beat, int chain) {
    const tick = .034, puff = .2;
    final bornAt = {for (final (_, at, from) in beat.born) for (final i in from) i: at};
    final heard = <Object>{};
    void once(String s, [double v = .5]) {
      if (heard.add(s)) _sound.play(s, v);
    }
    if (beat.grow == null) once('pop${min(chain, 4)}', .55);
    if (beat.fx.isNotEmpty) _sound.buzz(strong: true);
    return view.run(puff + beat.lastDelay * tick, (t) {
      final now = t * (puff + beat.lastDelay * tick);
      for (final f in beat.fx) {
        if (now < f.delay * tick || !heard.add(f)) continue;
        view.fx.add((f, view.clock, switch (f.power) { Power.none => .8, Power.mouse => .3, _ => .6 }));
        if (!view.calm && f.power == Power.bomb) view.shake = f.size > 2 ? 1 : .6;
        _sound.play(switch (f.power) { Power.bomb => 'bang', Power.rainbow => 'swirl', Power.mouse => 'mouse', Power.none => 'meow', _ => 'roll' }, .55);
      }
      for (final (i, left, d) in beat.boxes) {
        if (now < d * tick || !heard.add(('box', i))) continue;
        view.box[i] = left;
        view.burst(i, view.foam[i] ? cream : const Color(0xFFC98B52), 8);
        once(view.foam[i] ? 'foam' : 'crate');
      }
      for (final (i, left, d) in beat.stains) {
        if (now < d * tick || !heard.add(('stain', i))) continue;
        view.stain[i] = left;
        view.burst(i, const Color(0xFFB98256), 5);
      }
      for (final (tile, i, d) in beat.gone) {
        final q = ((now - d * tick) / puff).clamp(0.0, 1.0), s = view.tiles[tile];
        if (s == null || q <= 0) continue;
        if (heard.add(tile) && tile.kind >= 0) view.burst(i, pieceColors[tile.kind]);
        final to = bornAt[i];
        if (tile.kind == cake) {
          // Handed over: it slips off the bottom of the board.
          once('cake', .6);
          s..y = i ~/ cols + q * .8..alpha = 1 - q;
        } else if (to != null) {
          // Pieces that make a power piece slide together.
          s.x = i % cols + (to % cols - i % cols) * easeOut.transform(q);
          s.y = i ~/ cols + (to ~/ cols - i ~/ cols) * easeOut.transform(q);
          s.alpha = q < .8 ? 1 : (1 - q) * 5;
        } else {
          s.scale = q < .3 ? 1 + q * .5 : 1.15 * (1 - (q - .3) / .7);
        }
      }
    }).then((_) {
      if (!mounted) return;
      for (final (tile, _, _) in beat.gone) {
        view.tiles.remove(tile);
      }
      for (final (tile, at, _) in beat.born) {
        view.tiles[tile] = Spot((at % cols).toDouble(), (at ~/ cols).toDouble());
      }
      if (beat.grow case (_, final to)) {
        view.box[to] = 1;
        view.foam[to] = true;
        view.burst(to, cream, 5);
        _sound.play('foam', .35);
      }
      setState(() {
        _left = beat.goals;
        if (beat.grow == null) meter = min(catFull, meter + beat.gone.length);
      });
    });
  }

  Future<void> _fall(Beat beat) {
    if (beat.falls.isEmpty) return view.run(.05, (_) {});
    return view.run(.1 + .052 * beat.ticks, (t) {
      final now = pow(t, 1.25) * (beat.ticks + .9);
      beat.falls.forEach((tile, path) {
        final s = view.tiles.putIfAbsent(tile, () => Spot(path.first.$3.toDouble(), path.first.$2.toDouble()));
        final (endTick, er, ec) = path.last;
        if (now >= endTick) {
          // A soft squash on landing.
          s..x = ec.toDouble()..y = er.toDouble()..alpha = 1..sy = 1 - .13 * sin(min(1, (now - endTick) / .9) * pi);
          return;
        }
        for (var n = 1; n < path.length; n++) {
          if (now > path[n].$1) continue;
          final (t0, r0, c0) = path[n - 1];
          final (t1, r1, c1) = path[n];
          final q = ((now - t0) / (t1 - t0)).clamp(0.0, 1.0);
          s..x = c0 + (c1 - c0) * q..y = r0 + (r1 - r0) * q;
          break;
        }
        s.alpha = s.y < -.5 ? 0 : 1;
      });
    }).then((_) {
      for (final s in view.tiles.values) {
        s.sy = 1;
      }
    });
  }

  Future<void> _settle() async {
    if (board.won) return _won();
    if (moves <= 0) return _lost();
    if (!board.hasMove()) await _mix();
    if (!mounted) return;
    _wake();
    setState(() => busy = false);
  }

  Future<void> _mix() async {
    _sound.play('swirl', .4);
    await view.run(.18, (t) {
      for (final s in view.tiles.values) {
        s.scale = 1 - t * .9;
      }
    });
    if (!mounted) return;
    board.shuffle();
    view.sync();
    await view.run(.24, (t) {
      for (final s in view.tiles.values) {
        s.scale = .1 + .9 * easeOut.transform(t);
      }
    });
  }

  // Helpers -------------------------------------------------------------

  Future<void> _stir() async {
    if (busy || !_store.useStir()) return;
    setState(() => busy = true);
    view..aiming = false..held = null;
    await _mix();
    if (!mounted) return;
    _wake();
    setState(() => busy = false);
  }

  Future<void> _spoon(int i) async {
    if (!_store.useSpoon()) return setState(() => view.aiming = false);
    busy = true;
    setState(() => view.aiming = false);
    _sound.buzz(strong: true);
    await _show(board.spoon(i));
    if (mounted) await _settle();
  }

  Future<void> _pounce() async {
    if (busy || meter < catFull) return;
    _wake();
    busy = true;
    view..aiming = false..held = null;
    await _show(board.pounce());
    if (!mounted) return;
    // Emptied afterwards, so his own swipes do not fill it again.
    setState(() => meter = 0);
    await _settle();
  }

  // Endings -------------------------------------------------------------

  Future<void> _won() async {
    _sound..play('win')..buzz(strong: true);
    _store.win(moves); // saved before the party, so closing the app loses nothing
    for (var n = 0; n < 5 && !view.calm; n++) {
      for (var q = 0; q < 4; q++) {
        view.burst(Random().nextInt(cells), pieceColors[Random().nextInt(6)], 7);
      }
      await view.run(.12, (_) {});
      if (!mounted) return;
    }
    _sound.play('star');
    await card<void>(context, (c) => _Won(widget.level, moves * movePay));
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _lost() async {
    _sound.play('lose');
    final r = await card<String>(context, (c) => _Lost(board.goals, _store.coins >= extraCost));
    if (!mounted) return;
    if (r == 'more' && _store.spend(extraCost)) {
      setState(() => moves += extraMoves);
      return _settle();
    }
    if (r == 'again') return _restart();
    Navigator.of(context).pop();
  }

  void _restart() {
    final old = view;
    setState(() {
      board = openLevel(_id);
      view = BoardView(board, calmOf(context));
      moves = movesFor(_id);
      _left = [for (final g in board.goals) g.left];
      meter = 0;
      busy = false;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
    _wake();
  }

  Future<void> _pause() async {
    if (busy) return;
    busy = true;
    final r = await card<String>(context, dismissible: true, (c) => Column(mainAxisSize: MainAxisSize.min, children: [
      Text('Tea break', style: head(26)),
      const SizedBox(height: 16),
      Enamel('Keep playing', big: true, onTap: () => Navigator.pop(c)),
      const SizedBox(height: 14),
      Wrap(spacing: 12, runSpacing: 12, alignment: WrapAlignment.center, children: [
        Enamel('Start over', color: mustard, onTap: () => Navigator.pop(c, 'again')),
        Enamel('Leave level', color: latte, onTap: () => Navigator.pop(c, 'leave')),
      ]),
    ]));
    if (!mounted) return;
    if (r == 'leave') return Navigator.of(context).pop();
    r == 'again' ? _restart() : setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final (a, b) = _backs[_id ~/ levelsPerArea];
    final ratio = MediaQuery.devicePixelRatioOf(context);
    return PopScope(canPop: false, onPopInvokedWithResult: (did, _) => did ? null : _pause(), child: Scaffold(body: DecoratedBox(
      decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [a, b])),
      child: SafeArea(child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 680), child: LayoutBuilder(builder: (_, z) {
        final side = max(120.0, min(z.maxWidth - 18, z.maxHeight - 62 - 98 - 100)), s = side / cols;
        return Column(children: [
          SizedBox(height: 62, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 14), child: Row(children: [
            RoundIcon(Icons.pause_rounded, 'Pause', onTap: _pause),
            Expanded(child: Text('Level ${widget.level + 1}', textAlign: TextAlign.center, style: head(22, a.computeLuminance() < .2 ? cream : espresso))),
            _movesLeft(),
          ]))),
          Expanded(child: ConstrainedBox(constraints: const BoxConstraints(maxHeight: 240), child: Align(alignment: Alignment.bottomCenter, child: SizedBox(width: side, child: _guests())))),
          SizedBox.square(dimension: side, child: Semantics(label: 'Puzzle board, $cols by $rows', child: Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: (e) => _press(e.localPosition, s), onPointerMove: (e) => _drag(e.localPosition, s), onPointerUp: (_) => _lift(), onPointerCancel: (_) => _down = null,
            child: RepaintBoundary(child: CustomPaint(size: Size.square(side), painter: BoardPaint(view, ratio)))))),
          SizedBox(height: 98, child: Center(child: SizedBox(width: min(side, 460), child: _helpers()))),
        ]);
      })))))));
  }

  Widget _movesLeft() => Semantics(label: '$moves moves left', liveRegion: true, excludeSemantics: true, child: AnimatedContainer(
    duration: const Duration(milliseconds: 200), height: 48, padding: const EdgeInsets.symmetric(horizontal: 12),
    decoration: BoxDecoration(color: moves <= 3 ? const Color(0xFFA83022) : espresso, borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFDDBB8D), width: 1.6)),
    child: Row(mainAxisSize: MainAxisSize.min, children: [Text('$moves', style: digits(25, Colors.white)), const SizedBox(width: 5), Text('moves', style: body(13, latte))])));

  /// The people waiting at the counter, each with an order that is one of the goals.
  Widget _guests() => Stack(fit: StackFit.expand, children: [
    RepaintBoundary(child: CustomPaint(painter: _QueuePaint(view, widget.level, _left))),
    Align(alignment: Alignment.bottomCenter, child: Padding(padding: const EdgeInsets.only(bottom: 9), child: Row(children: [
      for (final (n, g) in board.goals.indexed) Expanded(child: FittedBox(fit: BoxFit.scaleDown, child: Semantics(label: '${_left[n]} ${goalName(g)} to go', excludeSemantics: true, child: Container(
        height: 46, padding: const EdgeInsets.fromLTRB(6, 3, 11, 3),
        decoration: BoxDecoration(color: cream, borderRadius: BorderRadius.circular(12), border: Border.all(color: _left[n] <= 0 ? teal : const Color(0xFFDDBB8D), width: 2), boxShadow: const [BoxShadow(color: Color(0x333A231B), blurRadius: 5, offset: Offset(0, 3))]),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Art.goal(g.type, max(0, g.kind), size: 36), const SizedBox(width: 5),
          _left[n] <= 0 ? const Icon(Icons.check_circle_rounded, color: teal, size: 26) : Text('${_left[n]}', style: digits(21)),
        ]))))),
    ]))),
  ]);

  Widget _helpers() => ListenableBuilder(listenable: _store, builder: (_, _) => Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
    _tool(Icons.soup_kitchen_rounded, 'Spoon', _store.spoons, spoonCost, view.aiming, () {
      if (busy) return;
      _wake();
      view.held = null;
      setState(() => view.aiming = !view.aiming);
    }),
    if (view.aiming)
      Flexible(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 10), child: Text('Tap a piece to scoop it up', textAlign: TextAlign.center, style: head(17))))
    else
      Press(
        label: meter < catFull ? 'Biscuit, ${meter * 100 ~/ catFull} percent ready' : 'Biscuit is ready to pounce', onTap: meter < catFull ? null : _pounce,
        child: SizedBox(width: 150, height: 92, child: TweenAnimationBuilder(tween: Tween(begin: 0.0, end: meter / catFull), duration: const Duration(milliseconds: 300), curve: easeOut, builder: (_, v, _) => CustomPaint(painter: _MeterPaint(view, v))))),
    _tool(Icons.autorenew_rounded, 'Stir', _store.stirs, stirCost, false, _stir),
  ]));

  Widget _tool(IconData icon, String name, int left, int cost, bool on, VoidCallback tap) {
    final can = left > 0 || _store.coins >= cost;
    return Press(label: left > 0 ? '$name, $left left' : '$name, costs $cost coins', selected: on, onTap: can ? tap : null, child: Opacity(opacity: can ? 1 : .55, child: SizedBox(width: 74, height: 84, child: Stack(clipBehavior: Clip.none, alignment: Alignment.topCenter, children: [
      Positioned(top: 4, child: Container(
        width: 60, height: 60, decoration: BoxDecoration(color: on ? mustard : cream, borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFFDDBB8D), width: 2), boxShadow: const [BoxShadow(color: Color(0x403A231B), blurRadius: 8, offset: Offset(0, 4))]),
        child: Icon(icon, size: 32, color: espresso))),
      Positioned(bottom: 6, child: Container(
        height: 24, constraints: const BoxConstraints(minWidth: 30), padding: const EdgeInsets.symmetric(horizontal: 7), alignment: Alignment.center,
        decoration: BoxDecoration(color: teal, borderRadius: BorderRadius.circular(12), border: Border.all(color: cream, width: 2)),
        child: left > 0 ? Text('$left', style: digits(13, Colors.white)) : Row(mainAxisSize: MainAxisSize.min, children: [Art.coin(size: 14), const SizedBox(width: 3), Text('$cost', style: digits(13, Colors.white))]))),
    ]))));
  }
}

String goalName(Goal g) => switch (g.type) { GoalType.tile => pieceNames[g.kind], GoalType.crate => 'crates', GoalType.stain => 'coffee stains', GoalType.foam => 'blobs of foam', GoalType.cake => 'cakes' };

class _QueuePaint extends CustomPainter {
  _QueuePaint(this.v, this.level, this.left) : super(repaint: v);
  final BoardView v;
  final int level;
  final List<int> left;
  @override
  void paint(Canvas c, Size z) {
    final n = left.length, k = min((z.height - 28) / 2.5, z.width / n * .36);
    c.clipRect(Rect.fromLTRB(-20, -60, z.width + 20, z.height));
    for (var i = 0; i < n; i++) {
      final happy = left[i] <= 0, t = v.calm ? 0.0 : v.clock;
      final hop = happy && !v.calm ? sin(t * 7 + i).abs() * k * .1 : sin(t * 1.5 + i * 2) * k * .02;
      c.at(z.width * (i + .5) / n, z.height - 26 - k * 1.5 - hop, k, () => drawPerson(c, guests[(level * 3 + i) % guests.length], blink: max(0, 1 - ((t + i * 1.3) % 4.1 - .1).abs() * 11), happy: happy));
    }
    // The counter they are leaning on.
    c.box(0, z.height - 26, z.width, z.height - 4, const Color(0xFF8A5638), 7);
    c.box(0, z.height - 30, z.width, z.height - 20, const Color(0xFFC08A55), 5);
  }

  @override
  bool shouldRepaint(_QueuePaint o) => true;
}

class _MeterPaint extends CustomPainter {
  _MeterPaint(this.v, this.full) : super(repaint: v);
  final BoardView v;
  final double full;
  @override
  void paint(Canvas c, Size z) {
    final o = Offset(z.width / 2, 46), ready = full >= .999, r = 39.0 + (ready && !v.calm ? sin(v.clock * 6) * 1.6 : 0);
    if (ready) c.lit(o.dx, o.dy, 62, mustard, .9);
    c.drawCircle(o + const Offset(0, 4), r, soft(const Color(0x553A231B), 5));
    c.drawCircle(o, r, fill(cream));
    c.drawArc(Rect.fromCircle(center: o, radius: r - 4), 0, 2 * pi, false, line(latte, 7));
    c.drawArc(Rect.fromCircle(center: o, radius: r - 4), -pi / 2, 2 * pi * full, false, line(ready ? mustard : tomato, 7));
    c.at(o.dx, o.dy + 4, ready ? 20 : 18, () => catFace(c, blink: max(0, 1 - (v.clock % 3.9 - .1).abs() * 11), happy: ready));
    if (!ready) return;
    final p = TextPainter(text: TextSpan(text: 'Pounce!', style: head(15, Colors.white)), textDirection: TextDirection.ltr)..layout();
    c.flat(o.dx - p.width / 2 - 9, 70, o.dx + p.width / 2 + 9, 91, tomato, 10);
    p.paint(c, Offset(o.dx - p.width / 2, 71.5));
  }

  @override
  bool shouldRepaint(_MeterPaint o) => o.full != full || o.v != v;
}

class BoardPaint extends CustomPainter {
  BoardPaint(this.v, this.ratio) : super(repaint: v);
  final BoardView v;
  final double ratio;

  @override
  void paint(Canvas c, Size z) {
    final s = z.width / cols;
    if (v.shake > 0) c.translate(sin(v.clock * 70) * v.shake * s * .09, cos(v.clock * 57) * v.shake * s * .07);
    Offset mid(double x, double y) => Offset((x + .5) * s, (y + .5) * s);
    // The tray.
    final tray = Path();
    for (var i = 0; i < cells; i++) {
      if (!v.b.hole[i]) tray.addRRect(RRect.fromRectAndRadius(Rect.fromLTWH(i % cols * s, i ~/ cols * s, s, s).inflate(s * .1), Radius.circular(s * .28)));
    }
    c.drawPath(tray.shift(Offset(0, s * .09)), fill(const Color(0x553A231B)));
    c.drawPath(tray, fill(const Color(0xFF8A5638)));
    for (var i = 0; i < cells; i++) {
      if (v.b.hole[i]) continue;
      final r = Rect.fromLTWH(i % cols * s, i ~/ cols * s, s, s);
      c.drawRRect(RRect.fromRectAndRadius(r.deflate(s * .02), Radius.circular(s * .16)), fill((i ~/ cols + i % cols).isEven ? const Color(0xFFFFF3DD) : const Color(0xFFF7E4C6)));
      if (v.stain[i] > 0) drawStain(c, r.center, s * .5, v.stain[i]);
      if (v.held == i) c.drawRRect(RRect.fromRectAndRadius(r.deflate(s * .05), Radius.circular(s * .16)), line(tomato, s * .07));
    }
    final hint = v.hint, wave = sin(v.clock * 5) * .5 + .5;
    v.tiles.forEach((t, p) {
      if (p.alpha <= 0 || p.scale <= .01) return;
      final o = mid(p.x, p.y + (1 - p.sy) * .4);
      final i = p.y.round() * cols + p.x.round();
      var k = v.held == i ? p.scale * 1.12 : p.scale; // lifted under the finger
      if (hint != null && (i == hint.$1 || i == hint.$2)) {
        k *= 1 + wave * .12;
        c.drawCircle(o, s * .52, fill(mustard.withValues(alpha: .25 + wave * .4)));
      }
      if (t.power != Power.none) {
        k *= 1 + sin(v.clock * 3 + t.id) * .025;
        return drawPiece(c, o, s * .43 * k, t.kind, t.power, v.calm ? 0 : v.clock);
      }
      final img = v.sprite(t.kind, s * .43, ratio), w = img.width / ratio * k;
      c.drawImageRect(img, Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()), Rect.fromCenter(center: o, width: w * (2 - p.sy), height: w * p.sy), Paint()..filterQuality = FilterQuality.medium..color = Colors.black.withValues(alpha: p.alpha));
    });
    for (var i = 0; i < cells; i++) {
      if (v.box[i] == 0) continue;
      final o = mid((i % cols).toDouble(), (i ~/ cols).toDouble());
      v.foam[i] ? drawFoam(c, o, s * .47, v.calm ? 0 : v.clock) : drawCrate(c, o, s * .49, v.box[i]);
    }
    if (hint != null && hint.$1 != hint.$2) {
      final a = mid((hint.$1 % cols).toDouble(), (hint.$1 ~/ cols).toDouble()), b = mid((hint.$2 % cols).toDouble(), (hint.$2 ~/ cols).toDouble());
      final o = Offset.lerp(a, b, easeOut.transform((v.clock * .8) % 1))!;
      c.drawCircle(o, s * .15, fill(const Color(0xDDFFFFFF)));
      c.drawCircle(o, s * .15, line(espresso, s * .035));
    }
    for (final (f, start, life) in v.fx) {
      _fx(c, s, f, (v.clock - start) / life);
    }
    for (final p in v.bits) {
      c.drawCircle(p.at * s, s * .09 * min(1, p.life * 5), fill(p.color));
    }
    if (v.aiming) {
      for (var i = 0; i < cells; i++) {
        if ((v.b.tiles[i] != null && v.b.tiles[i]!.kind != cake) || v.b.box[i] > 0) c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(i % cols * s, i ~/ cols * s, s, s).deflate(s * .05), Radius.circular(s * .16)), line(tomato.withValues(alpha: .4 + wave * .5), s * .045));
      }
    }
  }

  void _fx(Canvas c, double s, Fx f, double t) {
    if (t < 0 || t > 1) return;
    Offset at(int i) => Offset((i % cols + .5) * s, (i ~/ cols + .5) * s);
    final o = at(f.cell), fade = 1 - t, open = easeOut.transform(t);
    switch (f.power) {
      case Power.none:
        // Biscuit bounds from piece to piece, leaving paw prints.
        final stops = [Offset(4 * s, 8.6 * s), for (final i in f.targets) at(i), Offset(9 * s, -1 * s)], q = t * (stops.length - 1), n = min(q.floor(), stops.length - 2);
        for (var k = 1; k <= n && k < stops.length - 1; k++) {
          c.at(stops[k].dx, stops[k].dy, s * .34, () {
            c.oval(0, .3, 1, .8, tomato.withValues(alpha: fade));
            for (final x in const [-.6, -.2, .2, .6]) {
              c.oval(x, -.35 + x.abs() * .4, .34, .46, tomato.withValues(alpha: fade));
            }
          });
        }
        final u = q - n, p = Offset.lerp(stops[n], stops[n + 1], u)! - Offset(0, sin(u * pi) * s * .5);
        c.at(p.dx, p.dy, s * .72, () => catFace(c, happy: true), turn: sin(q * 3) * .15);
      case Power.mouse:
        for (final i in f.targets) {
          final p = Offset.lerp(o, at(i), t)!, back = at(i).dx < o.dx;
          c.save();
          c.translate(p.dx, p.dy - sin(t * pi) * s * .5);
          c.scale(back ? -1 : 1, 1);
          drawPiece(c, Offset.zero, s * .5, -1, Power.mouse, t * 6);
          c.restore();
        }
      case Power.row || Power.col:
        final row = f.power == Power.row, w = s * .8 * fade;
        final r = row
          ? Rect.fromLTRB(max(0, o.dx - open * cols * s), o.dy - w / 2, min(cols * s, o.dx + open * cols * s), o.dy + w / 2)
          : Rect.fromLTRB(o.dx - w / 2, max(0, o.dy - open * rows * s), o.dx + w / 2, min(rows * s, o.dy + open * rows * s));
        for (final (n, k) in const [Color(0xFFE9B06B), Color(0xFFFFE3A6), Colors.white].indexed) {
          final d = w * .17 * n;
          c.drawRRect(RRect.fromRectAndRadius(row ? Rect.fromLTRB(r.left, r.top + d, r.right, r.bottom - d) : Rect.fromLTRB(r.left + d, r.top, r.right - d, r.bottom), Radius.circular(w / 2)), fill(k.withValues(alpha: .85 * fade)));
        }
      case Power.bomb:
        // A burst of steam.
        final r = (f.size + .5) * s * open;
        c.drawCircle(o, r, Paint()..shader = ui.Gradient.radial(o, max(1, r), [Colors.white.withValues(alpha: fade), const Color(0xFFFFE9C8).withValues(alpha: .7 * fade), tomato.withValues(alpha: 0)], const [0, .5, 1]));
        for (var n = 0; n < 8; n++) {
          c.drawCircle(o + polar(n * pi / 4 + .3, r * .8), s * .5 * fade, fill(Colors.white.withValues(alpha: .75 * fade)));
        }
        c.drawCircle(o, r, line(Colors.white.withValues(alpha: fade), s * .14 * fade + .1));
      case Power.rainbow:
        for (final (n, i) in f.targets.indexed) {
          final e = at(i), k = pieceColors[n % 6];
          c.drawLine(o, Offset.lerp(o, e, min(1, open * 1.4))!, line(tone(k, .3).withValues(alpha: fade), s * .1 * fade + .1));
          c.drawCircle(e, s * .5 * open, line(k.withValues(alpha: fade), s * .07));
        }
    }
  }

  @override
  bool shouldRepaint(BoardPaint o) => o.v != v || o.ratio != ratio;
}

class _Start extends StatelessWidget {
  const _Start(this.level, this.goals, this.tip);
  final int level;
  final List<Goal> goals;
  final (Art, String)? tip;
  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, children: [
    Text('Level ${level + 1}', style: head(28)),
    Text('Today\'s orders', style: body(15)),
    const SizedBox(height: 12),
    _Orders(goals),
    if (tip case (final art, final text)?) ...[
      const SizedBox(height: 14),
      Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: latte, borderRadius: BorderRadius.circular(14)), child: Row(children: [art, const SizedBox(width: 12), Expanded(child: Text(text, style: body(16, espresso)))])),
    ],
    const SizedBox(height: 18),
    Enamel('Play', big: true, onTap: () => Navigator.pop(context)),
  ]);
}

class _Orders extends StatelessWidget {
  const _Orders(this.goals);
  final List<Goal> goals;
  @override
  Widget build(BuildContext context) => Wrap(alignment: WrapAlignment.center, runSpacing: 6, children: [
    for (final g in goals) if (g.left > 0) Padding(padding: const EdgeInsets.symmetric(horizontal: 9), child: Semantics(label: '${g.left} ${goalName(g)}', excludeSemantics: true, child: Column(mainAxisSize: MainAxisSize.min, children: [
      Art.goal(g.type, max(0, g.kind), size: 60), const SizedBox(height: 2), Text('${g.left}', style: digits(22)),
    ]))),
  ]);
}

class _Won extends StatelessWidget {
  const _Won(this.level, this.bonus);
  final int level, bonus;
  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, children: [
    Portrait(Who.values[level % 4], size: 132, happy: true),
    const SizedBox(height: 6),
    Text(const ['Orders up!', 'Delicious work!', 'Not a crumb left!', 'Purrfect!'][level % 4], style: head(28), textAlign: TextAlign.center),
    const SizedBox(height: 12),
    Semantics(label: 'You earned 1 star and ${winPay + bonus} coins', excludeSemantics: true, child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      Art.star(size: 46), const SizedBox(width: 5), Text('+1', style: digits(28)), const SizedBox(width: 22), Art.coin(size: 38), const SizedBox(width: 6),
      TweenAnimationBuilder(tween: IntTween(begin: 0, end: winPay + bonus), duration: const Duration(milliseconds: 700), curve: easeOut, builder: (_, v, _) => Text('+$v', style: digits(28))),
    ])),
    const SizedBox(height: 16),
    Enamel('Back to the cafe', big: true, onTap: () => Navigator.pop(context)),
  ]);
}

class _Lost extends StatelessWidget {
  const _Lost(this.goals, this.canPay);
  final List<Goal> goals;
  final bool canPay;
  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, children: [
    Text('Out of moves', style: head(27)),
    const SizedBox(height: 2),
    Text('Still to serve:', style: body(16)),
    const SizedBox(height: 10),
    _Orders(goals),
    const SizedBox(height: 16),
    Enamel('Try again', big: true, onTap: () => Navigator.pop(context, 'again')),
    const SizedBox(height: 14),
    Wrap(spacing: 12, runSpacing: 12, alignment: WrapAlignment.center, children: [
      Enamel('$extraMoves more moves: $extraCost', color: mustard, lead: Art.coin(size: 22), onTap: canPay ? () => Navigator.pop(context, 'more') : null),
      Enamel('Back to the cafe', color: latte, onTap: () => Navigator.pop(context, 'leave')),
    ]),
  ]);
}
