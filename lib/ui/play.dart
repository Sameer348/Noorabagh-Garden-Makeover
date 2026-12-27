import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/material.dart' hide Page;
import 'package:flutter/scheduler.dart';
import '../game/board.dart';
import '../game/levels.dart';
import '../garden.dart' show Who;
import '../sprites.dart';
import '../store.dart';
import 'scene.dart' show layerPath;
import 'widgets.dart';

/// Pieces to clear before the peacock is ready to throw his feathers.
const motiFull = 50;
const pieceNames = ['pomegranates', 'lemons', 'figs', 'mint sprigs', 'star tiles', 'jasmine flowers'];
const pieceColors = [Color(0xFFE0303C), Color(0xFFFFC928), Color(0xFF8B47BC), Color(0xFF3FB054), Color(0xFF2A78E0), Color(0xFFFFE3EC)];
const _soil = Color(0xFF8A5E3C), _clay = Color(0xFFC98B5E);

/// What is new, shown before the level that brings it in, with a picture of it.
const _tips = <int, (String, String)>{
  0: ('t0', 'Slide two neighbours to line up three of a kind.'),
  1: ('jet', 'Line up four to make a water jet. Tap it or slide it to clear a whole line.'),
  2: ('kite', 'A square of four makes a paper kite. It flies to something you need.'),
  3: ('lantern', 'An L or T shape makes a lantern. Five in a line make a mosaic globe.'),
  4: ('moti', 'Every match fills Moti\'s meter. When it is full, tap him and he fans his tail!'),
  5: ('bulb', 'Matches dig the soil. Dig a way from the spring to each bulb, and the water will make it bloom.'),
  8: ('mosaic', 'Slide two special pieces together for a much bigger effect.'),
  15: ('jar1', 'Match beside a clay jar to break it open.'),
  30: ('koi', 'Koi cannot be matched. Clear the way and bring them down to the pool.'),
  45: ('vine', 'Bindweed creeps along if you leave it alone. Match beside it to pull it up.'),
  60: ('jar2', 'Glazed jars need two matches beside them.'),
};

/// Where every piece is drawn right now, and the short-lived effects on top.
class BoardView extends ChangeNotifier {
  BoardView(this.b, this.calm) {
    sync();
  }
  final Board b;
  final bool calm;
  final _rng = Random();
  final tiles = <Tile, Spot>{};
  late List<int> box;
  late List<bool> vine, dug, wet;

  /// When each bulb opened, for its little leap.
  final bloomed = <int, double>{};
  final bits = <Bit>[];
  final fx = <(Fx, double start, double life)>[];
  double clock = 0, shake = 0;
  int? held;
  (int, int)? hint;
  bool aiming = false;
  void Function(double)? _job;
  double _from = 0, _dur = 0;
  Completer<void>? _done;

