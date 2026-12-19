// Synthesises every sound and the music loop from pure maths (no samples),
// so all audio is original. Run from the project root:
//   dart run tool/generate_audio.dart
//   afconvert -f m4af -d aac -b 64000 assets/audio/music.wav assets/audio/music.m4a
//   rm assets/audio/music.wav
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

const sr = 44100;
final rng = Random(7);

void main() {
  Directory('assets/audio').createSync(recursive: true);
  _write('click', _click(), level: 0.45);
  _write('flow', _flow(), level: 0.55);
  _write('crystal', _crystal(), level: 0.55);
  _write('melt', _melt(), level: 0.6);
  _write('ice', _ice(), level: 0.5);
  _write('complete', _complete(), level: 0.8);
  _write('fail', _fail(), level: 0.6);
  _write('pause', _pause(), level: 0.45);
  _write('resume', _resume(), level: 0.45);
  _write('music', _music(), rate: 22050, level: 0.7);
  stdout.writeln('Audio written to assets/audio/');
}

Float64List _buf(double s, [int rate = sr]) => Float64List((s * rate).round());

/// Low-passed white noise, [k] = smoothing (smaller = darker).
Iterable<double> _noise(int n, double k) sync* {
  var lp = 0.0;
  for (var i = 0; i < n; i++) {
    lp += ((rng.nextDouble() * 2 - 1) - lp) * k;
    yield lp;
  }
}

void _bell(Float64List o, double start, double f, double amp, double decay) {
  const parts = [1.0, 2.0, 3.01, 4.17];
  const amps = [1.0, 0.32, 0.12, 0.06];
  final s0 = (start * sr).round();
  final n = min(o.length - s0, (decay * 6 * sr).round());
  for (var i = 0; i < n; i++) {
    final t = i / sr;
    var v = 0.0;
    for (var p = 0; p < parts.length; p++) {
      v += amps[p] * sin(2 * pi * f * parts[p] * t) * exp(-t / (decay / (1 + p * 0.7)));
    }
    o[s0 + i] += amp * v * min(1.0, t / 0.002);
  }
}

/// Soft stone click.
Float64List _click() {
  final o = _buf(0.08);
  final nz = _noise(o.length, 0.35).toList();
  for (var i = 0; i < o.length; i++) {
    final t = i / sr;
    o[i] = 0.6 * sin(2 * pi * 880 * t) * exp(-t / 0.01) + 0.5 * nz[i] * exp(-t / 0.005);
  }
  return o;
}

/// Thick lava whoosh: rumbling noise swelling then fading, with a low glide.
Float64List _flow() {
  final o = _buf(0.42);
  final nz = _noise(o.length, 0.04).toList();
  var ph = 0.0;
  for (var i = 0; i < o.length; i++) {
    final t = i / sr;
    final env = sin(pi * min(1.0, t / 0.42));
    ph += 2 * pi * (90 + 50 * t) / sr;
    o[i] = env * (0.9 * nz[i] * 6 + 0.35 * sin(ph));
  }
  return o;
}

Float64List _crystal() {
  final o = _buf(0.9);
  _bell(o, 0, 1567.98, 0.5, 0.18);
  _bell(o, 0.06, 2349.32, 0.35, 0.22);
  return o;
}

/// Sizzle of rock melting: bright crackling noise over a low thump.
Float64List _melt() {
  final o = _buf(0.6);
  final nz = _noise(o.length, 0.6).toList();
  for (var i = 0; i < o.length; i++) {
    final t = i / sr;
    final crackle = rng.nextDouble() < 0.004 ? 1.0 : 0.0;
    o[i] = 0.45 * nz[i] * exp(-t / 0.25) +
        0.6 * crackle * exp(-t / 0.3) +
        0.7 * sin(2 * pi * (70 - 30 * t) * t) * exp(-t / 0.08);
  }
  return o;
}

/// Ice crack then a steam hiss.
Float64List _ice() {
  final o = _buf(0.7);
  final nz = _noise(o.length, 0.9).toList();
  for (var i = 0; i < o.length; i++) {
    final t = i / sr;
    o[i] = 0.8 * nz[i] * exp(-t / 0.012) + 0.25 * nz[i] * sin(pi * min(1, t / 0.7)) * exp(-t / 0.3);
  }
  _bell(o, 0, 2637.02, 0.15, 0.05);
  return o;
}

/// Core activation: rising rumble into a warm major chord.
Float64List _complete() {
  final o = _buf(2.6);
  var ph = 0.0;
  for (var i = 0; i < (0.8 * sr).round(); i++) {
    final t = i / sr;
    ph += 2 * pi * (60 + 120 * t) / sr;
    o[i] += 0.5 * sin(ph) * min(1, t / 0.3) * (t < 0.7 ? 1 : (0.8 - t) * 10);
  }
  const arp = [392.0, 493.88, 587.33, 783.99];
  for (var k = 0; k < arp.length; k++) {
    _bell(o, 0.55 + k * 0.09, arp[k], 0.4, 0.35);
  }
  for (final f in [783.99, 987.77, 1174.66]) {
    _bell(o, 0.95, f, 0.22, 0.7);
  }
  return o;
}

