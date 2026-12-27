import 'package:flutter/material.dart' hide Page;
import '../legal.dart';
import '../store.dart';
import 'home.dart';
import 'widgets.dart';

class Settings extends StatelessWidget {
  const Settings({super.key});
  @override
  Widget build(BuildContext context) {
    final s = Game.of(context).store;
    Widget link(IconData i, String t, VoidCallback f, [Color k = ink]) => ListTile(leading: Icon(i, color: k), title: Text(t, style: body(17, k)), trailing: Icon(Icons.chevron_right_rounded, color: k), onTap: f);
    return Page(title: 'Settings', child: ListenableBuilder(listenable: s, builder: (_, _) {
      Widget toggle(IconData i, String t, String? sub, bool v, void Function(bool) f) => SwitchListTile(secondary: Icon(i, color: ink), title: Text(t, style: body(17, ink)), subtitle: sub == null ? null : Text(sub, style: body(14)), value: v, activeTrackColor: lagoon, onChanged: f);
      return ListView(padding: const EdgeInsets.only(top: 8, bottom: 40), children: [
        Panel(padding: const EdgeInsets.symmetric(vertical: 4), child: Material(type: MaterialType.transparency, child: Column(children: [
          toggle(Icons.volume_up_rounded, 'Sounds', null, s.sfx, (v) => s.sfx = v),
          toggle(Icons.music_note_rounded, 'Music', null, s.music, (v) => s.music = v),
          toggle(Icons.vibration_rounded, 'Vibration', null, s.buzz, (v) => s.buzz = v),
          toggle(Icons.spa_rounded, 'Calm effects', 'No shaking, fewer sparks, no drifting petals', s.calm, (v) => s.calm = v),
        ]))),
        const SizedBox(height: 16),
        Panel(padding: const EdgeInsets.symmetric(vertical: 4), child: Material(type: MaterialType.transparency, child: Column(children: [
          link(Icons.privacy_tip_rounded, 'Privacy policy', () => go<void>(context, const Legal('Privacy policy', privacyPolicy))),
          link(Icons.description_rounded, 'Terms of use', () => go<void>(context, const Legal('Terms of use', terms))),
          link(Icons.font_download_rounded, 'Open source licences', () => showLicensePage(context: context, applicationName: appTitle)),
          link(Icons.restart_alt_rounded, 'Reset progress', () => _reset(context, s), const Color(0xFFA3203A)),
        ]))),
      ]);
    }));
  }

  Future<void> _reset(BuildContext context, Store s) async {
    final yes = await card<bool>(context, dismissible: true, (c) => Column(mainAxisSize: MainAxisSize.min, children: [
      Text('Start all over?', style: head(24)),
      const SizedBox(height: 8),
      Text('Your stars, coins, levels and gardens will be erased. This cannot be undone.', textAlign: TextAlign.center, style: body(16)),
      const SizedBox(height: 18),
      Wrap(spacing: 12, runSpacing: 12, alignment: WrapAlignment.center, children: [
        Glaze('Keep my garden', color: saffron, onTap: () => Navigator.pop(c, false)),
        Glaze('Erase everything', onTap: () => Navigator.pop(c, true)),
      ]),
    ]));
    if (yes != true || !context.mounted) return;
    s.reset();
    Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute<void>(builder: (_) => const Home()), (_) => false);
  }
}

class Legal extends StatelessWidget {
  const Legal(this.title, this.parts, {super.key});
  final String title;
  final List<(String, String)> parts;
  @override
  Widget build(BuildContext context) => Page(title: title, child: SelectionArea(child: ListView(padding: const EdgeInsets.only(top: 8, bottom: 40), children: [
    Text('$appTitle\nLast updated: $legalDate', style: body(15)),
    for (final (h, t) in parts) ...[const SizedBox(height: 18), Semantics(header: true, child: Text(h, style: head(19))), const SizedBox(height: 4), Text(t, style: body(16, ink))],
  ])));
}