  void sync() {
    tiles
      ..clear()
      ..addAll({for (var i = 0; i < cells; i++) if (b.tiles[i] != null) b.tiles[i]!: Spot((i % cols).toDouble(), (i ~/ cols).toDouble())});
    box = [...b.box];
    vine = [...b.vine];
    dug = [...b.dug];
    wet = [...b.wet];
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
      if ((board.tiles[i] != null && board.tiles[i]!.kind != koi) || board.box[i] > 0) _trowel(i);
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
    const tick = .034, puff = .2, step = .055;
    // Water runs once the last piece has gone.
    final dry = puff * .5 + beat.lastDelay * tick, length = max(puff + beat.lastDelay * tick, beat.flow.isEmpty ? 0.0 : dry + (beat.flow.last.$2 + 3) * step);
    final bornAt = {for (final (_, at, from) in beat.born) for (final i in from) i: at};
    final heard = <Object>{};
    void once(String s, [double v = .5]) {
      if (heard.add(s)) _sound.play(s, v);
    }
    if (beat.grow == null) once('pop${min(chain, 4)}', .55);
    if (beat.fx.isNotEmpty) _sound.buzz(strong: true);
    return view.run(length, (t) {
      final now = t * length;
      for (final f in beat.fx) {
        if (now < f.delay * tick || !heard.add(f)) continue;
        view.fx.add((f, view.clock, switch (f.power) { Power.none => .8, Power.kite => .3, _ => .6 }));
        if (!view.calm && f.power == Power.bomb) view.shake = f.size > 2 ? 1 : .6;
        _sound.play(switch (f.power) { Power.bomb => 'bang', Power.rainbow => 'swirl', Power.kite => 'kite', Power.none => 'call', _ => 'jet' }, .55);
      }
      for (final (i, left, d) in beat.boxes) {
        if (now < d * tick || !heard.add(('box', i))) continue;
        view.box[i] = left;
        view.burst(i, view.vine[i] ? const Color(0xFF7DAA48) : _clay, 8);
        once(view.vine[i] ? 'vine' : 'jar');
      }
      for (final (i, d) in beat.dug) {
        if (now < d * tick || !heard.add(('dug', i))) continue;
        view.dug[i] = true;
        view.burst(i, _soil, 5);
        once('dig', .4);
      }
      for (final (i, d) in beat.flow) {
        if (now < dry + d * step || !heard.add(('flow', i))) continue;
        view.wet[i] = true;
        view.burst(i, const Color(0xFF9FE6F5), 3);
        once('flow', .5);
        if (!view.b.bulb[i]) continue;
        view.bloomed[i] = view.clock;
        view.burst(i, const Color(0xFFFF9CC4), 12);
        _sound.play('bloom', .6);
      }
      for (final (tile, i, d) in beat.gone) {
        final q = ((now - d * tick) / puff).clamp(0.0, 1.0), s = view.tiles[tile];
        if (s == null || q <= 0) continue;
        if (heard.add(tile) && tile.kind >= 0) view.burst(i, pieceColors[tile.kind]);
        final to = bornAt[i];
        if (tile.kind == koi) {
          // Home at last: it slips into the pool below the board.
          once('koi', .6);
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
        view.vine[to] = true;
        view.burst(to, const Color(0xFF7DAA48), 5);
        _sound.play('vine', .35);
      }
      setState(() {
        _left = beat.goals;
        if (beat.grow == null) meter = min(motiFull, meter + beat.gone.length);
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

  Future<void> _breeze() async {
    if (busy || !_store.useBreeze()) return;
    setState(() => busy = true);
    view..aiming = false..held = null;
    await _mix();
    if (!mounted) return;
    _wake();
    setState(() => busy = false);
  }

  Future<void> _trowel(int i) async {
    if (!_store.useTrowel()) return setState(() => view.aiming = false);
    busy = true;
    setState(() => view.aiming = false);
    _sound.buzz(strong: true);
    await _show(board.trowel(i));
    if (mounted) await _settle();
  }

  Future<void> _fan() async {
    if (busy || meter < motiFull) return;
    _wake();
    busy = true;
    view..aiming = false..held = null;
    await _show(board.feathers());
    if (!mounted) return;
    // Emptied afterwards, so his own feathers do not fill it again.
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
      Text('A rest in the shade', style: head(26)),
      const SizedBox(height: 16),
      Glaze('Keep playing', big: true, onTap: () => Navigator.pop(c)),
      const SizedBox(height: 14),
      Wrap(spacing: 12, runSpacing: 12, alignment: WrapAlignment.center, children: [
        Glaze('Start over', color: saffron, onTap: () => Navigator.pop(c, 'again')),
        Glaze('Leave level', color: sand, onTap: () => Navigator.pop(c, 'leave')),
      ]),
    ]));
    if (!mounted) return;
    if (r == 'leave') return Navigator.of(context).pop();
    r == 'again' ? _restart() : setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final area = _id ~/ levelsPerArea;
    return PopScope(canPop: false, onPopInvokedWithResult: (did, _) => did ? null : _pause(), child: Scaffold(backgroundColor: ink, body: Stack(fit: StackFit.expand, children: [
      // The garden you are working for, out of focus behind the board.
      ExcludeSemantics(child: RepaintBoundary(child: ImageFiltered(imageFilter: ui.ImageFilter.blur(sigmaX: 7, sigmaY: 7, tileMode: TileMode.clamp), child: Image.asset(layerPath(area, 'back'), fit: BoxFit.cover, cacheWidth: 360)))),
      const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x9916323D), Color(0x3316323D), Color(0x9916323D)]))),
      SafeArea(child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 680), child: LayoutBuilder(builder: (_, z) {
        final side = max(120.0, min(z.maxWidth - 18, (z.maxHeight - 62 - 104 - 92) * cols / rows)), s = side / cols;
        return Column(children: [
          SizedBox(height: 62, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 14), child: Row(children: [
            RoundIcon(Icons.pause_rounded, 'Pause', onTap: _pause),
            Expanded(child: Text('Level ${widget.level + 1}', textAlign: TextAlign.center, style: head(23, paper))),
            _movesLeft(),
          ]))),
          Expanded(child: Align(alignment: const Alignment(0, .55), child: SizedBox(width: side, height: 88, child: _goals()))),
          SizedBox(width: side, height: s * rows, child: Semantics(label: 'Puzzle board, $cols by $rows', child: Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: (e) => _press(e.localPosition, s), onPointerMove: (e) => _drag(e.localPosition, s), onPointerUp: (_) => _lift(), onPointerCancel: (_) => _down = null,
            child: RepaintBoundary(child: CustomPaint(size: Size(side, s * rows), painter: BoardPaint(view)))))),
          SizedBox(height: 104, child: Center(child: SizedBox(width: min(z.maxWidth - 18, min(460.0, max(side, 300.0))), child: _helpers()))),
        ]);
      })))),
    ])));
  }

  Widget _movesLeft() => Semantics(label: '$moves moves left', liveRegion: true, excludeSemantics: true, child: AnimatedContainer(
    duration: const Duration(milliseconds: 200), height: 48, padding: const EdgeInsets.symmetric(horizontal: 12),
    decoration: BoxDecoration(color: moves <= 3 ? ruby : ink, borderRadius: BorderRadius.circular(16), border: Border.all(color: gilt, width: 2)),
    child: Row(mainAxisSize: MainAxisSize.min, children: [Text('$moves', style: digits(25, Colors.white)), const SizedBox(width: 5), Text('moves', style: body(13, sand))])));

  /// Laleh beside her list: what this level asks for, ticked off as it is done.
  Widget _goals() {
    final happy = _left.every((n) => n <= 0);
    return Stack(clipBehavior: Clip.none, children: [
      Positioned(left: 34, right: 0, top: 10, bottom: 6, child: Panel(padding: const EdgeInsets.only(left: 52, right: 4), child: Row(children: [
        for (final (n, g) in board.goals.indexed) Expanded(child: FittedBox(fit: BoxFit.scaleDown, child: Semantics(label: '${_left[n]} ${goalName(g)} to go', excludeSemantics: true, child: Row(mainAxisSize: MainAxisSize.min, children: [
          Pic(goalPic(g), size: 46), const SizedBox(width: 5),
          _left[n] <= 0 ? const Icon(Icons.check_circle_rounded, color: lagoon, size: 30) : Text('${_left[n]}', style: digits(24)),
        ])))),
      ]))),
      Positioned(left: -8, bottom: 2, child: ClipRRect(borderRadius: const BorderRadius.only(bottomLeft: Radius.circular(24), bottomRight: Radius.circular(30)), child: Portrait(Who.laleh, size: 102, happy: happy))),
    ]);
  }

  Widget _helpers() => ListenableBuilder(listenable: _store, builder: (_, _) => Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
    _tool('trowel', 'Trowel', _store.trowels, trowelCost, view.aiming, () {
      if (busy) return;
      _wake();
      view.held = null;
      setState(() => view.aiming = !view.aiming);
    }),
    if (view.aiming)
      Flexible(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 10), child: Text('Tap a piece to dig it out', textAlign: TextAlign.center, style: head(17, paper))))
    else
      Press(
        label: meter < motiFull ? 'Moti, ${meter * 100 ~/ motiFull} percent ready' : 'Moti is ready to help', onTap: meter < motiFull ? null : _fan,
        child: SizedBox(width: 150, height: 100, child: Stack(alignment: Alignment.center, children: [
          TweenAnimationBuilder(tween: Tween(begin: 0.0, end: meter / motiFull), duration: const Duration(milliseconds: 300), curve: easeOut, builder: (_, v, _) => CustomPaint(size: const Size(150, 100), painter: _MeterPaint(view, v))),
          Positioned(top: 10, child: ClipOval(child: Portrait(Who.moti, size: 74, happy: meter >= motiFull))),
          if (meter >= motiFull) Positioned(bottom: 0, child: Container(padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 1), decoration: BoxDecoration(color: ruby, borderRadius: BorderRadius.circular(11), border: Border.all(color: paper, width: 1.6)), child: Text('Tap me!', style: head(14, Colors.white)))),
        ]))),
    _tool('fan', 'Breeze', _store.breezes, breezeCost, false, _breeze),
  ]));

  Widget _tool(String pic, String name, int left, int cost, bool on, VoidCallback tap) {
    final can = left > 0 || _store.coins >= cost;
    return Press(label: left > 0 ? '$name, $left left' : '$name, costs $cost coins', selected: on, onTap: can ? tap : null, child: Opacity(opacity: can ? 1 : .55, child: SizedBox(width: 74, height: 86, child: Stack(clipBehavior: Clip.none, alignment: Alignment.topCenter, children: [
      Positioned(top: 4, child: Container(
        width: 62, height: 62, decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: on ? const [Color(0xFFFFD36A), saffron] : const [paper, sand]), borderRadius: BorderRadius.circular(20), border: Border.all(color: gilt, width: 2), boxShadow: const [BoxShadow(color: Color(0x5516323D), blurRadius: 8, offset: Offset(0, 4))]),
        alignment: Alignment.center, child: Pic(pic, size: 50))),
      Positioned(bottom: 4, child: Container(
        height: 25, constraints: const BoxConstraints(minWidth: 32), padding: const EdgeInsets.symmetric(horizontal: 7), alignment: Alignment.center,
        decoration: BoxDecoration(color: lagoon, borderRadius: BorderRadius.circular(13), border: Border.all(color: paper, width: 2)),
        child: left > 0 ? Text('$left', style: digits(13, Colors.white)) : Row(mainAxisSize: MainAxisSize.min, children: [const Pic('coin', size: 15), const SizedBox(width: 3), Text('$cost', style: digits(13, Colors.white))]))),
    ]))));
  }
}

