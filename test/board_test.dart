import 'package:flutter_test/flutter_test.dart';
import 'package:noorabagh/game/board.dart';
import 'package:noorabagh/game/levels.dart';

/// Builds a board from its lowest rows: digits are tiles, 'x' a jar, 'f' vine, 'k' a koi, '#' a hole.
/// The rows above are filled so that nothing matches by itself.
Board make(List<String> low, {List<Goal>? goals, Map<int, Power> powers = const {}, int? spring, Set<int> bulbs = const {}}) {
  final s = [for (var r = 0; r < rows; r++) r < rows - low.length ? (r.isEven ? '01230123' : '23012301') : low[r - rows + low.length]].join().split('');
  final b = Board(kinds: 5, goals: goals ?? [Goal(GoalType.tile, 99, 0)], seed: 3, spring: spring, bulbs: bulbs,
    hole: [for (final c in s) c == '#'], box: [for (final c in s) c == 'x' || c == 'f' ? 1 : 0], vine: [for (final c in s) c == 'f'], kois: {for (final (i, c) in s.indexed) if (c == 'k') i});
  for (final (i, c) in s.indexed) {
    final k = int.tryParse(c);
    if (k != null) b.tiles[i]!..kind = k..power = Power.none;
  }
  powers.forEach((i, p) => b.tiles[i]!..kind = -1..power = p);
  return b;
}

int at(int r, int c) => r * cols + c;

void sound(Board b) {
  final ids = <int>{};
  for (var i = 0; i < cells; i++) {
    final t = b.tiles[i];
    if (b.hole[i] || b.box[i] > 0) {
      expect(t, isNull, reason: 'cell $i');
    } else if (t == null) {
      expect([for (var u = i - cols; u >= 0; u -= cols) b.box[u]].any((n) => n > 0), isTrue, reason: 'only a jar above can leave cell $i empty');
    }
    if (t != null) expect(ids.add(t.id), isTrue, reason: 'a tile is in two places');
    expect(b.box[i], greaterThanOrEqualTo(0));
    if (b.wet[i]) expect(b.dug[i], isTrue, reason: 'water only runs through dug cells');
    if (b.dug[i] && !b.wet[i]) expect(Board.beside(i).any((n) => b.wet[n]), isFalse, reason: 'water fills every channel it touches');
    if (b.vine[i]) expect(b.box[i], 1);
  }
}

