// Builds docs/, store/privacy_policy.txt and the end of the store listings from the in-game text: dart run tool/site.dart
import 'dart:io';
import 'package:noorabagh/legal.dart';

const root = 'https://sameer348.github.io/Noorabagh-Cafe-Makeover/';
const css = '''
@font-face{font-family:Literata;src:url(fonts/Literata-600SemiBold.ttf);font-weight:600;font-display:swap}
@font-face{font-family:Figtree;src:url(fonts/Figtree-500Medium.ttf);font-weight:500;font-display:swap}
*{box-sizing:border-box}html{-webkit-text-size-adjust:100%}
body{margin:0;background:#fff6e6;color:#3a231b;font:500 18px/1.6 Figtree,system-ui,sans-serif}
h1,h2,figcaption,.name{font-family:Literata,Georgia,serif;font-weight:600;line-height:1.12;text-wrap:balance}
a{color:#17696b;text-underline-offset:3px}a:focus-visible,input:focus-visible{outline:3px solid #a83022;outline-offset:3px}img{display:block;max-width:100%;height:auto}
.wrap{max-width:1060px;margin:auto;padding:0 22px}
nav{display:flex;align-items:center;gap:12px;padding-top:16px;padding-bottom:16px}nav img{width:44px;border-radius:12px}nav .name{flex:1;font-size:21px}nav a{padding:12px 4px;color:#3a231b}
.top{background:#17696b;color:#fff6e6}.top nav a{color:#fff6e6}
.hero{display:grid;grid-template-columns:1.1fr .9fr;gap:44px;align-items:end;padding-top:22px}
.hero>div{padding-bottom:64px}h1{font-size:clamp(46px,8vw,84px);margin:0}.sub{font-size:22px;color:#ffd98a;margin:6px 0 18px}
.hero img{border-radius:28px 28px 0 0;max-height:640px;width:100%;object-fit:cover;object-position:50% 40%}
section{padding:64px 0}h2{font-size:clamp(28px,4vw,42px);margin:0 0 10px}p{max-width:62ch}
.two{display:grid;grid-template-columns:1fr 1fr;gap:44px;align-items:center}
.cmp{position:relative;border-radius:24px;overflow:hidden}.cmp img{width:100%}.cmp .old{position:absolute;inset:0;clip-path:inset(0 calc(100% - var(--x,50%)) 0 0)}
.cmp i{position:absolute;top:0;bottom:0;left:var(--x,50%);width:4px;margin-left:-2px;background:#fff6e6}
.cmp input{position:absolute;inset:0;width:100%;height:100%;margin:0;opacity:0;cursor:ew-resize}.cmp:focus-within{outline:3px solid #a83022;outline-offset:3px}
.pieces{display:flex;flex-wrap:wrap;gap:12px}.pieces img{width:60px}
.rooms{display:grid;grid-template-columns:repeat(auto-fill,minmax(200px,1fr));gap:20px;margin-top:26px}.rooms figure{margin:0}.rooms img{border-radius:20px}.rooms figcaption{font-size:20px;margin-top:8px}
.text h2{font-size:24px;margin:30px 0 4px}.text p{margin:.3em 0;overflow-wrap:anywhere}
footer{background:#3a231b;color:#fff6e6;padding:30px 0}footer a{color:#ffd98a;display:inline-block;padding:10px 18px 10px 0}
@media(max-width:760px){.hero,.two{grid-template-columns:1fr}.hero>div{padding-bottom:0}section{padding:44px 0}}
''';

String page(String title, String about, String body, [String path = '']) => '''
<!doctype html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>$title</title>
<meta name="description" content="$about"><meta property="og:title" content="$title"><meta property="og:description" content="$about"><meta property="og:image" content="${root}img/share.png"><meta name="twitter:card" content="summary_large_image">
<link rel="canonical" href="$root$path"><link rel="icon" href="img/icon.png"><link rel="stylesheet" href="site.css"></head>
<body>$body<footer><div class="wrap"><p>$appTitle</p><a href="privacy.html">Privacy policy</a><a href="terms.html">Terms of use</a><a href="mailto:$contactEmail">Contact</a></div></footer></body></html>
''';
const nav = '<nav class="wrap"><img src="img/icon.png" width="256" height="256" alt=""><span class="name">Noorabagh</span><a href="./">Home</a><a href="privacy.html">Privacy</a></nav>';
String legal(String title, List<(String, String)> parts) => '$nav<main class="wrap text" style="padding-bottom:60px"><h1 style="font-size:44px;margin-top:20px">$title</h1><p>Effective date: $legalDate</p>${[
  for (final (h, t) in parts) '<h2>$h</h2><p>${t.replaceAll(contactEmail, '<a href="mailto:$contactEmail">$contactEmail</a>')}</p>',
].join()}</main>';

