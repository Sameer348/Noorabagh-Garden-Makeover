import 'board.dart';
import 'moves.dart';

const areaCount = 6, levelsPerArea = 15, levelCount = areaCount * levelsPerArea;

/// Board outlines: '#' is garden wall.
const _shapes = [
  ['........', '........', '........', '........', '........', '........', '........', '........', '........'],
  ['#......#', '........', '........', '........', '........', '........', '........', '........', '#......#'],
  ['...##...', '........', '........', '........', '........', '........', '........', '........', '...##...'],
  ['##....##', '#......#', '........', '........', '........', '........', '........', '#......#', '##....##'],
  ['........', '........', '........', '#......#', '#......#', '#......#', '........', '........', '........'],
  ['........', '........', '........', '...##...', '...##...', '...##...', '........', '........', '........'],
  ['#......#', '........', '........', '.#....#.', '........', '.#....#.', '........', '........', '#......#'],
  ['##....##', '##....##', '........', '........', '........', '........', '........', '........', '........'],
  ['........', '........', '........', '........', '........', '........', '........', '#......#', '##....##'],
  ['#......#', '........', '........', '........', '#..##..#', '........', '........', '........', '#......#'],
];

/// Where jars and vines stand, mirrored left to right.
const _spots = [
  ['........', '........', '........', '........', '........', '........', '........', '........', 'xxxxxxxx'],
  ['........', '........', '........', '...xx...', '..xxxx..', '..xxxx..', '...xx...', '........', '........'],
  ['........', '........', '........', '........', '........', 'xx....xx', 'xx....xx', 'xx....xx', '........'],
  ['........', '........', '........', '.x....x.', '..x..x..', '...xx...', '..x..x..', '.x....x.', '........'],
  ['........', '........', '........', '........', 'xxxxxxxx', '........', '........', '........', '........'],
  ['........', '........', 'x......x', 'x......x', 'x......x', 'x......x', 'x......x', 'x......x', '........'],
  ['........', '........', '........', '........', '........', '........', '.xxxxxx.', '.xxxxxx.', '........'],
  ['........', '........', '........', '.xx..xx.', '.xx..xx.', '........', '.xx..xx.', '.xx..xx.', '........'],
  ['........', '........', '........', 'x.x..x.x', '.x.xx.x.', 'x.x..x.x', '.x.xx.x.', '........', '........'],
  ['........', '........', '........', '..xxxx..', '..x..x..', '..x..x..', '..xxxx..', '........', '........'],
];

/// A spring and the bulbs it has to reach.
const _wells = [
  (58, [17, 22, 34]), (3, [56, 63, 44]), (32, [15, 47, 28]), (60, [18, 21, 24, 31]), (4, [40, 47, 58, 61]),
  (39, [8, 24, 48, 65]), (52, [9, 14, 33, 38]), (11, [32, 39, 57, 62]), (35, [9, 14, 57, 62]), (19, [48, 55, 66, 69]),
];

/// What each level asks for: digits are how many kinds to collect, w water for the bulbs,
/// j jars, J glazed jars, v vines, k koi. Each garden opens with its new idea.
const _asks = [
  '1 2 2 3 2 w w1 2 w w1 3 w w1 2 w2',
  'j j1 jw 2 j w1 j2 w j1 3 jw j w2 j1 jw1',
  'k k1 kj w k 3 kw j1 k2 kj w1 k jw k1 kjw',
  'v v1 w vj 3 vk v1 kw v j2 vw k1 v2 kj vw1',
  'J J1 w Jk vw J1 2 kJ v2 Jw 3 vk Jw1 vJ kwJ',
  'Jv kw J2 vw kJ w2 3 Jkv w1 vk Jw v2 kw1 vJ kwJ',
];

String asksFor(int n) => _asks[n ~/ levelsPerArea].split(' ')[n % levelsPerArea];

