// Synthesises every sound and tune in the game: sh tool/audio.sh
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

const rate = 32000;
final rng = Random(5);

void save(String path, List<double> s, {double peak = .8}) {
  final m = s.fold(1e-9, (double a, b) => max(a, b.abs())), d = ByteData(44 + s.length * 2);
  void tag(int o, String t) => [for (var i = 0; i < 4; i++) d.setUint8(o + i, t.codeUnitAt(i))];
  tag(0, 'RIFF'); d.setUint32(4, 36 + s.length * 2, Endian.little); tag(8, 'WAVE'); tag(12, 'fmt ');
  d.setUint32(16, 16, Endian.little); d.setUint16(20, 1, Endian.little); d.setUint16(22, 1, Endian.little);
  d.setUint32(24, rate, Endian.little); d.setUint32(28, rate * 2, Endian.little); d.setUint16(32, 2, Endian.little); d.setUint16(34, 16, Endian.little);
  tag(36, 'data'); d.setUint32(40, s.length * 2, Endian.little);
  for (var i = 0; i < s.length; i++) {
    d.setInt16(44 + i * 2, (s[i] / m * peak * 32767).round(), Endian.little);
  }
  File(path).writeAsBytesSync(d.buffer.asUint8List());
}

/// A tone sliding from [a] to [b] Hz, with optional noise.
List<double> tone(double sec, double a, double b, {double noise = 0, double bright = .3, double decay = 5}) {
  final n = (sec * rate).round();
  var ph = 0.0, lp = 0.0;
  return List.generate(n, (i) {
    final k = i / n;
    ph += 2 * pi * (a * pow(b / a, k)) / rate;
    lp += ((rng.nextDouble() * 2 - 1) - lp) * .35;
    return (sin(ph) + bright * sin(ph * 2) + bright * .4 * sin(ph * 3)) * (1 - noise) * exp(-decay * k) * min(1, i / 90) * min(1, (n - i) / 200) + lp * noise * exp(-decay * k) * min(1, i / 60);
  });
}

List<double> join(List<List<double>> parts, double gap) {
  final step = (gap * rate).round(), out = List.filled(step * (parts.length - 1) + parts.map((p) => p.length).reduce(max), 0.0);
  for (final (i, p) in parts.indexed) {
    for (var k = 0; k < p.length && i * step + k < out.length; k++) {
      out[i * step + k] += p[k];
    }
  }
  return out;
}

double hz(num n) => 440 * pow(2, (n - 69) / 12).toDouble();

class Tune {
  Tune(this.bpm, this.bars) : buf = Float64List((bars * 4 * 60 / bpm * rate).round());
  final double bpm;
  final int bars;
  final Float64List buf;

  void _add(double beat, double sec, double Function(double t, int i) f) {
    final at = (beat * 60 / bpm * rate).round(), n = (sec * rate).round();
    for (var i = 0; i < n; i++) {
      buf[(at + i) % buf.length] += f(i / rate, i); // tails wrap, so the loop has no seam
    }
  }

  void pluck(double beat, num note, double v) {
    final n = (rate / hz(note)).round(), ring = List.generate(n, (_) => rng.nextDouble() * 2 - 1);
    _add(beat, 1.6, (t, i) {
      final a = ring[i % n];
      ring[i % n] = (a + ring[(i + 1) % n]) * .4975;
      return a * v * min(1, (1.6 - t) * 5);
    });
  }

  /// A vibraphone: a soft bar with a slow shimmer.
  void vibes(double beat, num note, double v) => _add(beat, 1.9, (t, i) {
    final f = hz(note);
    return (sin(2 * pi * f * t) + .22 * sin(8 * pi * f * t) * exp(-9 * t)) * exp(-2.1 * t) * (1 + .22 * sin(2 * pi * 5 * t)) * min(1, t * 400) * min(1, (1.9 - t) * 6) * v;
  });

