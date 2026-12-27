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

  /// A santoor: two strings a hair apart, struck by a light hammer.
  void santoor(double beat, num note, double v) => _add(beat, 1.7, (t, i) {
    final f = hz(note);
    double string(double f) => sin(2 * pi * f * t) + .5 * sin(4.01 * pi * f * t) * exp(-3 * t) + .3 * sin(6.03 * pi * f * t) * exp(-7 * t);
    return (string(f) + string(f * 1.003)) * .5 * exp(-3.2 * t) * min(1, t * 600) * min(1, (1.7 - t) * 6) * v;
  });

  /// A reed flute: breath, a slow start and a late vibrato.
  void ney(double beat, num note, double beats, double v) {
    final len = beats * 60 / bpm;
    var lp = 0.0;
    _add(beat, len + .12, (t, i) {
      final f = hz(note), wob = .012 * min(1, t / .5) * sin(2 * pi * 5.2 * t) / (2 * pi * 5.2) * 2 * pi * f, ph = 2 * pi * f * t + wob;
      lp += ((rng.nextDouble() * 2 - 1) - lp) * .3;
      return (sin(ph) + .28 * sin(2 * ph) + .1 * sin(3 * ph) + lp * .22) * min(1, t / .07) * min(1, (len + .12 - t) / .12) * v;
    });
  }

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

/// Notes as "step:beats", steps counted along [scale] from [root]; "-" rests.
void sing(String line, List<int> scale, int root, double at, void Function(double beat, int note, double beats) play) {
  for (final w in line.split(' ')) {
    final p = w.split(':'), beats = double.parse(p[1]);
    if (p[0] != '-') {
      final d = int.parse(p[0]), oct = (d / 7).floor();
      play(at, root + oct * 12 + scale[d - oct * 7], beats);
    }
    at += beats;
  }
}

/// The garden: slow, in a Hijaz scale, a ney answering a santoor over a drone.
Tune garden() {
  const hijaz = [0, 1, 4, 5, 7, 8, 10], ground = [0, 0, 3, 0, 0, 6, 1, 0];
  final t = Tune(76, 16);
  const ask = ['0:1.5 1:.5 2:2', '3:1 2:1 1:1 0:1', '3:1.5 4:.5 5:1 4:1', '4:3 -:1', '4:1 5:.5 6:.5 7:2', '6:1 5:1 4:2', '3:.5 2:.5 1:1 2:1 1:1', '0:3 -:1'];
  for (var bar = 0; bar < 16; bar++) {
    final at = bar * 4.0, g = ground[bar % 8], root = 50 + hijaz[g];
    t.pad(at, 50, 4, .035);
    t.pad(at, 57, 4, .025);
    t.pluck(at, root - 12, .5);
    t.pluck(at + 2.5, root - 12, .3);
    for (var e = 0; e < 8; e++) {
      final d = g + const [0, 2, 4, 7, 4, 2, 4, 2][e];
      t.santoor(at + e * .5, 62 + hijaz[d % 7] + d ~/ 7 * 12, e == 0 ? .13 : .075);
    }
    if (bar < 8) {
      sing(ask[bar], hijaz, 62, at, (b, n, d) => t.santoor(b, n + 12, .24));
    } else {
      sing(ask[bar - 8], hijaz, 62, at, (b, n, d) => t.ney(b, n, d, .2));
    }
    for (final (b, f, v) in const [(0.0, 82.0, .4), (1.5, 170.0, .14), (2.0, 170.0, .2), (3.0, 82.0, .28), (3.5, 170.0, .14)]) {
      t.drum(at + b, f, v);
    }
  }
  return t;
}

/// The puzzle: a brighter scale and an eight-beat hand drum.
Tune puzzle() {
  const bright = [0, 2, 4, 5, 7, 9, 10], ground = [0, 0, 6, 3, 0, 4, 3, 0];
  const tune = ['4:.5 4:.5 5:.5 4:.5 2:1 0:1', '2:.5 3:.5 4:1 2:2', '6:.5 6:.5 5:.5 4:.5 3:1 1:1', '3:.5 4:.5 5:1 3:2', '7:1 6:.5 5:.5 4:1 2:1', '4:.5 5:.5 6:.5 5:.5 4:2', '3:.5 5:.5 4:.5 3:.5 2:1 1:1', '0:2 -:2'];
  final t = Tune(104, 24);
  for (var bar = 0; bar < 24; bar++) {
    final at = bar * 4.0, part = bar ~/ 8, g = ground[bar % 8];
    t.pad(at, 55, 4, .025);
    t.pad(at, 62, 4, .018);
    for (final b in const [0.0, 1.5, 3.0]) {
      t.bass(at + b, 43 + bright[g], .34);
    }
    for (var e = 0; e < 8; e++) {
      final d = g + const [0, 4, 2, 4, 0, 4, 2, 4][e];
      t.pluck(at + e * .5, 55 + bright[d % 7] + d ~/ 7 * 12, e.isEven ? .2 : .12);
    }
    // Santoor, then an airy middle for the flute, then both.
    if (part != 1) sing(tune[bar % 8], bright, 67, at, (b, n, d) => t.santoor(b, n, .26));
    if (part == 1) sing(tune[(bar + 4) % 8], bright, 67, at, (b, n, d) => t.ney(b, n, d, .15));
    if (part == 2) sing(tune[bar % 8], bright, 55, at, (b, n, d) => t.ney(b, n, d, .1));
    for (final (b, f, v) in const [(0.0, 78.0, .5), (.5, 210.0, .16), (1.0, 210.0, .24), (1.5, 78.0, .3), (2.5, 78.0, .36), (3.0, 210.0, .24), (3.5, 210.0, .14)]) {
      t.drum(at + b, f, v);
    }
    for (var e = 0; e < 8; e++) {
      t.shake(at + e * .5, e.isOdd ? .05 : .025);
    }
  }
  return t;
}

