import 'package:flutter/material.dart' hide Page;
import '../art/draw.dart';
import '../cafe.dart';
import '../store.dart';
import 'play.dart';
import 'settings.dart';
import 'widgets.dart';

/// The cafe: one full-screen scene for each area, walked through sideways.
class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => HomeState();
}

class HomeState extends State<Home> {
  late final Store _store = Game.of(context).store;
  late int area = _store.current;
  late final _pages = PageController(initialPage: area);
  bool _list = false, _telling = false;
  int? _slot; // the job whose styles are on show
  int _style = 0;
  (int, int, int) _placed = (0, 0, 0);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Game.of(context).sound.music('home');
      _tell();
    });
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  /// Plays every story scene that is due: a closing one, then the opening of the next area.
  Future<void> _tell() async {
    if (_telling) return;
    _telling = true;
    final sound = Game.of(context).sound;
    while (_store.told < areas.length * 2) {
      if (!mounted) return;
      final a = _store.told ~/ 2, closing = _store.told.isOdd;
      if (closing ? !_store.finished(a) : !_store.isOpen(a)) break;
      if (closing) {
        sound.play('win');
        await card<void>(context, (c) => _Finished(a));
      } else if (area != a) {
        await _walk(a);
      }
      if (!mounted) return;
      await talk(context, closing ? areas[a].closing : areas[a].opening);
      _store.tell();
    }
    _telling = false;
  }

  Future<void> _walk(int a) => calmOf(context) ? Future.sync(() => _pages.jumpToPage(a)) : _pages.animateToPage(a, duration: const Duration(milliseconds: 520), curve: const Cubic(.77, 0, .175, 1));

  void _open(int slot) {
    final s = _store.styles(area)[slot];
    setState(() {
      _slot = slot;
      _style = s == undone ? 0 : s;
      _list = false;
    });
  }

  void _close() => setState(() {
    _slot = null;
    _list = false;
  });

  /// Touching a piece of the scene opens it. The frontmost one wins.
  void _touch(Offset p, Size z) {
    if (_slot != null || _list) return _close();
    if (!_store.isOpen(area)) return;
    final k = z.width / 100 < z.height / 165 ? z.width / 100 : z.height / 165, at = Offset((p.dx - z.width / 2) / k + 50, (p.dy - z.height * .6) / k + 92);
    final slots = areas[area].slots;
    for (var n = slots.length - 1; n >= 2; n--) {
      final d = at - slots[n].at;
      if (d.dx.abs() < slots[n].size * .3 && d.dy.abs() < slots[n].size * .3) {
        Game.of(context).sound.play('tap', .5);
        return _open(n);
      }
    }
  }

  void _confirm() {
    final slot = _slot!, first = _store.styles(area)[slot] == undone, sound = Game.of(context).sound;
    if (!_store.restore(area, slot, _style)) return;
    sound..play('place')..buzz(strong: true);
    if (first) sound.play('purr', .5);
    setState(() {
      _slot = null;
      _placed = (_placed.$1 + 1, area, slot);
    });
    if (first && _store.finished(area)) Future.delayed(const Duration(milliseconds: 1100), () => mounted ? _tell() : null);
  }

  Future<void> _play() async {
    _close();
    await go<void>(context, Play(_store.level));
    if (mounted) Game.of(context).sound.music('home');
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: _store, builder: (context, _) {
    final z = MediaQuery.sizeOf(context);
    return PopScope(canPop: _slot == null && !_list, onPopInvokedWithResult: (did, _) => did ? null : _close(), child: Scaffold(body: Stack(children: [
      PageView.builder(
        controller: _pages, itemCount: areas.length, physics: _slot == null && !_list ? null : const NeverScrollableScrollPhysics(),
        onPageChanged: (a) => setState(() => area = a),
        itemBuilder: (_, a) => GestureDetector(onTapUp: (d) => _touch(d.localPosition, z), child: Stack(fit: StackFit.expand, children: [
          Scene(a, a == area && _slot != null ? ([..._store.styles(a)]..[_slot!] = _style) : _store.styles(a), placed: _placed),
          if (!_store.isOpen(a)) _Locked(a),
        ]))),
      // A soft shade keeps the bars readable over any scene.
      IgnorePointer(child: Container(height: 150, decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x663A231B), Color(0x003A231B)])))),
      SafeArea(minimum: const EdgeInsets.fromLTRB(14, 8, 14, 14), child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 560), child: Column(children: [
        Row(children: [const Expanded(child: Align(alignment: Alignment.centerLeft, child: Purse())), const SizedBox(width: 10), RoundIcon(Icons.settings_rounded, 'Settings', onTap: () => go<void>(context, const Settings()))]),
        const SizedBox(height: 10),
        _Title(area, _store.done(area)),
        const Spacer(),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 240), reverseDuration: const Duration(milliseconds: 140), switchInCurve: easeOut,
          transitionBuilder: (child, a) => FadeTransition(opacity: a, child: SlideTransition(position: Tween(begin: const Offset(0, .12), end: Offset.zero).animate(a), child: child)),
          child: _slot != null ? _picker() : _list ? _jobs(z) : _bar()),
      ])))),
    ])));
  });

  Widget _bar() => Column(key: const ValueKey('bar'), mainAxisSize: MainAxisSize.min, children: [
    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      for (var a = 0; a < areas.length; a++) Press(label: areas[a].name, selected: a == area, onTap: () => _walk(a), child: SizedBox(width: 44, height: 40, child: Center(child: AnimatedContainer(
        duration: const Duration(milliseconds: 200), width: a == area ? 26 : 12, height: 12,
        decoration: BoxDecoration(color: a == area ? mustard : (_store.finished(a) ? teal : cream), borderRadius: BorderRadius.circular(6), border: Border.all(color: espresso, width: 1.6)))))),
    ]),
    const SizedBox(height: 6),
    Row(children: [
      Expanded(child: Stack(clipBehavior: Clip.none, children: [
        SizedBox(width: double.infinity, child: Enamel(_store.finished(area) ? 'Restyle' : 'To do', big: true, color: mustard, lead: Icon(_store.finished(area) ? Icons.brush_rounded : Icons.assignment_rounded, color: espresso), onTap: _store.isOpen(area) ? () => setState(() => _list = true) : null)),
        if (_store.canWork && area == _store.current && !_store.finished(area)) const Positioned(right: -4, top: -8, child: _Dot()),
      ])),
      const SizedBox(width: 12),
      Expanded(child: SizedBox(width: double.infinity, child: Enamel('Level ${_store.level + 1}', big: true, lead: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 28), onTap: _play))),
    ]),
  ]);

  Widget _jobs(Size z) {
    final styles = _store.styles(area), order = [for (var n = 0; n < slotsPerArea; n++) if (styles[n] == undone) n, for (var n = 0; n < slotsPerArea; n++) if (styles[n] != undone) n];
    return MenuCard(key: const ValueKey('jobs'), padding: const EdgeInsets.fromLTRB(14, 10, 8, 4), child: Column(mainAxisSize: MainAxisSize.min, children: [
      Row(children: [Expanded(child: Text(_store.finished(area) ? 'Change anything, free' : 'Jobs for today', style: head(21))), IconButton(tooltip: 'Close', onPressed: _close, icon: const Icon(Icons.close_rounded, color: espresso))]),
      ConstrainedBox(constraints: BoxConstraints(maxHeight: z.height * .42), child: ListView(shrinkWrap: true, padding: const EdgeInsets.only(bottom: 8), children: [
        for (final n in order) Press(
          label: '${areas[area].slots[n].name}, ${styles[n] == undone ? 'costs ${starCosts[n]} stars' : 'done, change it'}', onTap: () => _open(n),
          child: Padding(padding: const EdgeInsets.symmetric(vertical: 5), child: Row(children: [
            SizedBox(width: 52, height: 52, child: SlotView(area, n, styles[n])),
            const SizedBox(width: 12),
            Expanded(child: Text(areas[area].slots[n].name, style: body(17, espresso))),
            if (styles[n] == undone) ...[Text('${starCosts[n]}', style: digits(19, _store.stars >= starCosts[n] ? espresso : tomato)), const SizedBox(width: 3), Art.star(size: 26)] else const Icon(Icons.check_circle_rounded, color: teal, size: 26),
            const SizedBox(width: 8),
          ]))),
      ])),
    ]));
  }

  Widget _picker() {
    final slot = areas[area].slots[_slot!], now = _store.styles(area)[_slot!], cost = starCosts[_slot!], first = now == undone, can = !first || _store.stars >= cost;
    return MenuCard(key: const ValueKey('picker'), padding: const EdgeInsets.fromLTRB(12, 8, 12, 12), child: Column(mainAxisSize: MainAxisSize.min, children: [
      Row(children: [Expanded(child: Text(slot.name, style: head(21))), IconButton(tooltip: 'Close', onPressed: _close, icon: const Icon(Icons.close_rounded, color: espresso))]),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (var s = 0; s < 3; s++) Expanded(child: Press(label: slot.styles[s], selected: _style == s, onTap: () => setState(() => _style = s), child: Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: Column(children: [
          AspectRatio(aspectRatio: 1.05, child: AnimatedContainer(duration: const Duration(milliseconds: 160), padding: const EdgeInsets.all(3), decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: Border.all(color: _style == s ? tomato : const Color(0x00CB4030), width: 3)), child: SlotView(area, _slot!, s))),
          const SizedBox(height: 4),
          Text(slot.styles[s], textAlign: TextAlign.center, maxLines: 2, style: body(13.5, _style == s ? const Color(0xFFA83022) : mocha).copyWith(height: 1.15)),
        ])))),
      ]),
      const SizedBox(height: 10),
      can
        ? Enamel(first ? 'Do it for $cost' : 'Keep this one', big: true, lead: first ? Art.star(size: 26) : null, onTap: _confirm)
        : Column(children: [Text('You need $cost ${cost == 1 ? 'star' : 'stars'}. Win a level to earn one.', textAlign: TextAlign.center, style: body(15)), const SizedBox(height: 8), Enamel('Level ${_store.level + 1}', big: true, lead: const Icon(Icons.play_arrow_rounded, color: Colors.white), onTap: _play)]),
    ]));
  }
}