String goalPic(Goal g) => switch (g.type) { GoalType.tile => 't${g.kind}', GoalType.jar => 'jar1', GoalType.bloom => 'lotus', GoalType.vine => 'vine', GoalType.koi => 'koi' };
String goalName(Goal g) => switch (g.type) { GoalType.tile => pieceNames[g.kind], GoalType.jar => 'jars', GoalType.bloom => 'bulbs to water', GoalType.vine => 'patches of bindweed', GoalType.koi => 'koi' };

class _MeterPaint extends CustomPainter {
  _MeterPaint(this.v, this.full) : super(repaint: v);
  final BoardView v;
  final double full;
  @override
  void paint(Canvas c, Size z) {
    final o = Offset(z.width / 2, 47), ready = full >= .999, r = 43.0 + (ready && !v.calm ? sin(v.clock * 6) * 1.6 : 0);
    Paint line(Color k, double w) => Paint()..style = PaintingStyle.stroke..strokeWidth = w..strokeCap = StrokeCap.round..color = k;
    if (ready) c.drawCircle(o, 60, Paint()..shader = ui.Gradient.radial(o, 60, const [Color(0xCCFFD36A), Color(0x00FFD36A)]));
    c.drawCircle(o + const Offset(0, 4), r, Paint()..color = const Color(0x5516323D)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5));
    c.drawCircle(o, r, Paint()..color = paper);
    c.drawCircle(o, r - 4, line(sand, 7));
    c.drawArc(Rect.fromCircle(center: o, radius: r - 4), -pi / 2, 2 * pi * full, false, line(ready ? saffron : lagoon, 7));
  }

  @override
  bool shouldRepaint(_MeterPaint o) => o.full != full || o.v != v;
}

