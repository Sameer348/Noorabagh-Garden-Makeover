import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:noorabagh/audio.dart';
import 'package:noorabagh/garden.dart';
import 'package:noorabagh/game/board.dart';
import 'package:noorabagh/game/levels.dart';
import 'package:noorabagh/legal.dart';
import 'package:noorabagh/main.dart';
import 'package:noorabagh/spots.dart';
import 'package:noorabagh/store.dart';
import 'package:noorabagh/ui/home.dart';
import 'package:noorabagh/ui/play.dart';
import 'package:noorabagh/ui/scene.dart' show toCanvas;
import 'package:noorabagh/ui/settings.dart';

final total = areas.length * slotsPerArea;
const back = 'Back to the garden';
Map<String, Object> save({int stars = 0, int coins = 100, int level = 0, int told = 1, String styles = ''}) => {'save': jsonEncode({'stars': stars, 'coins': coins, 'level': level, 'told': told, 'styles': styles.padRight(total, '3')})};

Future<Store> open(WidgetTester t, {Widget home = const Home(), Map<String, Object> saved = const {}, Size size = const Size(390, 844), double text = 1, double ratio = 1}) async {
  t.view..physicalSize = size * ratio..devicePixelRatio = ratio;
  addTearDown(t.view.reset);
  t.platformDispatcher.textScaleFactorTestValue = text;
  addTearDown(t.platformDispatcher.clearAllTestValues);
  SharedPreferences.setMockInitialValues(saved);
  final s = Store(await SharedPreferences.getInstance());
  await t.pumpWidget(Noorabagh(store: s, sound: Sound(s), home: home));
  await frames(t, 25);
  return s;
}

Future<void> frames(WidgetTester t, int n) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 33));
  }
}

Future<void> tap(WidgetTester t, Object what, [int wait = 14]) async {
  await t.tap(what is Finder ? what : find.text(what as String));
  await frames(t, wait);
}

Future<void> hear(WidgetTester t, int lines) async {
  for (var n = 0; n < lines; n++) {
    await t.tapAt(const Offset(200, 760));
    await frames(t, 14);
  }
}

Finder get boardFinder => find.byWidgetPredicate((w) => w is CustomPaint && w.painter is BoardPaint);
PlayState playing(WidgetTester t) => t.state<PlayState>(find.byType(Play));

Future<void> move(WidgetTester t, int a, int b) async {
  final box = t.getRect(boardFinder), z = box.width / cols, from = box.topLeft + Offset((a % cols + .5) * z, (a ~/ cols + .5) * z);
  a == b ? await t.tapAt(from) : await t.dragFrom(from, Offset((b % cols - a % cols) * z, (b ~/ cols - a ~/ cols) * z));
}

Future<void> rest(WidgetTester t, PlayState p) async {
  for (var n = 0; n < 500 && p.busy && find.text(back).evaluate().isEmpty; n++) {
    await t.pump(const Duration(milliseconds: 33));
  }
}

