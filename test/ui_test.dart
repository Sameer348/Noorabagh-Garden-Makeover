import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:noorabagh/audio.dart';
import 'package:noorabagh/cafe.dart';
import 'package:noorabagh/game/board.dart';
import 'package:noorabagh/game/levels.dart';
import 'package:noorabagh/legal.dart';
import 'package:noorabagh/main.dart';
import 'package:noorabagh/store.dart';
import 'package:noorabagh/ui/home.dart';
import 'package:noorabagh/ui/play.dart';
import 'package:noorabagh/ui/settings.dart';

const total = areaCount * slotsPerArea;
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

Future<void> hear(WidgetTester t, int lines) async {
  for (var n = 0; n < lines; n++) {
    await t.tapAt(const Offset(200, 760));
    await frames(t, 14);
  }
}

Finder get boardFinder => find.byWidgetPredicate((w) => w is CustomPaint && w.painter is BoardPaint);

Future<void> move(WidgetTester t, int a, int b) async {
  final box = t.getRect(boardFinder), z = box.width / cols, from = box.topLeft + Offset((a % cols + .5) * z, (a ~/ cols + .5) * z);
  a == b ? await t.tapAt(from) : await t.dragFrom(from, Offset((b % cols - a % cols) * z, (b ~/ cols - a ~/ cols) * z));
}

Future<void> rest(WidgetTester t, PlayState p) async {
  for (var n = 0; n < 500 && p.busy && find.text('Back to the cafe').evaluate().isEmpty; n++) {
    await t.pump(const Duration(milliseconds: 33));
  }
}