class BoardPaint extends CustomPainter {
  BoardPaint(this.v) : super(repaint: v);
  final BoardView v;
  static const _specks = [Offset(.12, .2), Offset(.74, .1), Offset(.4, .46), Offset(.88, .62), Offset(.2, .8), Offset(.6, .9), Offset(.5, .16)];

  @override
  void paint(Canvas c, Size z) {
    final b = v.b, s = z.width / cols, soil = b.spring != null, wave = sin(v.clock * 5) * .5 + .5;
    if (v.shake > 0) c.translate(sin(v.clock * 70) * v.shake * s * .09, cos(v.clock * 57) * v.shake * s * .07);
    Offset mid(double x, double y) => Offset((x + .5) * s, (y + .5) * s);
    Rect cell(int i) => Rect.fromLTWH(i % cols * s, i ~/ cols * s, s, s);
    Paint fill(Color k) => Paint()..color = k;
    Paint line(Color k, double w) => Paint()..style = PaintingStyle.stroke..strokeWidth = w..strokeCap = StrokeCap.round..color = k;
    bool on(int i) => !b.hole[i] || i == b.spring;

    // The bed: a tiled rim round soil or stone.
    final rim = Path(), floor = Path();
    for (var i = 0; i < cells; i++) {
      if (!on(i)) continue;
      rim.addRRect(RRect.fromRectAndRadius(cell(i).inflate(s * .12), Radius.circular(s * .3)));
      floor.addRect(cell(i).inflate(.4));
      // Fill the notches between neighbours, so the rim runs straight.
      if (i % cols < cols - 1 && on(i + 1)) rim.addRect(Rect.fromCenter(center: cell(i).centerRight, width: s * .8, height: s * 1.24));
      if (i + cols < cells && on(i + cols)) rim.addRect(Rect.fromCenter(center: cell(i).bottomCenter, width: s * 1.24, height: s * .8));
    }
    c.drawPath(rim.shift(Offset(0, s * .1)), fill(const Color(0x6616323D)));
    c.drawPath(rim, fill(const Color(0xFF0E6F6C)));
    c.save();
    c.translate(0, -s * .025);
    c.drawPath(rim, fill(const Color(0xFF25A79D)));
    c.restore();
    c.drawPath(floor, fill(soil ? _soil : const Color(0xFFF6E7C6)));
    for (var i = 0; i < cells; i++) {
      if (!on(i)) continue;
      final r = cell(i);
      if (!soil) {
        c.drawRRect(RRect.fromRectAndRadius(r.deflate(s * .025), Radius.circular(s * .14)), fill((i ~/ cols + i % cols).isEven ? const Color(0xFFFFF7E4) : const Color(0xFFF9E9C8)));
      } else if (!v.dug[i]) {
        c.drawRRect(RRect.fromRectAndRadius(r.deflate(s * .03), Radius.circular(s * .16)), fill((i ~/ cols + i % cols).isEven ? const Color(0xFFB07B50) : const Color(0xFFA57148)));
        for (final (n, p) in _specks.indexed) {
          final q = r.topLeft + Offset((p.dx + i * .37) % 1, (p.dy + i * .61) % 1) * s * .86 + Offset(s * .07, s * .07);
          c.drawCircle(q, s * (.018 + n % 3 * .011), fill(n.isEven ? const Color(0x55603C22) : const Color(0x66D9A878)));
        }
      }
    }
    if (soil) _channels(c, s, cell);
    for (var i = 0; i < cells; i++) {
      if (on(i) && v.held == i) c.drawRRect(RRect.fromRectAndRadius(cell(i).deflate(s * .05), Radius.circular(s * .16)), line(saffron, s * .07));
    }
    if (b.spring case final i?) sprite(c, 'spring', cell(i).center, s * (.5 + .012 * wave));

    // Pieces, smaller on soil so the digging shows round them.
    final size = s * (soil ? .4 : .455), hint = v.hint;
    v.tiles.forEach((t, p) {
      if (p.alpha <= 0 || p.scale <= .01) return;
      final o = mid(p.x, p.y + (1 - p.sy) * .4), i = p.y.round() * cols + p.x.round();
      var k = v.held == i ? p.scale * 1.12 : p.scale; // lifted under the finger
      if (hint != null && (i == hint.$1 || i == hint.$2)) {
        k *= 1 + wave * .1;
        c.drawCircle(o, s * .5, fill(saffron.withValues(alpha: .25 + wave * .4)));
      }
      final power = t.power != Power.none;
      if (power) k *= 1.1 + (v.calm ? 0 : sin(v.clock * 3 + t.id) * .03);
      if (soil || power) c.drawOval(Rect.fromCenter(center: o + Offset(0, size * .8 * k), width: size * 1.4 * k, height: size * .4 * k), fill(Color.fromRGBO(20, 30, 40, .24 * p.alpha)));
      final turn = t.power == Power.row ? pi / 2 : t.kind == koi && !v.calm ? sin(v.clock * 2.4 + t.id) * .1 : 0.0;
      sprite(c, pieceName(t.kind, t.power), o, size * k, turn: turn, sy: p.sy, alpha: p.alpha);
    });
    for (var i = 0; i < cells; i++) {
      if (v.box[i] == 0) continue;
      final o = cell(i).center;
      v.vine[i] ? sprite(c, 'vine', o, s * .5, turn: v.calm ? 0 : sin(v.clock * 1.4 + i) * .04) : sprite(c, v.box[i] > 1 ? 'jar2' : 'jar1', o, s * .48);
    }
    // Bulbs sit on the corner of their cell, over the pieces, so they are never hidden.
    for (var i = 0; i < cells; i++) {
      if (!b.bulb[i]) continue;
      final o = cell(i).bottomRight - Offset(s * .27, s * .27), open = v.bloomed[i], t = open == null ? 1.0 : min(1.0, (v.clock - open) / .5);
      if (v.wet[i]) {
        sprite(c, 'lotus', o, s * .36 * (.4 + .6 * spring.transform(t)));
      } else {
        c.drawCircle(o + Offset(0, s * .02), s * .25, fill(const Color(0x66301A0C)));
        c.drawCircle(o, s * .235, fill(const Color(0xFFFFF3D8)));
        c.drawCircle(o, s * .235, line(const Color(0xFFE88AB4), s * .04));
        sprite(c, 'bulb', o, s * .21);
      }
    }
    if (hint != null && hint.$1 != hint.$2) {
      final o = Offset.lerp(cell(hint.$1).center, cell(hint.$2).center, easeOut.transform((v.clock * .8) % 1))!;
      c.drawCircle(o, s * .15, fill(const Color(0xDDFFFFFF)));
      c.drawCircle(o, s * .15, line(ink, s * .035));
    }
    for (final (f, start, life) in v.fx) {
      _fx(c, s, f, (v.clock - start) / life);
    }
    for (final p in v.bits) {
      c.drawCircle(p.at * s, s * .09 * min(1, p.life * 5), fill(p.color));
    }
    if (v.aiming) {
      for (var i = 0; i < cells; i++) {
        if ((b.tiles[i] != null && b.tiles[i]!.kind != koi) || b.box[i] > 0) c.drawRRect(RRect.fromRectAndRadius(cell(i).deflate(s * .05), Radius.circular(s * .16)), line(saffron.withValues(alpha: .4 + wave * .5), s * .05));
      }
    }
  }