void main() {
  testWidgets('first run: story, then a job is chosen, paid for and saved', (t) async {
    final s = await open(t, saved: save(stars: 1, told: 0));
    expect(find.text('To do').hitTestable(), findsNothing);
    await hear(t, areas[0].opening.length);
    expect(s.told, 1);
    await tap(t, 'To do');
    await tap(t, 'Court paving');
    await tap(t, 'Rose Checker');
    expect(s.styles(0)[0], undone, reason: 'looking is free');
    await tap(t, 'Do it for 1', 30);
    expect((s.styles(0)[0], s.stars), (1, 0));
    // Nothing left to spend: the next job explains why.
    await tap(t, 'To do');
    await tap(t, 'Great gate');
    expect(find.textContaining('Win a level to earn one'), findsOneWidget);
    expect(Store(await SharedPreferences.getInstance()).styles(0)[0], 1);
  });

  testWidgets('the last job ends the area, tells the story and walks to the next', (t) async {
    final s = await open(t, saved: save(stars: 2, styles: '00000'));
    await tap(t, 'To do');
    await tap(t, 'Fountain');
    await tap(t, 'Do it for 2', 60);
    expect(find.text('Gate Court is ready!'), findsOneWidget);
    await tap(t, 'Wonderful', 20);
    await hear(t, areas[0].closing.length);
    await frames(t, 20);
    expect(s.told, 2);
    await hear(t, areas[1].opening.length);
    expect((s.told, s.current, s.trowels, s.breezes), (3, 1, 4, 3));
    expect(t.state<HomeState>(find.byType(Home)).area, 1);
  });

  testWidgets('touching a finished piece in the scene restyles it for free', (t) async {
    const size = Size(390, 844);
    final s = await open(t, saved: save(styles: '000'), size: size);
    // The gate, where nothing stands in front of it.
    final (x, y, w, h) = spots[0]['10']!;
    final o = toCanvas(Offset.zero, size), k = toCanvas(const Offset(1, 1), size) - o;
    final at = Offset((x + w * .5 - o.dx) / k.dx, (y + h * .35 - o.dy) / k.dy);
    await t.tapAt(at);
    await frames(t, 14);
    await tap(t, 'White Arch');
    await tap(t, 'Keep this one', 30);
    expect((s.styles(0)[1], s.stars), (2, 0));
  });

  testWidgets('a level is played by hand, won, paid and counted', (t) async {
    final s = await open(t, saved: save());
    await tap(t, 'Level 1', 20);
    await tap(t, 'Play', 20);
    final p = playing(t);
    for (var turns = 0; find.text(back).evaluate().isEmpty && turns < 40; turns++) {
      final before = p.moves;
      final (a, b) = botMove(p.board);
      await move(t, a, b);
      await rest(t, p);
      expect(p.moves, before - 1);
      if (find.text('Out of moves').evaluate().isNotEmpty) fail('the bot lost level 1');
    }
    await frames(t, 30);
    expect((s.level, s.stars, s.coins), (1, 1, 100 + winPay + p.moves * movePay));
    await tap(t, back, 20);
    expect(find.text('Level 2'), findsOneWidget);
  });

  testWidgets('bad swaps are free, and trowel, breeze and Moti do their work', (t) async {
    final s = await open(t, home: const Play(17, seed: 4), saved: save(coins: 70));
    await tap(t, 'Play', 20);
    final p = playing(t), start = p.moves;
    final bad = [for (var i = 0; i < cells - 1; i++) if (i % cols < cols - 1 && p.board.tiles[i] != null && p.board.tiles[i + 1] != null && !p.board.canSwap(i, i + 1)) i].first;
    await move(t, bad, bad + 1);
    await frames(t, 20);
    expect((p.moves, p.busy), (start, false));

    final jar = [for (var i = 0; i < cells; i++) if (p.board.box[i] > 0) i].first, held = p.board.box[jar];
    await tap(t, find.bySemanticsLabel(RegExp('^Trowel')), 5);
    await move(t, jar, jar);
    await frames(t, 5);
    await rest(t, p);
    expect((s.trowels, p.moves), (2, start));
    expect(p.board.box[jar], lessThan(held));

    for (var n = 0; n < 3; n++) {
      await tap(t, find.bySemanticsLabel(RegExp('^Breeze')), 30);
    }
    expect((s.breezes, s.coins), (0, 10), reason: 'two in hand, then one bought');
    await t.tap(find.bySemanticsLabel(RegExp('^Breeze')), warnIfMissed: false);
    await frames(t, 30);
    expect(s.coins, 10);

    expect(find.bySemanticsLabel(RegExp('percent ready')), findsOneWidget);
    p.meter = motiFull;
    t.element(find.byType(Play)).markNeedsBuild();
    await frames(t, 15);
    final left = p.board.goals.fold(0, (a, g) => a + g.left);
    await tap(t, find.bySemanticsLabel('Moti is ready to help'), 5);
    await rest(t, p);
    expect((p.meter, p.moves), (0, start));
    expect(p.board.goals.fold(0, (a, g) => a + g.left), lessThan(left));
  });

  testWidgets('a swipe off the board or into a jar costs nothing and leaves the game ready', (t) async {
    await open(t, home: const Play(15, seed: 2), saved: save());
    await tap(t, 'Play', 20);
    final p = playing(t), start = p.moves, before = [...p.board.tiles], box = t.getRect(boardFinder), z = box.width / cols;
    var tried = 0;
    for (var i = 0; i < cells; i++) {
      if (p.board.tiles[i] == null) continue;
      for (final (d, to) in [(Offset(-z, 0), i % cols == 0 ? -1 : i - 1), (Offset(0, z), i + cols)]) {
        if (to >= 0 && to < cells && p.board.tiles[to] != null) continue;
        await t.dragFrom(box.topLeft + Offset((i % cols + .5) * z, (i ~/ cols + .5) * z), d);
        await t.pump(const Duration(milliseconds: 20));
        tried++;
      }
    }
    expect(tried, greaterThan(8));
    expect((p.moves, p.busy, p.view.held), (start, false, null));
    expect(p.board.tiles, before);
  });

  testWidgets('water reaches a bulb by play, and the bulb blooms', (t) async {
    await open(t, home: const Play(5, seed: 3), saved: save(level: 5));
    await tap(t, 'Play', 20);
    final p = playing(t), bulbs = [for (var i = 0; i < cells; i++) if (p.board.bulb[i]) i];
    expect(bulbs, isNotEmpty);
    expect(bulbs.any((i) => p.board.wet[i]), isFalse);
    for (var n = 0; n < 60 && find.text(back).evaluate().isEmpty; n++) {
      p.moves = 9; // the limit is not what is being tested
      final (a, b) = botMove(p.board);
      await move(t, a, b);
      await rest(t, p);
    }
    expect(bulbs.every((i) => p.board.wet[i] && p.view.bloomed.containsKey(i)), isTrue);
    await frames(t, 30);
    expect(find.text(back), findsOneWidget);
  });

  testWidgets('running out of moves offers a retry or more moves for coins', (t) async {
    final s = await open(t, home: const Play(40, seed: 2), saved: save(coins: 70));
    await tap(t, 'Play', 20);
    final p = playing(t)..moves = 1;
    Future<void> lose() async {
      final (a, b) = p.board.moves().firstWhere((m) => m.$1 != m.$2);
      await move(t, a, b);
      for (var n = 0; n < 300 && find.text('Out of moves').evaluate().isEmpty; n++) {
        await t.pump(const Duration(milliseconds: 33));
      }
      await frames(t, 20);
    }
    await lose();
    await tap(t, find.textContaining('5 more moves'), 20);
    expect((p.moves, s.coins, p.busy), (5, 10, false));
    p.moves = 1;
    await lose();
    await tap(t, 'Try again', 20);
    expect((p.moves, p.meter, p.busy, s.coins), (movesFor(40), 0, false, 10));
    expect(p.view.tiles.length, p.board.tiles.nonNulls.length);
  });

  for (final (size, text) in const [(Size(320, 568), 1.0), (Size(360, 640), 2.0), (Size(1024, 1366), 1.0), (Size(1280, 800), 1.0)]) {
    testWidgets('screens fit $size at text size $text', (t) async {
      for (final home in const <Widget>[Home(), Play(82), Play(4), Settings(), Legal('Privacy policy', privacyPolicy)]) {
        await open(t, home: home, saved: save(stars: 9, coins: 5000, level: 88, told: 11, styles: '1' * (total - 2)), size: size, text: text);
        expect(t.takeException(), isNull, reason: '$home');
        if (home is Home) {
          await tap(t, 'To do');
          expect(t.takeException(), isNull, reason: 'jobs');
          await tap(t, areas.last.slots.last.name, 25);
          expect(t.takeException(), isNull, reason: 'styles');
        }
        await t.pumpWidget(const SizedBox());
      }
    });
  }

  test('a broken save starts fresh instead of crashing', () async {
    for (final bad in ['', '{', '[1]', '{"stars":"x","level":-4,"styles":"12"}', '{"styles":"${'9' * total}"}']) {
      SharedPreferences.setMockInitialValues({'save': bad});
      final s = Store(await SharedPreferences.getInstance());
      expect((s.stars, s.coins, s.level, s.current), (0, 100, 0, 0));
    }
  });

  test('the stars of an area\'s levels pay for its jobs, and jobs cannot be taken without them', () async {
    expect(starCosts.reduce((a, b) => a + b), 15);
    expect(areas.length, 6);
    expect(areas.every((a) => a.slots.length == slotsPerArea && a.slots.every((s) => s.styles.length == undone)), isTrue);
    expect(spots.length, areas.length);
    SharedPreferences.setMockInitialValues({});
    final s = Store(await SharedPreferences.getInstance());
    expect(s.restore(0, 0, 0), isFalse);
    for (var n = 0; n < 5; n++) {
      s.win(0);
    }
    expect(s.restore(1, 0, 0), isFalse, reason: 'the next area is still locked');
    expect(s.restore(0, 5, 2), isTrue);
    expect(s.stars, 3);
  });
}
