// The game playing itself on a real device, with frame times: flutter run --profile -t tool/autoplay.dart
// Each line also goes to tmp/autoplay.txt in the app's container, since release builds may not print.
// ignore_for_file: invalid_use_of_visible_for_testing_member
import 'dart:io';
import 'dart:ui';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart' hide Page;
import 'package:noorabagh/audio.dart';
import 'package:noorabagh/game/board.dart';
import 'package:noorabagh/game/levels.dart';
import 'package:noorabagh/main.dart';
import 'package:noorabagh/sprites.dart';
import 'package:noorabagh/store.dart';
import 'package:noorabagh/ui/home.dart';
import 'package:noorabagh/ui/play.dart';
import 'package:noorabagh/ui/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _log = File('${Directory.systemTemp.path}/autoplay.txt');
void say(String line) {
  debugPrint(line);
  _log.writeAsStringSync('${DateTime.now().toIso8601String()} $line\n', mode: FileMode.append, flush: true);
}

Element? find(bool Function(Widget) test) {
  Element? hit;
  void walk(Element e) {
    if (test(e.widget)) hit = e; // the last match is the one on top
    e.visitChildren(walk);
  }
  WidgetsBinding.instance.rootElement!.visitChildren(walk);
  return hit;
}

Rect rect(Element e) {
  final b = e.findRenderObject()! as RenderBox;
  return b.localToGlobal(Offset.zero) & b.size;
}

var _pointer = 1;
Future<void> drag(Offset a, Offset b) async {
  final g = GestureBinding.instance, p = _pointer++;
  g.handlePointerEvent(PointerDownEvent(pointer: p, position: a));
  for (var n = 1; n <= 4 && a != b; n++) {
    await wait(12);
    g.handlePointerEvent(PointerMoveEvent(pointer: p, position: Offset.lerp(a, b, n / 4)!, delta: (b - a) / 4));
  }
  await wait(30);
  g.handlePointerEvent(PointerUpEvent(pointer: p, position: b));
}

Future<void> wait(int ms) => Future.delayed(Duration(milliseconds: ms));
Future<bool> tap(Pattern label) async {
  for (var n = 0; n < 20; n++) {
    final e = find((w) => w is Press && w.onTap != null && label.allMatches(w.label).isNotEmpty);
    if (e != null) {
      final o = rect(e).center;
      await drag(o, o);
      await wait(700);
      return true;
    }
    await wait(150);
  }
  say('AUTOPLAY missing: $label');
  return false;
}

final _times = <FrameTiming>[];
void report(String what) {
  if (_times.isEmpty) return;
  double at(List<int> v, double q) => (v..sort())[(q * (v.length - 1)).round()] / 1000;
  final ui = [for (final f in _times) f.buildDuration.inMicroseconds], gpu = [for (final f in _times) f.rasterDuration.inMicroseconds];
  say('AUTOPLAY $what: ${_times.length} frames, build p50 ${at(ui, .5)} p99 ${at(ui, .99)} ms, raster p50 ${at(gpu, .5)} p99 ${at(gpu, .99)} ms');
  _times.clear();
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  _log.writeAsStringSync('');
  SharedPreferences.setMockInitialValues({}); // the player's own save is left alone
  final store = Store(await SharedPreferences.getInstance()), sound = Sound(store);
  FlutterError.onError = (d) => say('AUTOPLAY ERROR ${d.exceptionAsString()}');
  PlatformDispatcher.instance.onError = (e, s) {
    say('AUTOPLAY ERROR $e\n$s');
    return true;
  };
  await loadSprites();
  sound.init().ignore();
  WidgetsBinding.instance.addTimingsCallback(_times.addAll);
  runApp(Noorabagh(store: store, sound: sound));
  await wait(2500);
  report('opening');
  await story();
  for (var n = 0; n < 2; n++) {
    await tap(RegExp(r'^Level \d'));
    await play();
    await tap('Back to the garden');
    if (n > 0) continue; // the second star does not pay for a job yet
    await tap('To do');
    await tap(RegExp(', costs 1 stars'));
    await tap(RegExp('^Do it for'));
    await wait(1500);
    report('decorating');
  }
  // A late level: every blocker, the longest chains.
  Navigator.of(find((w) => w is Home)!).push(MaterialPageRoute<void>(builder: (_) => const Play(82, seed: 5)));
  await wait(900);
  await play();
  say('AUTOPLAY done: level ${store.level}, stars ${store.stars}, coins ${store.coins}, told ${store.told}');
}

Future<void> story() async {
  while (find((w) => w is Press && w.label.endsWith('. Next')) != null) {
    await tap(RegExp(r'\. Next$'));
  }
}

/// Plays the open level to a win or a loss.
Future<void> play() async {
  await tap(RegExp(r'^Play$'));
  final s = (find((w) => w is Play)! as StatefulElement).state as PlayState;
  bool over() => find((w) => w is Press && w.label == 'Back to the garden') != null;
  while (!over()) {
    if (s.busy) {
      await wait(60);
      continue;
    }
    final (a, b) = botMove(s.board);
    final r = rect(find((w) => w is CustomPaint && w.painter is BoardPaint)!), z = r.width / cols;
    Offset at(int i) => r.topLeft + Offset((i % cols + .5) * z, (i ~/ cols + .5) * z);
    await drag(at(a), at(b));
    await wait(40);
  }
  say('AUTOPLAY level ${s.widget.level + 1} over, moves left ${s.moves}');
  report('level ${s.widget.level + 1}');
}
