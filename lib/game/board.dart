import 'dart:math';

const cols = 8, rows = 9, cells = cols * rows;

enum Power { none, row, col, bomb, rainbow, kite }

enum GoalType { tile, bloom, jar, vine, koi }

class Goal {
  Goal(this.type, this.left, [this.kind = -1]);
  final GoalType type;
  final int kind;
  int left;
}

/// [Tile.kind] of a koi, which cannot be matched or cleared, only brought down to the pool.
const koi = -2;

class Tile {
  Tile(this.id, this.kind, [this.power = Power.none]);
  final int id;
  int kind;
  Power power;
}

/// One effect to draw. [Power.none] is the peacock's feathers.
class Fx {
  const Fx(this.power, this.cell, this.delay, {this.size = 1, this.targets = const []});
  final Power power;
  final int cell, delay, size;
  final List<int> targets;
}

/// Everything that happens in one beat: things clear, power pieces appear, then tiles fall.
/// Delays are in ticks. A fall path holds (tick, row, col) stops.
class Beat {
  final gone = <(Tile, int, int)>[]; // tile, cell, delay
  final boxes = <(int, int, int)>[]; // cell, hits left, delay
  final dug = <(int, int)>[]; // cell, delay
  final flow = <(int, int)>[]; // cell the water reaches, steps after the last clear
  final fx = <Fx>[];
  final born = <(Tile, int, List<int>)>[]; // tile, cell, cells that merge into it
  final falls = <Tile, List<(int, int, int)>>{};
  (int, int)? grow; // vine creeping from one cell to the next
  int ticks = 0;
  late List<int> goals;
  int get lastDelay => [0, for (final g in gone) g.$3, for (final b in boxes) b.$3].reduce(max);
}

typedef Group = ({Set<int> cells, int longest, bool rowRun, bool cross, bool square});

/// The rules of the puzzle. No drawing and no clocks, so tests and the level tuner can play it.
class Board {
  Board({required this.kinds, required this.goals, required this.hole, required this.box, required this.vine, this.spring, Set<int> bulbs = const {}, Set<int> kois = const {}, int? seed}) : bulb = [for (var i = 0; i < cells; i++) bulbs.contains(i)], _rng = Random(seed) {
    if (spring case final i?) dug[i] = wet[i] = true;
    for (var i = 0; i < cells; i++) {
      if (hole[i] || box[i] > 0) continue;
      if (kois.contains(i)) {
        tiles[i] = Tile(_id++, koi);
        continue;
      }
      do {
        tiles[i] = _spawn();
      } while (_matches(i));
    }
    if (!hasMove()) shuffle();
  }

  Board.copy(Board b, int seed) : kinds = b.kinds, goals = [for (final g in b.goals) Goal(g.type, g.left, g.kind)], hole = b.hole, box = [...b.box], vine = [...b.vine], spring = b.spring, bulb = b.bulb, _rng = Random(seed), _id = b._id {
    dug.setAll(0, b.dug);
    wet.setAll(0, b.wet);
    for (var i = 0; i < cells; i++) {
      final t = b.tiles[i];
      if (t != null) tiles[i] = Tile(t.id, t.kind, t.power);
    }
  }

  final int kinds;
  final List<Goal> goals;
  final List<bool> hole;

  /// Hits left on a jar or a vine; [vine] tells which of the two it is.
  final List<int> box;

  /// Where the water rises. Clearing a cell digs it, and water runs through dug cells to the bulbs.
  final int? spring;
  final List<bool> bulb;
  final dug = List.filled(cells, false), wet = List.filled(cells, false);
  final List<bool> vine;
  final tiles = List<Tile?>.filled(cells, null);
  final Random _rng;
  int _id = 0;