  /// Dug cells join into channels edged with stone, and the wet ones run with water.
  void _channels(Canvas c, double s, Rect Function(int) cell) {
    Path run(List<bool> has, double inset) {
      final p = Path();
      for (var i = 0; i < cells; i++) {
        if (!has[i]) continue;
        final r = cell(i);
        p.addRRect(RRect.fromRectAndRadius(r.deflate(inset), Radius.circular(s * .2)));
        if (i % cols < cols - 1 && has[i + 1]) p.addRect(Rect.fromLTRB(r.center.dx, r.top + inset, r.right + s * .5, r.bottom - inset));
        if (i + cols < cells && has[i + cols]) p.addRect(Rect.fromLTRB(r.left + inset, r.center.dy, r.right - inset, r.bottom + s * .5));
      }
      return p;
    }
    final t = v.calm ? 0.0 : v.clock;
    c.drawPath(run(v.dug, s * .015), Paint()..color = const Color(0xFFE2CBA0));
    c.drawPath(run(v.dug, s * .075), Paint()..color = const Color(0xFF5B3A26));
    final water = run(v.wet, s * .075);
    c.drawPath(water, Paint()..shader = ui.Gradient.linear(Offset.zero, Offset(s * cols, s * rows), const [Color(0xFF3CC4E4), Color(0xFF1C93C6)]));
    c.save();
    c.clipPath(water);
    final light = Paint()..style = PaintingStyle.stroke..strokeWidth = s * .035..strokeCap = StrokeCap.round..color = const Color(0x80E8FCFF);
    for (var i = 0; i < cells; i++) {
      if (!v.wet[i]) continue;
      final o = cell(i).topLeft;
      for (var n = 0; n < 2; n++) {
        final x = ((i * .43 + n * .5 + t * .22) % 1) * s, y = (.12 + .76 * n) * s + sin(t * 2 + i) * s * .03;
        c.drawArc(Rect.fromCenter(center: o + Offset(x, y), width: s * .34, height: s * .14), pi * 1.1, pi * .8, false, light);
      }
    }
    c.restore();
  }