  /// Brushes on a snare.
  void brush(double beat, double sec, double v) => _add(beat, sec, (t, i) => (rng.nextDouble() * 2 - 1) * sin(pi * t / sec) * v);

  void pad(double beat, num note, double beats, double v) {
    final len = beats * 60 / bpm, f = hz(note);
    _add(beat, len + .8, (t, i) {
      final env = min(1, t / .7) * (t > len ? max(0, 1 - (t - len) / .8) : 1);
      return (sin(2 * pi * f * t) + .6 * sin(2 * pi * f * 1.004 * t) + .25 * sin(4 * pi * f * t)) * env * v;
    });
  }

  void bass(double beat, num note, double v) => _add(beat, .55, (t, i) => (sin(2 * pi * hz(note) * t) + .35 * sin(4 * pi * hz(note) * t)) * exp(-5 * t) * min(1, t * 200) * v);
  void drum(double beat, double f, double v) => _add(beat, .3, (t, i) => sin(2 * pi * f * (t + .02 * (1 - exp(-40 * t)))) * exp(-14 * t) * v);
  void shake(double beat, double v) => _add(beat, .07, (t, i) => (rng.nextDouble() * 2 - 1) * exp(-60 * t) * v);
}

/// Cafe jazz: [chords] by bar as (root, third, fifth, seventh), a walking bass and a melody made of chord notes.
Tune compose(double bpm, List<List<int>> chords, int seed, {required bool swing}) {
  final t = Tune(bpm, 16), r = Random(seed), off = swing ? .66 : .5;
  final phrase = [for (var b = 0; b < 4; b++) [for (var e = 0; e < 8; e++) r.nextDouble() < (e == 0 ? .8 : e.isEven ? .55 : .4) ? r.nextInt(5) : -1]];
  for (var bar = 0; bar < 16; bar++) {
    final ch = chords[bar % chords.length], next = chords[(bar + 1) % chords.length], at = bar * 4.0;
    for (final n in ch) {
      t.pad(at, n + (n < 60 ? 12 : 0), 4, .03);
    }
    // Guitar: off-beat stabs when swinging, a rolling bossa pattern when not.
    for (final e in swing ? const [1.0, 2.66, 3.0] : const [0.0, 1.5, 2.5, 3.0]) {
      for (final (i, n) in ch.skip(1).indexed) {
        t.pluck(at + e + i * .02, n, .17);
      }
    }
    if (swing) {
      final walk = [ch[0], ch[1], ch[2], next[0] + (next[0] > ch[0] ? -1 : 1)];
      for (var b = 0; b < 4; b++) {
        t.bass(at + b, walk[b] - 24, .42);
      }
    } else {
      for (final (e, n) in [(0.0, ch[0]), (1.5, ch[2]), (2.0, ch[2]), (3.5, ch[0])]) {
        t.bass(at + e, n - 24, .4);
      }
    }
    for (var b = 0; b < 4; b++) {
      t.brush(at + b, .22, b.isOdd ? .05 : .022);
      t.shake(at + b + off, .035);
    }
    // The tune rests in the last bar of each phrase, and the third phrase sits higher.
    final notes = [...ch, ch[0] + 12];
    for (var e = 0; e < 8; e++) {
      final d = phrase[bar % 4][e];
      if (d < 0 || (bar % 4 == 3 && e > 3) || (bar < 4 && e.isOdd)) continue;
      t.vibes(at + e ~/ 2 + (e.isOdd ? off : 0), notes[(d + (bar ~/ 4 == 3 && e > 4 ? 1 : 0)) % 5] + 12 + (bar ~/ 4 == 2 ? 12 : 0), e.isEven ? .24 : .17);
    }
  }
  return t;
}