  bool get won => goals.every((g) => g.left <= 0);
  Tile _spawn() => Tile(_id++, _rng.nextInt(kinds));
  static bool adjacent(int a, int b) => (a ~/ cols == b ~/ cols && (a - b).abs() == 1) || (a - b).abs() == cols;
  static List<int> beside(int i) => [if (i % cols > 0) i - 1, if (i % cols < cols - 1) i + 1, if (i >= cols) i - cols, if (i + cols < cells) i + cols];
  int _kind(int r, int c) => r < 0 || c < 0 || r >= rows || c >= cols ? -1 : tiles[r * cols + c]?.kind ?? -1;

  /// Whether the tile at [i] is part of a line of three or a square of four.
  bool _matches(int i) {
    final r = i ~/ cols, c = i % cols, k = _kind(r, c);
    if (k < 0) return false;
    int reach(int dr, int dc) {
      var n = 0;
      while (_kind(r + dr * (n + 1), c + dc * (n + 1)) == k) {
        n++;
      }
      return n;
    }
    if (reach(0, 1) + reach(0, -1) >= 2 || reach(1, 0) + reach(-1, 0) >= 2) return true;
    for (final y in const [-1, 1]) {
      for (final x in const [-1, 1]) {
        if (_kind(r + y, c) == k && _kind(r, c + x) == k && _kind(r + y, c + x) == k) return true;
      }
    }
    return false;
  }

  void _flip(int a, int b) {
    final t = tiles[a];
    tiles[a] = tiles[b];
    tiles[b] = t;
  }

  bool canSwap(int a, int b) {
    if (!adjacent(a, b) || tiles[a] == null || tiles[b] == null) return false;
    if (tiles[a]!.power != Power.none || tiles[b]!.power != Power.none) return true;
    _flip(a, b);
    final ok = _matches(a) || _matches(b);
    _flip(a, b);
    return ok;
  }

  /// Every move open to the player: swaps, and taps on power pieces (as a pair of equal cells).
  List<(int, int)> moves() => [
    for (var i = 0; i < cells; i++) ...[
      if (tiles[i] != null && tiles[i]!.power != Power.none) (i, i),
      if (i % cols < cols - 1 && canSwap(i, i + 1)) (i, i + 1),
      if (i + cols < cells && canSwap(i, i + cols)) (i, i + cols),
    ]
  ];
  bool hasMove() => moves().isNotEmpty;

  List<Beat> play(int a, int b) {
    final before = _vineCount;
    final beats = _turn(a, b);
    if (!won && _vineCount >= before) _creep(beats);
    return beats;
  }

  List<Beat> _turn(int a, int b) {
    if (a == b) return _resolve([(a, 0)]);
    assert(canSwap(a, b));
    _flip(a, b);
    final at = tiles[b]!, bt = tiles[a]!; // at is the dragged tile, now on b
    if (at.power == Power.none && bt.power == Power.none) return _resolve([], swapped: [b, a]);
    if (at.power != Power.none && bt.power != Power.none) return _combo(a, b);
    final p = at.power != Power.none ? b : a, other = p == b ? bt : at;
    return _resolve([(p, 0)], swapped: [b, a], rainbowKind: tiles[p]!.power == Power.rainbow && other.kind >= 0 ? other.kind : null);
  }

  /// The trowel lifts one cell; it is not a turn, so vine stays put.
  List<Beat> trowel(int i) => _resolve([(i, 0)]);

  /// The peacock throws feathers at the most useful pieces on the board.
  List<Beat> feathers() {
    final taken = <int>{};
    for (var n = 0; n < 7; n++) {
      final t = _useful(taken);
      if (t != null) taken.add(t);
    }
    return _resolve([for (final (n, i) in taken.indexed) (i, 4 + n * 2)], first: Beat()..fx.add(Fx(Power.none, taken.first, 0, targets: taken.toList())));
  }

  int get _vineCount => vine.where((f) => f).length;