  void _fx(Canvas c, double s, Fx f, double t) {
    if (t < 0 || t > 1) return;
    Offset at(int i) => Offset((i % cols + .5) * s, (i ~/ cols + .5) * s);
    Paint line(Color k, double w) => Paint()..style = PaintingStyle.stroke..strokeWidth = w..strokeCap = StrokeCap.round..color = k;
    final o = at(f.cell), fade = 1 - t, open = easeOut.transform(t);
    switch (f.power) {
      case Power.none:
        // Moti's feathers sail up from below, each to its own piece.
        final from = Offset(cols * s / 2, (rows + .8) * s);
        for (final (n, i) in f.targets.indexed) {
          final q = ((t * 1.5) - n * .07).clamp(0.0, 1.0), e = at(i), way = Offset.lerp(from, e, easeOut.transform(q))! - Offset(0, sin(q * pi) * s);
          if (q <= 0) continue;
          final a = q < 1 ? 1.0 : max(0.0, 1 - (t - .66) * 3);
          c..save()..translate(way.dx, way.dy)..rotate((e.dx - from.dx) / (cols * s) * 1.6 + sin(q * 9) * .2);
          c.drawLine(Offset(0, s * .75), Offset.zero, line(const Color(0xFF2FA36E).withValues(alpha: a), s * .05));
          for (final (w, h, k) in const [(.5, .76, Color(0xFF26A46C)), (.33, .48, Color(0xFFE8BE48)), (.2, .28, Color(0xFF2343B8))]) {
            c.drawOval(Rect.fromCenter(center: Offset.zero, width: w * s, height: h * s), Paint()..color = k.withValues(alpha: a));
          }
          c.restore();
        }
      case Power.kite:
        for (final i in f.targets) {
          final p = Offset.lerp(o, at(i), t)!;
          sprite(c, 'kite', p - Offset(0, sin(t * pi) * s * .9), s * .58, turn: sin(t * 9) * .3);
        }
      case Power.row || Power.col:
        // A jet of water both ways, breaking into drops at its ends.
        final row = f.power == Power.row, w = s * .74 * fade, far = open * (row ? cols : rows) * s, end = (row ? cols : rows) * s, m = row ? o.dx : o.dy;
        final lo = max(0.0, m - far), hi = min(end, m + far);
        for (final (n, k) in const [Color(0xFF2FB4E0), Color(0xFF9BE8F8), Colors.white].indexed) {
          final d = w * (.5 - .17 * n);
          final r = row ? Rect.fromLTRB(lo, o.dy - d, hi, o.dy + d) : Rect.fromLTRB(o.dx - d, lo, o.dx + d, hi);
          c.drawRRect(RRect.fromRectAndRadius(r, Radius.circular(d)), Paint()..color = k.withValues(alpha: .85 * fade));
        }
        for (var n = 0; n < 10; n++) {
          final e = n.isEven ? lo : hi, side = sin(n * 2.1) * s * .5 * open;
          c.drawCircle(row ? Offset(e, o.dy + side) : Offset(o.dx + side, e), s * .09 * fade, Paint()..color = const Color(0xFFBFF1FC).withValues(alpha: fade));
        }
      case Power.bomb:
        final r = (f.size + .5) * s * open;
        c.drawCircle(o, r, Paint()..shader = ui.Gradient.radial(o, max(1, r), [const Color(0xFFFFFBE0).withValues(alpha: fade), const Color(0xFFFFB13A).withValues(alpha: .75 * fade), const Color(0x00E8562A)], const [0, .55, 1]));
        for (var n = 0; n < 12; n++) {
          final d = Offset(cos(n * pi / 6 + .3), sin(n * pi / 6 + .3));
          c.drawLine(o + d * r * .55, o + d * r * .95, line(const Color(0xFFFFE08A).withValues(alpha: fade), s * .1 * fade + .1));
        }
        c.drawCircle(o, r, line(Colors.white.withValues(alpha: fade), s * .12 * fade + .1));
      case Power.rainbow:
        for (final (n, i) in f.targets.indexed) {
          final e = at(i), k = pieceColors[n % 6];
          c.drawLine(o, Offset.lerp(o, e, min(1, open * 1.4))!, line(tone(k, .3).withValues(alpha: fade), s * .1 * fade + .1));
          c.drawCircle(e, s * .5 * open, line(k.withValues(alpha: fade), s * .07));
        }
    }
  }