void main() {
  const names = ['Street Front', 'Front Counter', 'Cosy Lounge', 'Bakery', 'Cat Garden', 'Rooftop Terrace'];
  final home = '''
<div class="top">$nav<div class="wrap hero"><div><h1>Noorabagh</h1><p class="sub">Cafe Makeover</p><p>Aunt Odette left you her cafe, her recipes and one very opinionated cat. Solve match-3 puzzles, earn stars, and open the doors again.</p><p>Coming to Android and iOS. No ads, no purchases, no account.</p></div>
<img src="img/area0.png" width="600" height="990" alt="The finished cafe front with a striped awning, a teal door and a ginger cat"></div></div><main>
<section><div class="wrap two"><div><h2>From dusty to darling</h2><p>Drag across the picture to see what eight jobs do for the street front. Each job has three styles, and changing your mind later is free.</p></div>
<div class="cmp"><img src="img/area0.png" width="600" height="990" alt="The cafe front after the makeover"><img class="old" src="img/before.png" width="600" height="990" alt="The same front before, grey and cracked"><i></i><input type="range" min="0" max="100" value="50" aria-label="Compare before and after" oninput="this.parentNode.style.setProperty('--x',this.value+'%')"></div></div></section>
<section style="background:#f1dfc4"><div class="wrap"><h2>Match, pour, pounce</h2><p>Line up beans, berries and croissants across 90 puzzles. Roll out pins, boil kettles, wind up mice, and fill the meter so Biscuit the cat can pounce on the board.</p><div class="pieces">${[for (var k = 0; k < 6; k++) '<img src="img/piece$k.png" width="128" height="128" alt="">'].join()}</div></div></section>
<section><div class="wrap"><h2>Six places to restore</h2><div class="rooms">${[for (final (n, x) in names.indexed) '<figure><img loading="lazy" src="img/area$n.png" width="600" height="990" alt="$x after its makeover"><figcaption>$x</figcaption></figure>'].join()}</div></div></section></main>''';
  void write(String f, String s) => File(f)..parent.createSync(recursive: true)..writeAsStringSync(s);
  write('docs/site.css', css);
  write('docs/index.html', page(appTitle, 'A free offline match-3 game about restoring a cat cafe. No ads, no purchases, no data collected.', home));
  write('docs/privacy.html', page('Privacy policy | $appTitle', 'Noorabagh collects no data.', legal('Privacy policy', privacyPolicy), 'privacy.html'));
  write('docs/terms.html', page('Terms of use | $appTitle', 'Terms for playing Noorabagh.', legal('Terms of use', terms), 'terms.html'));
  write('docs/.nojekyll', '');
  for (final f in const ['Literata-600SemiBold.ttf', 'Figtree-500Medium.ttf', 'OFL.txt']) {
    File('docs/fonts/$f').parent.createSync(recursive: true);
    File('assets/fonts/$f').copySync('docs/fonts/$f');
  }
  String plain(String title, List<(String, String)> parts) => '$title\n\nApp: $appTitle\nPackage name: $packageName\nDeveloper: $maker\nEffective date: $legalDate\n\n${[for (final (h, t) in parts) '$h\n$t\n'].join('\n')}';
  write('store/privacy_policy.txt', plain('Privacy Policy', privacyPolicy));
  write('store/terms_of_use.txt', plain('Terms of Use', terms));
  // The same text closes both store listings.
  for (final f in const ['store/listing/google_play.md', 'store/listing/app_store.md']) {
    const mark = '\n## Privacy policy text\n';
    write(f, '${File(f).readAsStringSync().split(mark).first.trimRight()}\n$mark\n${plain('Privacy Policy', privacyPolicy)}');
  }
}