  /// Foam that was left alone for a turn spreads by one cell, up to a limit that keeps the board playable.
  void _creep(List<Beat> beats) {
    if (_vineCount == 0 || _vineCount >= 18) return;
    final ways = [for (var i = 0; i < cells; i++) if (vine[i]) for (final n in beside(i)) if ((tiles[n]?.kind ?? -1) >= 0) (i, n)];
    if (ways.isEmpty) return;
    final (from, to) = ways[_rng.nextInt(ways.length)];
    final beat = Beat()..grow = (from, to);
    beat.gone.add((tiles[to]!, to, 0));
    tiles[to] = null;
    box[to] = 1;
    vine[to] = true;
    for (final g in goals) {
      if (g.type == GoalType.vine) g.left++;
    }
    beat.goals = [for (final g in goals) g.left];
    beats.add(beat);
  }

  /// A cell worth hitting: something a goal still needs, or else any tile.
  int? _useful(Set<int> taken) {
    final good = <int>[], any = <int>[], way = spring == null ? const <int>{} : route().$2;
    for (var i = 0; i < cells; i++) {
      if (hole[i] || taken.contains(i)) continue;
      final k = tiles[i]?.kind;
      if (k != null && k != koi) any.add(i);
      for (final g in goals) {
        if (g.left <= 0) continue;
        final hit = switch (g.type) {
          GoalType.tile => k == g.kind,
          GoalType.bloom => way.contains(i),
          GoalType.jar => box[i] > 0 && !vine[i],
          GoalType.vine => vine[i],
          GoalType.koi => k != koi && i >= cols && tiles[i - cols]?.kind == koi,
        };
        if (hit) good.add(i);
      }
    }
    final from = good.isNotEmpty ? good : any;
    return from.isEmpty ? null : from[_rng.nextInt(from.length)];
  }

  List<Beat> _combo(int from, int at) {
    final x = tiles[at]!, y = tiles[from]!, ps = {x.power, y.power}, r = at ~/ cols, c = at % cols;
    final beat = Beat(), hits = <(int, int)>[], carry = <int, Power>{};
    beat.gone..add((x, at, 0))..add((y, from, 0));
    tiles[at] = tiles[from] = null;
    void line(bool row, int k) {
      if (k < 0 || k >= (row ? rows : cols)) return;
      final o = row ? k * cols + c : r * cols + k;
      beat.fx.add(Fx(row ? Power.row : Power.col, o, 0));
      for (var j = 0; j < (row ? cols : rows); j++) {
        hits.add(row ? (k * cols + j, (j - c).abs()) : (j * cols + k, (j - r).abs()));
      }
    }
    if (ps.contains(Power.rainbow)) {
      if (ps.length == 1) {
        beat.fx.add(Fx(Power.rainbow, at, 0, size: 2, targets: [for (var i = 0; i < cells; i++) if (!hole[i]) i]));
        hits.addAll([for (var i = 0; i < cells; i++) (i, (i ~/ cols - r).abs() + (i % cols - c).abs())]);
      } else {
        // The commonest kind turns into the other power piece, then all of them go off.
        final p = x.power == Power.rainbow ? y.power : x.power, k = _commonest();
        final targets = [for (var i = 0; i < cells; i++) if (tiles[i]?.kind == k) i];
        beat.fx.add(Fx(Power.rainbow, at, 0, targets: targets));
        for (final (n, i) in targets.indexed) {
          tiles[i]!.power = p == Power.bomb || p == Power.kite ? p : (n.isEven ? Power.row : Power.col);
          _count(GoalType.tile, k);
          tiles[i]!.kind = -1;
          hits.add((i, 5 + n));
        }
      }
    } else if (ps.contains(Power.kite)) {
      // Two kites call a third; any other piece rides along and goes off where the kite lands.
      final load = ps.where((p) => p != Power.kite).firstOrNull, seen = <int>{at, from};
      for (var n = 0; n < (load == null ? 3 : 1); n++) {
        final to = _useful(seen);
        if (to == null) break;
        seen.add(to);
        beat.fx.add(Fx(Power.kite, at, 0, targets: [to]));
        hits.add((to, 8));
        if (load != null) carry[to] = load;
      }
      hits.addAll([for (final i in beside(at)) (i, 1)]);
    } else if (ps.length == 1 && ps.first == Power.bomb) {
      beat.fx.add(Fx(Power.bomb, at, 0, size: 3));
      _square(at, 3, 0, hits);
    } else if (ps.contains(Power.bomb)) {
      for (final d in const [0, -1, 1]) {
        line(true, r + d);
        line(false, c + d);
      }
    } else {
      line(true, r);
      line(false, c);
    }
    return _resolve(hits, first: beat, carry: carry);
  }