void main() {
  testWidgets('first run: story, then a job is chosen, paid for and saved', (t) async {
    final s = await open(t, saved: save(stars: 1, told: 0));
    expect(find.textContaining('Aunt Odette'), findsOneWidget);
    await hear(t, areas[0].opening.length);
    expect(s.told, 1);
    await t.tap(find.text('To do'));
    await frames(t, 12);
    await t.tap(find.text('Front wall'));
    await frames(t, 12);
    await t.tap(find.text('Sea Boards'));
    await frames(t, 12);
    expect(s.styles(0)[0], undone, reason: 'looking is free');
    await t.tap(find.text('Do it for 1'));
    await frames(t, 30);
    expect((s.styles(0)[0], s.stars), (1, 0));
    // Nothing left to spend: the next job explains why.
    await t.tap(find.text('To do'));
    await frames(t, 12);
    await t.tap(find.text('Pavement'));
    await frames(t, 12);
    expect(find.textContaining('Win a level to earn one'), findsOneWidget);
    expect(Store(await SharedPreferences.getInstance()).styles(0)[0], 1);
  });

  testWidgets('the last job ends the area, tells the story and walks to the next', (t) async {
    final s = await open(t, saved: save(stars: 3, styles: '0000000'));
    await t.tap(find.text('To do'));
    await frames(t, 12);
    await t.tap(find.text('Terrace table'));
    await frames(t, 12);
    await t.tap(find.text('Do it for 3'));
    await frames(t, 60);
    expect(find.text('Street Front is ready!'), findsOneWidget);
    await t.tap(find.text('Wonderful'));
    await frames(t, 20);
    await hear(t, areas[0].closing.length);
    await frames(t, 20);
    expect(find.textContaining('I\'m Pip'), findsOneWidget);
    await hear(t, areas[1].opening.length);
    expect((s.told, s.current, s.spoons, s.stirs), (3, 1, 4, 3));
    expect(t.state<HomeState>(find.byType(Home)).area, 1);
  });

  testWidgets('touching a finished piece in the scene restyles it for free', (t) async {
    final s = await open(t, saved: save(styles: '0000'));
    await t.tapAt(const Offset(80, 420)); // the front door
    await frames(t, 12);
    await t.tap(find.text('Red Arch'));
    await frames(t, 12);
    await t.tap(find.text('Keep this one'));
    await frames(t, 30);
    expect((s.styles(0)[2], s.stars), (1, 0));
  });

  testWidgets('a level is played by hand, won, paid and counted', (t) async {
    final s = await open(t, saved: save());
    await t.tap(find.text('Level 1'));
    await frames(t, 20);
    await t.tap(find.text('Play'));
    await frames(t, 20);
    final p = t.state<PlayState>(find.byType(Play));
    for (var turns = 0; find.text('Back to the cafe').evaluate().isEmpty && turns < 40; turns++) {
      final before = p.moves;
      final (a, b) = botMove(p.board);
      await move(t, a, b);
      await rest(t, p);
      expect(p.moves, before - 1);
      if (find.text('Out of moves').evaluate().isNotEmpty) fail('the bot lost level 1');
    }
    await frames(t, 30);
    expect((s.level, s.stars, s.coins), (1, 1, 100 + winPay + p.moves * movePay));
    await t.tap(find.text('Back to the cafe'));
    await frames(t, 20);
    expect(find.text('Level 2'), findsOneWidget);
  });

  testWidgets('bad swaps are free, and spoon, stir and pounce do their work', (t) async {
    final s = await open(t, home: const Play(17, seed: 4), saved: save(coins: 70));
    await t.tap(find.text('Play'));
    await frames(t, 20);
    final p = t.state<PlayState>(find.byType(Play)), start = p.moves;
    final bad = [for (var i = 0; i < cells - 1; i++) if (i % cols < cols - 1 && p.board.tiles[i] != null && p.board.tiles[i + 1] != null && !p.board.canSwap(i, i + 1)) i].first;
    await move(t, bad, bad + 1);
    await frames(t, 20);
    expect((p.moves, p.busy), (start, false));

    final crate = [for (var i = 0; i < cells; i++) if (p.board.box[i] > 0) i].first;
    await t.tap(find.bySemanticsLabel(RegExp('^Spoon')));
    await frames(t, 5);
    await move(t, crate, crate);
    await frames(t, 5);
    await rest(t, p);
    expect((s.spoons, p.moves, p.board.box[crate]), (2, start, 0));

    for (var n = 0; n < 3; n++) {
      await t.tap(find.bySemanticsLabel(RegExp('^Stir')));
      await frames(t, 30);
    }
    expect((s.stirs, s.coins), (0, 10), reason: 'two in hand, then one bought');
    await t.tap(find.bySemanticsLabel(RegExp('^Stir')), warnIfMissed: false);
    await frames(t, 30);
    expect(s.coins, 10);

    expect(find.bySemanticsLabel(RegExp('percent ready')), findsOneWidget);
    p.meter = catFull;
    await move(t, bad, bad); // any touch redraws nothing, so mark it by hand
    t.element(find.byType(Play)).markNeedsBuild();
    await frames(t, 15);
    final left = p.board.goals.fold(0, (a, g) => a + g.left);
    await t.tap(find.bySemanticsLabel('Biscuit is ready to pounce'));
    await frames(t, 5);
    await rest(t, p);
    expect((p.meter, p.moves), (0, start));
    expect(p.board.goals.fold(0, (a, g) => a + g.left), lessThan(left));
  });

  testWidgets('a swipe off the board or into a crate costs nothing and leaves the game ready', (t) async {
    await open(t, home: const Play(15, seed: 2), saved: save());
    await t.tap(find.text('Play'));
    await frames(t, 20);
    final p = t.state<PlayState>(find.byType(Play)), start = p.moves, before = [...p.board.tiles];
    final box = t.getRect(find.byWidgetPredicate((w) => w is CustomPaint && w.painter is BoardPaint)), z = box.width / cols;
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

  testWidgets('running out of moves offers a retry or more moves for coins', (t) async {
    final s = await open(t, home: const Play(40, seed: 2), saved: save(coins: 70));
    await t.tap(find.text('Play'));
    await frames(t, 20);
    final p = t.state<PlayState>(find.byType(Play))..moves = 1;
    final (a, b) = p.board.moves().firstWhere((m) => m.$1 != m.$2);
    await move(t, a, b);
    for (var n = 0; n < 300 && find.text('Out of moves').evaluate().isEmpty; n++) {
      await t.pump(const Duration(milliseconds: 33));
    }
    await frames(t, 20);
    await t.tap(find.textContaining('5 more moves'));
    await frames(t, 20);
    expect((p.moves, s.coins, p.busy), (5, 10, false));
  });

  for (final (size, text) in const [(Size(320, 568), 1.0), (Size(360, 640), 2.0), (Size(1024, 1366), 1.0), (Size(1280, 800), 1.0)]) {
    testWidgets('screens fit $size at text size $text', (t) async {
      for (final home in const <Widget>[Home(), Play(82), Play(4), Settings(), Legal('Privacy policy', privacyPolicy)]) {
        await open(t, home: home, saved: save(stars: 9, coins: 5000, level: 88, told: 12, styles: '1' * (total - 2)), size: size, text: text);
        expect(t.takeException(), isNull, reason: '$home');
        if (home is Home) {
          await t.tap(find.text('To do'));
          await frames(t, 12);
          expect(t.takeException(), isNull, reason: 'jobs');
          await t.tap(find.text('Lanterns'));
          await frames(t, 25);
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
    expect(starCosts.reduce((a, b) => a + b), levelsPerArea);
    expect(areas.length, areaCount);
    expect(areas.every((a) => a.slots.length == slotsPerArea && a.slots.every((s) => s.styles.length == undone)), isTrue);
    SharedPreferences.setMockInitialValues({});
    final s = Store(await SharedPreferences.getInstance());
    expect(s.restore(0, 0, 0), isFalse);
    for (var n = 0; n < 5; n++) {
      s.win(0);
    }
    expect(s.restore(1, 0, 0), isFalse, reason: 'the next area is still locked');
    expect(s.restore(0, 7, 2), isTrue);
    expect(s.stars, 2);
  });
}