/// Levels are numbered from 0. Only the falling tiles depend on [seed].
Board openLevel(int n, {int? seed}) {
  final area = n ~/ levelsPerArea, step = n % levelsPerArea, ask = asksFor(n);
  final shape = _shapes[n < 3 ? 0 : (n * 7 + area) % _shapes.length];
  final hole = [for (var i = 0; i < cells; i++) shape[i ~/ cols][i % cols] == '#'];
  bool has(String s) => ask.contains(s);
  Iterable<int> spot(int k) => [for (var i = 0; i < cells; i++) if (_spots[k % _spots.length][i ~/ cols][i % cols] == 'x' && !hole[i]) i];
  final box = List.filled(cells, 0), vine = List.filled(cells, false);

  int? spring;
  final bulbs = <int>{};
  if (has('w')) {
    // The nearest open cell stands in for one that this outline walls off.
    int open(int at) => ([for (var i = 0; i < cells; i++) if (!hole[i] && !bulbs.contains(i)) i]..sort((a, b) => _far(a, at) - _far(b, at))).first;
    final (from, to) = _wells[(n * 3 + area) % _wells.length];
    spring = open(from);
    hole[spring] = true; // a fixture: no tile stands on it
    for (final b in to.take(n < 7 ? 2 : 4)) {
      bulbs.add(open(b));
    }
  }
  if (has('j') || has('J')) {
    for (final i in spot(n + area).where((i) => !bulbs.contains(i))) {
      box[i] = has('J') && (i % cols == 0 || i % cols == 7 || i % 3 == 0) ? 2 : 1;
    }
  }
  if (has('v')) {
    for (final i in spot(n * 3 + 2).where((i) => box[i] == 0 && !bulbs.contains(i)).take(has('j') || has('J') ? 4 : 8)) {
      box[i] = 1;
      vine[i] = true;
    }
  }
  final top = [for (var i = 0; i < cols * 2; i++) if (!hole[i] && box[i] == 0) i];
  final kois = has('k') ? {for (var c = 0; c < (ask == 'k' ? 3 : 2) + (area > 3 ? 1 : 0); c++) top[(c * 3 + n) % top.length]} : <int>{};
  final kinds = n < 3 ? 4 : (area > 2 && step == 14 ? 6 : 5);
  final colours = int.tryParse(ask.replaceAll(RegExp('[a-zA-Z]'), '')) ?? 0;
  final vines = vine.where((v) => v).length, jars = box.where((b) => b > 0).length - vines;
  return Board(kinds: kinds, hole: hole, box: box, vine: vine, spring: spring, bulbs: bulbs, kois: kois, seed: seed, goals: [
    if (kois.isNotEmpty) Goal(GoalType.koi, kois.length),
    if (bulbs.isNotEmpty) Goal(GoalType.bloom, bulbs.length),
    if (jars > 0) Goal(GoalType.jar, jars),
    if (vines > 0) Goal(GoalType.vine, vines),
    for (var k = 0; k < colours; k++) Goal(GoalType.tile, n < 3 ? 12 + n * 4 : 24 + step ~/ 2 + area, (n + k * 2) % kinds),
  ]);
}

int _far(int a, int b) => (a ~/ cols - b ~/ cols).abs() + (a % cols - b % cols).abs();

/// After the last level play goes on with the later ones again.
int levelFor(int n) => n < levelCount ? n : levelCount ~/ 2 + (n - levelCount) % (levelCount ~/ 2);
int movesFor(int n) => moveTable[n];

/// A careful but not brilliant player: takes the move that helps the goals most.
(int, int) botMove(Board b) {
  (int, int)? best;
  var top = double.negativeInfinity;
  int left(Iterable<int> g) => g.fold(0, (a, x) => a + x);
  double depth(Board x) => [for (var i = 0; i < cells; i++) if (x.tiles[i]?.kind == koi) (i ~/ cols).toDouble()].fold(0, (a, r) => a + r);
  final before = left(b.goals.map((g) => g.left)), kois = b.goals.where((g) => g.type == GoalType.koi).fold(0, (a, g) => a + g.left), deep = kois > 0 ? depth(b) : 0.0, dry = b.spring == null ? 0 : b.route().$1;
  for (final m in b.moves()) {
    final c = Board.copy(b, 1), beats = c.play(m.$1, m.$2);
    if (beats.isEmpty) continue;
    // Only the first beat is foreseeable; chains are luck.
    var s = (before - left(beats.first.goals)) * 3.0 + beats.first.gone.length * .3 + beats.first.born.length * 4 + (m.$1 ~/ cols) * .05;
    if (kois > 0) s += (depth(c) - deep + (kois - c.goals.first.left) * rows) * 2.5;
    if (dry > 0) s += (dry - c.route().$1) * 2.2;
    if (s > top) (top, best) = (s, m);
  }
  return best!;
}