  /// Water runs from every wet cell into the dug ones beside it.
  void _run(Beat beat) {
    var edge = [for (var i = 0; i < cells; i++) if (wet[i]) i];
    for (var step = 0; edge.isNotEmpty; step++) {
      final next = <int>[];
      for (final i in edge) {
        for (final n in beside(i)) {
          if (!dug[n] || wet[n]) continue;
          wet[n] = true;
          next.add(n);
          beat.flow.add((n, step));
          if (bulb[n]) _count(GoalType.bloom);
        }
      }
      edge = next;
    }
  }

  /// How much digging still separates the water from the dry bulbs in all, and the cells on the shortest way to the nearest.
  (int, Set<int>) route() {
    final far = List.filled(cells, 999), back = List.filled(cells, -1), edge = [for (var i = 0; i < cells; i++) if (wet[i]) i];
    for (final i in edge) {
      far[i] = 0;
    }
    while (edge.isNotEmpty) {
      var k = 0;
      for (var n = 1; n < edge.length; n++) {
        if (far[edge[n]] < far[edge[k]]) k = n;
      }
      final i = edge.removeAt(k);
      for (final n in beside(i)) {
        if (hole[n]) continue;
        final f = far[i] + (dug[n] ? 0 : 1 + box[n]);
        if (f >= far[n]) continue;
        far[n] = f;
        back[n] = i;
        edge.add(n);
      }
    }
    final dry = [for (var i = 0; i < cells; i++) if (bulb[i] && !wet[i]) i]..sort((a, b) => far[a] - far[b]);
    final way = <int>{};
    for (var i = dry.isEmpty ? -1 : dry.first; i >= 0; i = back[i]) {
      if (!dug[i]) way.add(i);
    }
    return (dry.fold(0, (a, i) => a + far[i]), way);
  }

  void _square(int at, int reach, int delay, List<(int, int)> out) {
    final r = at ~/ cols, c = at % cols;
    for (var y = max(0, r - reach); y <= min(rows - 1, r + reach); y++) {
      for (var x = max(0, c - reach); x <= min(cols - 1, c + reach); x++) {
        out.add((y * cols + x, delay + max((y - r).abs(), (x - c).abs())));
      }
    }
  }

  int _commonest() {
    final n = List.filled(kinds, 0);
    for (final t in tiles) {
      if (t != null && t.kind >= 0) n[t.kind]++;
    }
    return n.indexOf(n.reduce(max));
  }

  void _count(GoalType type, [int kind = -1]) {
    for (final g in goals) {
      if (g.type == type && g.kind == kind && g.left > 0) g.left--;
    }
  }

  /// Lines of three or more and squares of four, joined where they touch the same cell.
  List<Group> _groups() {
    final parts = <(Set<int>, bool row, bool square)>[];
    for (final row in const [true, false]) {
      for (var a = 0; a < (row ? rows : cols); a++) {
        var run = <int>[];
        for (var b = 0; b <= (row ? cols : rows); b++) {
          final i = row ? a * cols + b : b * cols + a, end = b == (row ? cols : rows);
          final k = end ? -1 : tiles[i]?.kind ?? -1;
          if (run.isNotEmpty && k == tiles[run.first]!.kind) {
            run.add(i);
            continue;
          }
          if (run.length > 2) parts.add(({...run}, row, false));
          run = k < 0 ? [] : [i];
        }
      }
    }
    for (var r = 0; r < rows - 1; r++) {
      for (var c = 0; c < cols - 1; c++) {
        final k = _kind(r, c), i = r * cols + c;
        if (k >= 0 && _kind(r, c + 1) == k && _kind(r + 1, c) == k && _kind(r + 1, c + 1) == k) parts.add(({i, i + 1, i + cols, i + cols + 1}, false, true));
      }
    }
    final out = <Group>[];
    while (parts.isNotEmpty) {
      final set = <int>{}, lines = <(Set<int>, bool, bool)>[parts.removeAt(0)];
      set.addAll(lines.first.$1);
      for (var grew = true; grew;) {
        grew = false;
        for (final p in parts.toList()) {
          if (!p.$1.any(set.contains)) continue;
          parts.remove(p);
          lines.add(p);
          set.addAll(p.$1);
          grew = true;
        }
      }
      final runs = [for (final l in lines) if (!l.$3) l]..sort((a, b) => b.$1.length - a.$1.length);
      out.add((cells: set, longest: runs.firstOrNull?.$1.length ?? 0, rowRun: runs.firstOrNull?.$2 ?? false, cross: runs.any((l) => l.$2) && runs.any((l) => !l.$2), square: lines.any((l) => l.$3)));
    }
    return out;
  }