class _Dot extends StatelessWidget {
  const _Dot();
  @override
  Widget build(BuildContext context) => ExcludeSemantics(child: Container(width: 26, height: 26, alignment: Alignment.center, decoration: BoxDecoration(color: tomato, shape: BoxShape.circle, border: Border.all(color: cream, width: 2.4)), child: Text('!', style: digits(15, Colors.white))));
}

class _Title extends StatelessWidget {
  const _Title(this.area, this.done);
  final int area, done;
  @override
  Widget build(BuildContext context) => Semantics(header: true, label: '${areas[area].name}, $done of $slotsPerArea done', excludeSemantics: true, child: Container(
    padding: const EdgeInsets.fromLTRB(20, 7, 20, 9),
    decoration: BoxDecoration(color: espresso.withValues(alpha: .82), borderRadius: BorderRadius.circular(18)),
    child: Column(mainAxisSize: MainAxisSize.min, children: [
      Text(areas[area].name, style: head(20, cream)),
      const SizedBox(height: 6),
      Row(mainAxisSize: MainAxisSize.min, children: [
        for (var n = 0; n < slotsPerArea; n++) AnimatedContainer(duration: const Duration(milliseconds: 240), width: 15, height: 6, margin: const EdgeInsets.symmetric(horizontal: 1.5), decoration: BoxDecoration(color: n < done ? mustard : const Color(0x55FFF6E6), borderRadius: BorderRadius.circular(3))),
      ]),
    ])));
}

class _Locked extends StatelessWidget {
  const _Locked(this.area);
  final int area;
  @override
  Widget build(BuildContext context) => ColoredBox(color: const Color(0xA63A231B), child: Center(child: Padding(padding: const EdgeInsets.all(40), child: Column(mainAxisSize: MainAxisSize.min, children: [
    const Icon(Icons.lock_rounded, size: 54, color: mustard),
    const SizedBox(height: 10),
    Text('Finish the ${areas[area - 1].name} first', textAlign: TextAlign.center, style: head(22, cream)),
  ]))));
}

class _Finished extends StatelessWidget {
  const _Finished(this.area);
  final int area;
  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, children: [
    const Portrait(Who.biscuit, size: 130, happy: true),
    const SizedBox(height: 8),
    Text('${areas[area].name} is ready!', textAlign: TextAlign.center, style: head(26)),
    const SizedBox(height: 6),
    Text('A thank-you from the regulars: one more spoon and one more stir.', textAlign: TextAlign.center, style: body(16)),
    const SizedBox(height: 16),
    Enamel('Wonderful', big: true, onTap: () => Navigator.pop(context)),
  ]);
}