/// Moti's call: a peacock's rising two-note cry, softened so it is never harsh.
List<double> call() {
  const sec = .75;
  final n = (sec * rate).round();
  var ph = 0.0;
  return List.generate(n, (i) {
    final k = i / n, f = k < .35 ? 560 + 500 * k : 980 - 420 * (k - .35);
    ph += 2 * pi * f / rate;
    return (sin(ph) + .5 * sin(2 * ph) + .25 * sin(3 * ph)) * pow(sin(pi * pow(k, .7)), 1.5) * (1 + .12 * sin(2 * pi * 31 * i / rate));
  });
}

/// Water: many small rising drops over soft noise.
List<double> water(double sec, int drops) {
  final n = (sec * rate).round(), out = List.filled(n, 0.0);
  var lp = 0.0, slow = 0.0;
  for (var i = 0; i < n; i++) {
    lp += ((rng.nextDouble() * 2 - 1) - lp) * .12;
    slow += (lp - slow) * .02;
    out[i] = (lp - slow) * 1.1 * sin(pi * i / n);
  }
  for (var d = 0; d < drops; d++) {
    final f = 420 + rng.nextDouble() * 700, p = tone(.07, f, f * 1.7, bright: .05, decay: 5), at = (rng.nextDouble() * (n - p.length)).round();
    for (var k = 0; k < p.length; k++) {
      out[at + k] += p[k] * .3;
    }
  }
  return out;
}

void main() {
  const o = 'assets/audio';
  List<double> bell(num n, [double sec = .4]) => tone(sec, hz(n), hz(n), bright: .35, decay: 5);
  final sfx = <String, List<double>>{
    'tap': tone(.06, 900, 760, bright: .15, decay: 7),
    'swap': tone(.12, 420, 300, noise: .3, bright: .2, decay: 5),
    'nope': join([tone(.09, 230, 210, bright: .5), tone(.13, 190, 160, bright: .5)], .09),
    // Chains climb the scale of the puzzle tune.
    for (final (i, n) in const [67, 71, 74, 77, 79].indexed) 'pop$i': join([tone(.16, hz(n) * .75, hz(n), noise: .15, bright: .25, decay: 7), bell(n + 12, .22)], .03),
    'jet': tone(.42, 300, 1500, noise: .75, bright: .15, decay: 2.6),
    'bang': join([tone(.16, 700, 1100, noise: .8, decay: 2), tone(.5, 140, 48, noise: .45, bright: .5, decay: 5)], .05),
    'swirl': join([for (final n in [67, 71, 74, 77, 79, 83, 86, 91]) bell(n)], .045),
    'jar': join([tone(.05, 1500, 900, noise: .5, decay: 5), for (final f in [1900.0, 1300.0, 2300.0]) tone(.09, f, f * .8, noise: .35, bright: .5, decay: 7)], .03),
    'vine': join([for (final f in [500.0, 380.0, 300.0]) tone(.07, f, f * .6, noise: .85, decay: 6)], .045),
    'kite': tone(.5, 420, 980, noise: .8, bright: .1, decay: 1.6),
    'koi': join([tone(.1, 380, 900, bright: .05, decay: 4), water(.4, 9)], .06),
    'dig': join([tone(.09, 170, 90, noise: .7, decay: 6), tone(.08, 240, 130, noise: .85, decay: 7)], .05),
    'flow': water(.6, 14),
    'bloom': join([bell(79), bell(83), bell(86), bell(91, .7)], .06),
    'star': join([bell(86), bell(91, .6)], .08),
    'place': join([tone(.18, 180, 90, noise: .4, decay: 7), bell(74), bell(79), bell(83, .7)], .09),
    'win': join([for (final n in [62, 67, 71, 74, 79, 83]) tone(.9, hz(n), hz(n), bright: .35, decay: 4)], .11),
    'lose': join([for (final n in [67, 63, 62]) tone(.5, hz(n), hz(n), bright: .2, decay: 4)], .18),
    'call': call(),
  };
  Directory(o).createSync(recursive: true);
  sfx.forEach((k, v) => save('$o/$k.wav', v, peak: switch (k) { 'tap' => .45, 'call' => .5, 'flow' => .5, _ => .72 }));
  save('$o/home.wav', garden().buf);
  save('$o/puzzle.wav', puzzle().buf);
}