  /// The lowest cell of a column, where koi reach the pool.
  int? exit(int col) {
    for (var i = (rows - 1) * cols + col; i >= 0; i -= cols) {
      if (!hole[i]) return i;
    }
    return null;
  }

  List<Beat> _resolve(List<(int, int)> hits, {List<int> swapped = const [], int? rainbowKind, Beat? first, Map<int, Power> carry = const {}}) {
    final beats = <Beat>[];
    var fire = hits, beat = first ?? Beat();
    while (true) {
      final queue = [...fire], done = <int, int>{}, born = <(int, Power, Set<int>)>[], boxHit = <int, int>{}, chased = <int>{};
      for (var c = 0; c < cols; c++) {
        final e = exit(c);
        if (e == null || tiles[e]?.kind != koi) continue;
        beat.gone.add((tiles[e]!, e, 0));
        tiles[e] = null;
        _count(GoalType.koi);
      }
      for (final g in _groups()) {
        final p = g.longest > 4 ? Power.rainbow : g.cross ? Power.bomb : g.longest == 4 ? (g.rowRun ? Power.row : Power.col) : g.square ? Power.kite : Power.none;
        if (p != Power.none) born.add((swapped.where(g.cells.contains).firstOrNull ?? g.cells.first, p, g.cells));
        for (final i in g.cells) {
          queue.add((i, 0));
          for (final n in beside(i)) {
            if (box[n] > 0) boxHit[n] = 0;
          }
        }
      }
      if (queue.isEmpty && beat.gone.isEmpty) break;

      void blast(Power p, int i, int d) {
        switch (p) {
          case Power.none:
            break;
          case Power.row:
            beat.fx.add(Fx(p, i, d));
            queue.addAll([for (var c = 0; c < cols; c++) (i - i % cols + c, d + (c - i % cols).abs())]);
          case Power.col:
            beat.fx.add(Fx(p, i, d));
            queue.addAll([for (var r = 0; r < rows; r++) (r * cols + i % cols, d + (r - i ~/ cols).abs())]);
          case Power.bomb:
            beat.fx.add(Fx(p, i, d, size: 2));
            _square(i, 2, d, queue);
          case Power.rainbow:
            final k = rainbowKind ?? _commonest(), at = [for (var j = 0; j < cells; j++) if (tiles[j]?.kind == k) j];
            rainbowKind = null;
            beat.fx.add(Fx(p, i, d, targets: at));
            queue.addAll([for (final (n, j) in at.indexed) (j, d + 3 + n ~/ 2)]);
          case Power.kite:
            queue.addAll([for (final n in beside(i)) (n, d + 1)]);
            final to = _useful({...done.keys, ...chased, ...beside(i)});
            if (to == null) break;
            chased.add(to);
            beat.fx.add(Fx(p, i, d, targets: [to]));
            queue.add((to, d + 8));
        }
      }

      // Earliest first, so chains spread outwards and each cell is hit once a beat.
      while (queue.isNotEmpty) {
        queue.sort((a, b) => b.$2.compareTo(a.$2));
        final (i, d) = queue.removeLast();
        if (hole[i] || done.containsKey(i)) continue;
        done[i] = d;
        final load = carry[i];
        if (box[i] > 0) {
          boxHit[i] = min(d, boxHit[i] ?? d);
        } else {
          if (spring != null && !dug[i]) {
            dug[i] = true;
            beat.dug.add((i, d));
          }
          final t = tiles[i];
          if (t != null && t.kind != koi) {
            tiles[i] = null;
            beat.gone.add((t, i, d));
            if (t.kind >= 0) _count(GoalType.tile, t.kind);
            blast(t.power, i, d);
          }
        }
        if (load != null) blast(load, i, d);
      }
      for (final MapEntry(key: i, value: d) in boxHit.entries) {
        beat.boxes.add((i, --box[i], d));
        if (box[i] > 0) continue;
        _count(vine[i] ? GoalType.vine : GoalType.jar);
        vine[i] = false;
      }
      if (beat.dug.isNotEmpty) _run(beat);
      for (final (at, p, set) in born) {
        final t = Tile(_id++, -1, p);
        tiles[at] = t;
        beat.born.add((t, at, set.toList()));
      }
      _fall(beat);
      beat.goals = [for (final g in goals) g.left];
      beats.add(beat);
      beat = Beat();
      fire = [];
      swapped = const [];
      carry = const {};
    }
    return beats;
  }