/// Cooling hiss and falling tones.
Float64List _fail() {
  final o = _buf(1.3);
  final nz = _noise(o.length, 0.5).toList();
  for (var i = 0; i < o.length; i++) {
    final t = i / sr;
    o[i] = 0.3 * nz[i] * exp(-t / 0.5);
  }
  _bell(o, 0, 392.0, 0.4, 0.25);
  _bell(o, 0.2, 311.13, 0.4, 0.3);
  _bell(o, 0.4, 233.08, 0.4, 0.45);
  return o;
}

Float64List _pause() {
  final o = _buf(0.35);
  _bell(o, 0, 659.25, 0.4, 0.08);
  _bell(o, 0.08, 493.88, 0.4, 0.1);
  return o;
}

Float64List _resume() {
  final o = _buf(0.35);
  _bell(o, 0, 493.88, 0.4, 0.08);
  _bell(o, 0.08, 659.25, 0.4, 0.1);
  return o;
}

/// Deep cavern ambience in D minor, rendered circularly so the loop is
/// seamless.
Float64List _music() {
  const rate = 22050;
  const bpm = 60.0;
  const beat = 60 / bpm;
  const bars = 8;
  final len = (bars * 4 * beat * rate).round();
  final o = Float64List(len);
  void add(int i, double v) => o[i % len] += v;

  void pad(double start, double dur, List<double> fs, double amp) {
    final s0 = (start * rate).round();
    final n = ((dur + 3) * rate).round();
    for (var i = 0; i < n; i++) {
      final t = i / rate;
      final env = t < 1.8 ? t / 1.8 : (t < dur ? 1.0 : exp(-(t - dur) / 1.2));
      var v = 0.0;
      for (final f in fs) {
        v += sin(2 * pi * f * t) + 0.5 * sin(2 * pi * f * 1.004 * t + 0.7) + 0.12 * sin(2 * pi * f * 3 * t);
      }
      add(s0 + i, amp * env * v / fs.length);
    }
  }

  void drum(double start, double amp) {
    final s0 = (start * rate).round();
    for (var i = 0; i < (0.8 * rate).round(); i++) {
      final t = i / rate;
      add(s0 + i, amp * sin(2 * pi * (55 - 20 * t) * t) * exp(-t / 0.25));
    }
  }

  void pluck(double start, double f, double amp) {
    final s0 = (start * rate).round();
    for (var i = 0; i < (2.5 * rate).round(); i++) {
      final t = i / rate;
      add(s0 + i, amp * (sin(2 * pi * f * t) * exp(-t / 0.8) + 0.3 * sin(2 * pi * f * 2 * t) * exp(-t / 0.2)) * min(1.0, t / 0.005));
    }
  }

  // Dm – B♭ – Gm – A.
  const chords = [
    [146.83, 174.61, 220.0],
    [116.54, 146.83, 174.61],
    [98.0, 116.54, 146.83],
    [110.0, 138.59, 164.81],
  ];
  const melody = [587.33, 698.46, 880.0, 783.99, 659.25, 554.37];
  final r = Random(5);
  for (var bar = 0; bar < bars; bar++) {
    final t0 = bar * 4 * beat;
    pad(t0, 4 * beat, chords[bar % 4], 0.16);
    pad(t0, 4 * beat, [chords[bar % 4][0] / 2], 0.18);
    drum(t0, 0.3);
    drum(t0 + 2.5 * beat, 0.16);
    for (var b = 0; b < 4; b++) {
      if (r.nextDouble() < 0.45) pluck(t0 + b * beat + 0.5, melody[r.nextInt(melody.length)], 0.05);
    }
  }
  return o;
}

void _write(String name, Float64List data, {int rate = sr, double level = 0.9}) {
  var peak = 0.0;
  for (final v in data) {
    peak = max(peak, v.abs());
  }
  final gain = peak > 0 ? level / peak : 1.0;
  final dataLen = data.length * 2;
  final b = ByteData(44 + dataLen);
  void str(int at, String s) {
    for (var i = 0; i < s.length; i++) {
      b.setUint8(at + i, s.codeUnitAt(i));
    }
  }

  str(0, 'RIFF');
  b.setUint32(4, 36 + dataLen, Endian.little);
  str(8, 'WAVEfmt ');
  b.setUint32(16, 16, Endian.little);
  b.setUint16(20, 1, Endian.little);
  b.setUint16(22, 1, Endian.little);
  b.setUint32(24, rate, Endian.little);
  b.setUint32(28, rate * 2, Endian.little);
  b.setUint16(32, 2, Endian.little);
  b.setUint16(34, 16, Endian.little);
  str(36, 'data');
  b.setUint32(40, dataLen, Endian.little);
  for (var i = 0; i < data.length; i++) {
    b.setInt16(44 + i * 2, (data[i] * gain * 32767).round().clamp(-32768, 32767), Endian.little);
  }
  File('assets/audio/$name.wav').writeAsBytesSync(b.buffer.asUint8List());
}