  @override
  bool shouldRepaint(BoardPaint o) => o.v != v;
}

class _Start extends StatelessWidget {
  const _Start(this.level, this.goals, this.tip);
  final int level;
  final List<Goal> goals;
  final (String, String)? tip;
  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, children: [
    Text('Level ${level + 1}', style: head(28)),
    const SizedBox(height: 10),
    _Orders(goals),
    if (tip case (final pic, final text)?) ...[
      const SizedBox(height: 14),
      Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: sand, borderRadius: BorderRadius.circular(16)), child: Row(children: [pic == 'moti' ? const Portrait(Who.moti, size: 60) : Pic(pic, size: 56), const SizedBox(width: 12), Expanded(child: Text(text, style: body(16, ink)))])),
    ],
    const SizedBox(height: 18),
    Glaze('Play', big: true, onTap: () => Navigator.pop(context)),
  ]);
}

class _Orders extends StatelessWidget {
  const _Orders(this.goals);
  final List<Goal> goals;
  @override
  Widget build(BuildContext context) => Wrap(alignment: WrapAlignment.center, runSpacing: 6, children: [
    for (final g in goals) if (g.left > 0) Padding(padding: const EdgeInsets.symmetric(horizontal: 9), child: Semantics(label: '${g.left} ${goalName(g)}', excludeSemantics: true, child: Column(mainAxisSize: MainAxisSize.min, children: [
      Pic(goalPic(g), size: 66), const SizedBox(height: 2), Text('${g.left}', style: digits(22)),
    ]))),
  ]);
}