/// A cat's call: a buzzy voice whose pitch and brightness rise and fall.
List<double> meow() {
  const sec = .52;
  final n = (sec * rate).round();
  var ph = 0.0;
  return List.generate(n, (i) {
    final k = i / n, f = 520 + 330 * sin(pi * pow(k, .7)) - 120 * k;
    ph += 2 * pi * f / rate;
    final open = sin(pi * pow(k, .8));
    return (sin(ph) + .75 * open * sin(2 * ph) + .55 * open * open * sin(3 * ph) + .2 * open * sin(4 * ph)) * sin(pi * pow(k, .6)) * (1 + .1 * sin(2 * pi * 27 * i / rate));
  });
}

List<double> purr() {
  const sec = 1.3;
  final n = (sec * rate).round();
  var lp = 0.0;
  return List.generate(n, (i) {
    final t = i / rate;
    lp += ((rng.nextDouble() * 2 - 1) - lp) * .06;
    return lp * pow(.5 + .5 * sin(2 * pi * 24 * t), 3) * sin(pi * i / n);
  });
}

void main() {
  const o = 'assets/audio';
  List<double> bell(num n, [double sec = .4]) => tone(sec, hz(n), hz(n), bright: .35, decay: 5);
  final sfx = <String, List<double>>{
    'tap': tone(.06, 900, 760, bright: .15, decay: 7),
    'swap': tone(.12, 420, 300, noise: .3, bright: .2, decay: 5),
    'nope': join([tone(.09, 230, 210, bright: .5), tone(.13, 190, 160, bright: .5)], .09),
    // Chains climb a major seventh chord.
    for (final (i, n) in const [70, 74, 77, 81, 84].indexed) 'pop$i': join([tone(.2, hz(n) * .8, hz(n), bright: .25, decay: 7), bell(n + 12, .2)], .03),
    'roll': tone(.4, 220, 520, noise: .7, bright: .3, decay: 2.4),
    'bang': join([tone(.24, 900, 1500, noise: .8, decay: 2), tone(.45, 150, 46, noise: .5, bright: .5, decay: 5)], .06),
    'swirl': join([for (final n in [70, 74, 77, 81, 82, 86, 89]) bell(n)], .045),
    'crate': join([tone(.08, 300, 180, noise: .6, decay: 6), tone(.14, 200, 110, noise: .75, bright: .4, decay: 7)], .035),
    'foam': join([for (final f in [500.0, 760.0, 1050.0]) tone(.07, f, f * 1.5, bright: .1, decay: 5)], .04),
    'mouse': join([for (var i = 0; i < 6; i++) tone(.035, 1700 + i * 120, 1500, noise: .4, decay: 6)], .042),
    'cake': join([bell(82), bell(86), bell(89, .6)], .07),
    'star': join([bell(86), bell(91, .6)], .08),
    'place': join([tone(.18, 180, 90, noise: .4, decay: 7), bell(77), bell(82), bell(86, .7)], .09),
    'win': join([for (final n in [65, 70, 74, 77, 82, 86]) tone(.9, hz(n), hz(n), bright: .35, decay: 4)], .11),
    'lose': join([for (final n in [69, 66, 62]) tone(.5, hz(n), hz(n), bright: .2, decay: 4)], .18),
    'meow': meow(),
    'purr': purr(),
  };
  Directory(o).createSync(recursive: true);
  sfx.forEach((k, v) => save('$o/$k.wav', v, peak: k == 'tap' ? .45 : k == 'meow' ? .55 : .72));
  // B flat major: a bossa for the cafe and a swing for the puzzles.
  const bb = [58, 62, 65, 69], gm = [55, 58, 62, 65], cm = [60, 63, 67, 70], f7 = [53, 57, 63, 67], eb = [63, 67, 70, 74], dm = [62, 65, 69, 72];
  save('$o/home.wav', compose(92, const [bb, gm, cm, f7, dm, gm, eb, f7], 12, swing: false).buf);
  save('$o/puzzle.wav', compose(116, const [bb, bb, eb, eb, cm, f7, dm, gm], 31, swing: true).buf);
}