void main() {
  test('four in a row make a water jet where the tile was dropped, and count towards the goal', () {
    final b = make(['44101230', '12021230'], goals: [Goal(GoalType.tile, 9, 4)]);
    b.tiles[at(8, 2)]!.kind = 4;
    expect(b.canSwap(at(8, 2), at(7, 2)), isTrue);
    b.tiles[at(7, 3)]!.kind = 4;
    final first = b.play(at(8, 2), at(7, 2)).first;
    expect((first.gone.length, first.born.single.$1.power, first.born.single.$2, first.goals.single), (4, Power.row, at(7, 2), 5));
    sound(b);
  });

  test('a square of four makes a kite', () {
    final b = make(['44123012', '41230123']);
    b.tiles[at(8, 2)]!.kind = 4;
    final born = b.play(at(8, 2), at(8, 1)).first.born.single;
    expect((born.$1.power, born.$2), (Power.kite, at(8, 1)));
    sound(b);
  });

  test('five in a line make a mosaic star, a crossing makes a lantern', () {
    var b = make(['44144123', '12421230']);
    expect(b.play(at(8, 2), at(7, 2)).first.born.single.$1.power, Power.rainbow);
    b = make(['12421230', '10421230', '44130123', '12421230']);
    expect(b.play(at(8, 2), at(7, 2)).first.born.any((x) => x.$1.power == Power.bomb), isTrue);
  });

  test('swaps without a match or across the edge are refused', () {
    final b = make([]);
    expect(b.canSwap(at(8, 0), at(8, 1)), isFalse);
    expect(b.canSwap(at(7, 7), at(8, 0)), isFalse);
  });

  test('matches open the jars beside them', () {
    final b = make(['44104123', 'xx4x1230'], goals: [Goal(GoalType.jar, 3)]);
    expect(b.play(at(8, 2), at(7, 2)).first.boxes.length, 2);
    expect(b.box[at(8, 3)], 1, reason: 'not beside the match');
    sound(b);
  });

  test('vine creeps when left alone and stays put when it is hit', () {
    var b = make(['23012301', 'f1230123'], goals: [Goal(GoalType.vine, 1)], powers: {at(0, 4): Power.row});
    var beats = b.play(at(0, 4), at(0, 4));
    expect(beats.last.grow?.$1, at(8, 0));
    expect((b.goals.single.left, b.vine.where((f) => f).length), (2, 2));
    sound(b);
    b = make(['23012301', 'f123f123'], goals: [Goal(GoalType.vine, 2)], powers: {at(8, 2): Power.kite});
    beats = b.play(at(8, 2), at(8, 2));
    expect(beats.any((x) => x.grow != null), isFalse);
    expect(b.goals.single.left, 1, reason: 'the kite runs to the vine');
  });

  test('water waits for a dug way, then runs along it and opens the bulb', () {
    final b = make([], goals: [Goal(GoalType.bloom, 1)], spring: at(8, 0), bulbs: {at(8, 3)}, powers: {at(3, 3): Power.col, at(5, 1): Power.col, at(5, 2): Power.col});
    b.play(at(3, 3), at(3, 3));
    expect((b.dug[at(8, 3)], b.wet[at(8, 3)], b.goals.single.left), (true, false, 1), reason: 'dug, but no water near');
    expect(b.route().$1, greaterThan(0));
    for (final c in [1, 2]) {
      if (b.won) break;
      final p = [for (var r = 0; r < rows; r++) if (b.tiles[at(r, c)]!.power == Power.col) at(r, c)];
      if (p.isNotEmpty) b.play(p.first, p.first);
    }
    expect((b.won, b.wet[at(8, 3)], b.route().$1), (true, true, 0));
    sound(b);
  });

  test('kois cannot be broken and are handed over at the bottom', () {
    var b = make(['0123k123', '01230123'], goals: [Goal(GoalType.koi, 1)], powers: {at(7, 0): Power.row});
    b.play(at(7, 0), at(7, 0));
    expect((b.goals.single.left, b.tiles.where((t) => t?.kind == koi).length), (1, 1));
    b = make(['0123k123', '01230123'], goals: [Goal(GoalType.koi, 1)]);
    b.trowel(at(8, 4));
    expect((b.won, b.tiles.where((t) => t?.kind == koi).length), (true, 0));
    sound(b);
  });

  test('power pieces and pairs', () {
    int cleared(Map<int, Power> p, int from, int to) {
      final b = make([], powers: p), n = b.play(from, to).first.gone.length;
      sound(b);
      return n;
    }
    final a = at(4, 4), z = at(4, 5);
    expect(cleared({a: Power.row}, a, a), cols);
    expect(cleared({a: Power.bomb}, a, a), 25);
    expect(cleared({a: Power.kite}, a, a), 6);
    expect(cleared({a: Power.rainbow}, a, z), 19);
    expect(cleared({a: Power.row, z: Power.col}, a, z), rows + cols - 1);
    expect(cleared({a: Power.rainbow, z: Power.rainbow}, a, z), cells);
    expect(cleared({a: Power.rainbow, z: Power.bomb}, a, z), greaterThan(40));
    expect(cleared({a: Power.rainbow, z: Power.kite}, a, z), greaterThan(30));
    expect(cleared({a: Power.kite, z: Power.kite}, a, z), greaterThanOrEqualTo(7));
    expect(cleared({a: Power.kite, z: Power.row}, a, z), greaterThanOrEqualTo(cols));
  });

  test('the peacock clears what the goal needs', () {
    final b = make(['01230123', '4123x4x4'], goals: [Goal(GoalType.jar, 2)]);
    b.feathers();
    expect(b.won, isTrue);
    sound(b);
  });

  test('every level opens clean, its goals match the board, and long play keeps it consistent', () {
    for (var l = 0; l < levelCount; l++) {
      final b = openLevel(l, seed: l);
      expect(b.goals.length, inInclusiveRange(1, 3), reason: 'level ${l + 1}');
      expect(b.goals.every((g) => g.left > 0) && b.hasMove(), isTrue, reason: 'level ${l + 1}');
      sound(b);
      for (var n = 0; n < 20; n++) {
        if (n % 9 == 8) b.feathers();
        final (x, y) = botMove(b);
        final beats = b.play(x, y);
        expect(beats, isNotEmpty);
        sound(b);
        for (final g in b.goals) {
          if (g.type == GoalType.vine) expect(g.left, b.vine.where((f) => f).length);
          if (g.type == GoalType.bloom) expect(g.left, [for (var i = 0; i < cells; i++) if (b.bulb[i] && !b.wet[i]) i].length);
          if (g.type == GoalType.koi) expect(g.left, b.tiles.where((t) => t?.kind == koi).length);
        }
        // Each fall path ends where the tile now is.
        for (final e in beats.last.falls.entries) {
          expect(b.tiles[at(e.value.last.$2, e.value.last.$3)], same(e.key));
        }
        if (!b.hasMove()) b.shuffle();
        expect(b.hasMove(), isTrue);
      }
    }
  });

  test('every level can be won within its moves', () {
    for (var l = 0; l < levelCount; l++) {
      var wins = 0;
      for (var seed = 100; seed < 110; seed++) {
        final b = openLevel(l, seed: seed);
        for (var n = 0; n < movesFor(l) && !b.won; n++) {
          final (x, y) = botMove(b);
          b.play(x, y);
          if (!b.hasMove()) b.shuffle();
        }
        if (b.won) wins++;
      }
      expect(wins, greaterThanOrEqualTo(4), reason: 'level ${l + 1} is too hard');
    }
  });

  test('play goes on after the last level', () {
    for (var n = levelCount; n < levelCount * 3; n++) {
      expect(levelFor(n), inInclusiveRange(levelCount ~/ 2, levelCount - 1));
    }
  });
}