  /// Straight down first; under a jar or vine, sideways from above.
  void _fall(Beat beat) {
    for (var tick = 1; ; tick++) {
      final moved = <Tile>{};
      void move(int? from, int to, int fromRow, int fromCol) {
        final t = from == null ? _spawn() : tiles[from]!;
        if (from != null) tiles[from] = null;
        tiles[to] = t;
        moved.add(t);
        final path = beat.falls.putIfAbsent(t, () => []);
        if (path.isEmpty || path.last.$1 < tick - 1) path.add((tick - 1, fromRow, fromCol));
        path.add((tick, to ~/ cols, to % cols));
      }
      bool ready(int i) => tiles[i] != null && !moved.contains(tiles[i]);
      for (var i = cells - 1; i >= 0; i--) {
        if (hole[i] || box[i] > 0 || tiles[i] != null) continue;
        final r = i ~/ cols, c = i % cols;
        var up = r - 1;
        while (up >= 0 && hole[up * cols + c]) {
          up--;
        }
        if (up < 0) {
          move(null, i, r - 1, c);
          continue;
        }
        if (ready(up * cols + c)) {
          move(up * cols + c, i, up, c);
          continue;
        }
        // Shaded: nothing can ever arrive from straight above.
        var s = up;
        while (s >= 0 && (hole[s * cols + c] || (box[s * cols + c] == 0 && tiles[s * cols + c] == null))) {
          s--;
        }
        if (s < 0 || tiles[s * cols + c] != null || r == 0) continue;
        for (final d in tick.isEven ? const [-1, 1] : const [1, -1]) {
          final x = c + d, from = (r - 1) * cols + x;
          if (x < 0 || x >= cols || !ready(from)) continue;
          move(from, i, r - 1, x);
          break;
        }
      }
      if (moved.isEmpty) return;
      beat.ticks = tick;
    }
  }

  /// Rearranges the plain tiles until there is a move and no ready-made match.
  void shuffle() {
    final at = [for (var i = 0; i < cells; i++) if ((tiles[i]?.kind ?? -1) >= 0) i];
    if (at.isEmpty) return;
    for (var n = 0; n < 400; n++) {
      final mix = [for (final i in at) n < 200 ? tiles[i]!.kind : _rng.nextInt(kinds)]..shuffle(_rng);
      for (final (k, i) in at.indexed) {
        tiles[i]!.kind = mix[k];
      }
      if (_groups().isEmpty && hasMove()) return;
    }
    // shortcut: a board too cramped for any match gets a mosaic star, so play always goes on.
    tiles[at.first]!
      ..kind = -1
      ..power = Power.rainbow;
  }
}
