// Builds docs/, store/privacy_policy.txt and the end of the store listings from the in-game text: dart run tool/site.dart
import 'dart:io';
import 'package:noorabagh/legal.dart';

const root = '$siteUrl/';
const css = '''
@font-face{font-family:Oswald;src:url(fonts/Oswald-SemiBold.ttf);font-weight:600;font-display:swap}
@font-face{font-family:Figtree;src:url(fonts/Figtree-500Medium.ttf);font-weight:500;font-display:swap}
*{box-sizing:border-box}html{-webkit-text-size-adjust:100%}
body{margin:0;background:#fff8e8;color:#16323d;font:500 18px/1.6 Figtree,system-ui,sans-serif}
h1,h2,figcaption,.name{font-family:Oswald,Impact,sans-serif;font-weight:600;line-height:1.14;text-wrap:balance}
a{color:#0c6470;text-underline-offset:3px}a:focus-visible,input:focus-visible{outline:3px solid #a3203a;outline-offset:3px}img{display:block;max-width:100%;height:auto}
.wrap{max-width:1080px;margin:auto;padding:0 22px}
nav{display:flex;align-items:center;gap:14px;padding-top:14px;padding-bottom:14px}nav img{width:44px;border-radius:12px}nav .name{flex:1;font-size:22px}nav a{padding:12px 4px;color:inherit}
.hero{position:relative;background:#16323d;color:#fff8e8;overflow:hidden}
.hero .art{position:absolute;inset:0 0 0 38%;background:linear-gradient(#16323dcc,#16323d00 110px),url(img/area0.jpg) 50% 42%/cover;-webkit-mask:linear-gradient(90deg,#0000,#000 34%);mask:linear-gradient(90deg,#0000,#000 34%)}
.hero nav{position:relative;text-shadow:0 1px 8px #16323d}.hero .in{position:relative;padding-top:84px;padding-bottom:110px}.hero p{max-width:34ch}h1{font-size:clamp(52px,9vw,100px);margin:0}.sub{font-size:26px;color:#f9c64f;margin:4px 0 20px}
section{padding:66px 0}h2{font-size:clamp(30px,4.4vw,46px);margin:0 0 10px}p{max-width:62ch}
.two{display:grid;grid-template-columns:.9fr 1.1fr;gap:48px;align-items:center}
.cmp{position:relative;border-radius:26px;overflow:hidden}.cmp img{width:100%}.cmp .old{position:absolute;inset:0;clip-path:inset(0 calc(100% - var(--x,50%)) 0 0)}
.cmp i{position:absolute;top:0;bottom:0;left:var(--x,50%);width:4px;margin-left:-2px;background:#fff8e8}
.cmp input{position:absolute;inset:0;width:100%;height:100%;margin:0;opacity:0;cursor:ew-resize}.cmp:focus-within{outline:3px solid #a3203a;outline-offset:3px}
.pieces{display:flex;flex-wrap:wrap;gap:14px;margin-top:22px}.pieces img{width:68px}
.rooms{display:grid;grid-template-columns:repeat(auto-fill,minmax(230px,1fr));gap:22px;margin-top:26px}.rooms figure{margin:0}.rooms img{border-radius:22px}.rooms figcaption{font-size:21px;margin-top:8px}
.text h2{font-size:24px;margin:30px 0 4px}.text p{margin:.3em 0;overflow-wrap:anywhere}
footer{background:#16323d;color:#fff8e8;padding:30px 0}footer a{color:#f9c64f;display:inline-block;padding:10px 18px 10px 0}
@media(max-width:760px){.two{grid-template-columns:1fr}section{padding:46px 0}.hero .art{inset:0 0 38% 0;-webkit-mask:linear-gradient(#000 55%,#0000);mask:linear-gradient(#000 55%,#0000)}.hero .in{padding-top:380px;padding-bottom:50px}}
''';