class _Won extends StatelessWidget {
  const _Won(this.level, this.bonus);
  final int level, bonus;
  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, children: [
    ClipRRect(borderRadius: BorderRadius.circular(18), child: Portrait(Who.values[level % 3], size: 150, happy: true)),
    const SizedBox(height: 8),
    Text(const ['In full bloom!', 'Beautifully done!', 'Green fingers!', 'Kyaaow!'][level % 4], style: head(28), textAlign: TextAlign.center),
    const SizedBox(height: 12),
    Semantics(label: 'You earned 1 star and ${winPay + bonus} coins', excludeSemantics: true, child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      const Pic('star', size: 50), const SizedBox(width: 5), Text('+1', style: digits(28)), const SizedBox(width: 22), const Pic('coin', size: 44), const SizedBox(width: 6),
      TweenAnimationBuilder(tween: IntTween(begin: 0, end: winPay + bonus), duration: const Duration(milliseconds: 700), curve: easeOut, builder: (_, v, _) => Text('+$v', style: digits(28))),
    ])),
    const SizedBox(height: 16),
    Glaze('Back to the garden', big: true, onTap: () => Navigator.pop(context)),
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
    Text('Still to do:', style: body(16)),
    const SizedBox(height: 10),
    _Orders(goals),
    const SizedBox(height: 16),
    Glaze('Try again', big: true, onTap: () => Navigator.pop(context, 'again')),
    const SizedBox(height: 14),
    Wrap(spacing: 12, runSpacing: 12, alignment: WrapAlignment.center, children: [
      Glaze('$extraMoves more moves: $extraCost', color: saffron, lead: const Pic('coin', size: 24), onTap: canPay ? () => Navigator.pop(context, 'more') : null),
      Glaze('Back to the garden', color: sand, onTap: () => Navigator.pop(context, 'leave')),
    ]),
  ]);
}
