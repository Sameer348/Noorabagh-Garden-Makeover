// Plays every level many times and writes the move limits: dart run tool/tune.dart
import 'dart:io';
import 'dart:isolate';
import 'package:noorabagh/game/levels.dart';

int solve(int level, int seed) {
  final b = openLevel(level, seed: seed);
  for (var n = 1; n <= 120; n++) {
    final m = botMove(b);
    b.play(m.$1, m.$2);
    if (b.won) return n;
    if (!b.hasMove()) b.shuffle();
  }
  return 999;
}

Future<void> main() async {
  const games = 16, lanes = 4;
  final parts = await Future.wait([for (var k = 0; k < lanes; k++) Isolate.run(() => {for (var l = k; l < levelCount; l += lanes) l: [for (var s = 0; s < games; s++) solve(l, s)]..sort()})]);
  final all = {for (final p in parts) ...p}, out = <int>[];
  for (var l = 0; l < levelCount; l++) {
    // Early levels are generous; later ones need a plan. The last level of an area is the test.
    final n = all[l]!, step = l % levelsPerArea, share = l < 10 ? .95 : step == 14 ? .7 : .85;
    out.add(n[(share * (games - 1)).round()] + (l < 10 ? 4 : 2));
    stdout.writeln('${l + 1} ${asksFor(l)}: ${n.first}/${n[games ~/ 2]}/${n.last} -> ${out.last}  ${[for (final g in openLevel(l, seed: 1).goals) '${g.type.name}:${g.left}'].join(' ')}');
  }
  File('lib/game/moves.dart').writeAsStringSync('// Written by tool/tune.dart from the results of a playing bot.\nconst moveTable = <int>[\n${[for (var i = 0; i < out.length; i += 15) '  ${out.sublist(i, i + 15).join(', ')},'].join('\n')}\n];\n');
}