String page(String title, String about, String body, [String path = '']) => '''
<!doctype html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>$title</title>
<meta name="description" content="$about"><meta property="og:title" content="$title"><meta property="og:description" content="$about"><meta property="og:image" content="${root}img/share.png"><meta name="twitter:card" content="summary_large_image">
<link rel="canonical" href="$root$path"><link rel="icon" href="img/icon.png"><link rel="stylesheet" href="site.css"></head>
<body>$body<footer><div class="wrap"><p>$appTitle</p><a href="privacy.html">Privacy policy</a><a href="terms.html">Terms of use</a><a href="$supportUrl">Contact</a></div></footer></body></html>
''';
const nav = '<nav class="wrap"><img src="img/icon.png" width="256" height="256" alt=""><span class="name">Noorabagh</span><a href="./">Home</a><a href="privacy.html">Privacy</a></nav>';
String legal(String title, List<(String, String)> parts) => '$nav<main class="wrap text" style="padding-bottom:60px"><h1 style="font-size:44px;margin-top:20px">$title</h1><p>Effective date: $legalDate</p>${[
  for (final (h, t) in parts) '<h2>$h</h2><p>${t.replaceAll(supportUrl, '<a href="$supportUrl">$supportUrl</a>')}</p>',
].join()}</main>';

void main() {
  const names = ['Gate Court', 'Pomegranate Orchard', 'Water Court', 'Rose Terrace', 'Peacock Lawn', 'Moon Pavilion'];
  final home = '''
<div class="hero"><div class="art" role="img" aria-label="The restored gate court with its fountain, lamps and blue-domed gate"></div>$nav<div class="wrap in"><h1>Noorabagh</h1><p class="sub">Garden Makeover</p><p>Thirty years ago the water stopped. Solve match-3 puzzles, let the spring run again, and rebuild six gardens with Laleh, Ustad Karim and a peacock who thinks he owns the place.</p><p>Coming to Android and iOS. No ads, no purchases, no account.</p></div></div><main>
<section><div class="wrap two"><div><h2>From dust to fountains</h2><p>Drag across the picture to see what six jobs do for the Gate Court. Each job comes in three styles, and changing your mind later is free.</p></div>
<div class="cmp"><img src="img/area0.jpg" width="720" height="1080" alt="The gate court after the makeover"><img class="old" src="img/before.jpg" width="720" height="1080" alt="The same court before, dry and broken"><i></i><input type="range" min="0" max="100" value="50" aria-label="Compare before and after" oninput="this.parentNode.style.setProperty('--x',this.value+'%')"></div></div></section>
<section style="background:#cfeae6"><div class="wrap"><h2>Match, dig, let it flow</h2><p>Matches dig the soil under the board. Open a way from the spring to the buried bulbs, and the water runs through to make them bloom. 90 puzzles, no timers.</p><div class="pieces">${[for (var k = 0; k < 6; k++) '<img src="img/piece$k.png" width="128" height="128" alt="">'].join()}</div></div></section>
<section><div class="wrap"><h2>Six gardens to restore</h2><div class="rooms">${[for (final (n, x) in names.indexed) '<figure><img loading="lazy" src="img/area$n.jpg" width="720" height="1080" alt="$x after its makeover"><figcaption>$x</figcaption></figure>'].join()}</div></div></section></main>''';
  void write(String f, String s) => File(f)..parent.createSync(recursive: true)..writeAsStringSync(s);
  write('docs/site.css', css);
  write('docs/index.html', page(appTitle, 'A free offline match-3 game about bringing a lost garden back to life. No ads, no purchases, no data collected.', home));
  write('docs/privacy.html', page('Privacy policy | $appTitle', 'Noorabagh collects no data.', legal('Privacy policy', privacyPolicy), 'privacy.html'));
  write('docs/terms.html', page('Terms of use | $appTitle', 'Terms for playing Noorabagh.', legal('Terms of use', terms), 'terms.html'));
  write('docs/.nojekyll', '');
  for (final f in const ['Oswald-SemiBold.ttf', 'Figtree-500Medium.ttf', 'OFL.txt']) {
    File('docs/fonts/$f').parent.createSync(recursive: true);
    File('assets/fonts/$f').copySync('docs/fonts/$f');
  }
  String plain(String title, List<(String, String)> parts) => '$title\n\nApp: $appTitle\nPackage name: $packageName\nEffective date: $legalDate\n\n${[for (final (h, t) in parts) '$h\n$t\n'].join('\n')}';
  write('store/privacy_policy.txt', plain('Privacy Policy', privacyPolicy));
  write('store/terms_of_use.txt', plain('Terms of Use', terms));
  // The same text closes both store listings.
  for (final f in const ['store/listing/google_play.md', 'store/listing/app_store.md']) {
    const mark = '\n## Privacy policy text\n';
    write(f, '${File(f).readAsStringSync().split(mark).first.trimRight()}\n$mark\n${plain('Privacy Policy', privacyPolicy)}');
  }
}
