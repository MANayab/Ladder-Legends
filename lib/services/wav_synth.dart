import 'dart:math' as math;
import 'dart:typed_data';

/// Generates tiny WAV sound effects in code, so the app needs no audio files.
class WavSynth {
  WavSynth._();

  static const int sampleRate = 22050;

  /// Encodes mono samples (-1..1) as a 16-bit PCM WAV file.
  static Uint8List encode(List<double> samples) {
    final n = samples.length;
    final data = ByteData(44 + n * 2);
    void tag(int offset, String text) {
      for (var i = 0; i < text.length; i++) {
        data.setUint8(offset + i, text.codeUnitAt(i));
      }
    }

    tag(0, 'RIFF');
    data.setUint32(4, 36 + n * 2, Endian.little);
    tag(8, 'WAVE');
    tag(12, 'fmt ');
    data.setUint32(16, 16, Endian.little);
    data.setUint16(20, 1, Endian.little);
    data.setUint16(22, 1, Endian.little);
    data.setUint32(24, sampleRate, Endian.little);
    data.setUint32(28, sampleRate * 2, Endian.little);
    data.setUint16(32, 2, Endian.little);
    data.setUint16(34, 16, Endian.little);
    tag(36, 'data');
    data.setUint32(40, n * 2, Endian.little);
    for (var i = 0; i < n; i++) {
      final v = math.max(-1.0, math.min(1.0, samples[i]));
      data.setInt16(44 + i * 2, (v * 32767).round(), Endian.little);
    }
    return data.buffer.asUint8List();
  }

  static List<double> tone({
    required double freq,
    double? freqEnd,
    required int ms,
    double volume = 0.5,
    double vibrato = 0,
    double harmonics = 0.25,
  }) {
    final n = sampleRate * ms ~/ 1000;
    final out = List<double>.filled(n, 0);
    var phase = 0.0;
    for (var i = 0; i < n; i++) {
      final t = i / n;
      var f = freq + ((freqEnd ?? freq) - freq) * t;
      if (vibrato > 0) {
        f *= 1 + vibrato * math.sin(2 * math.pi * 7 * i / sampleRate);
      }
      phase += 2 * math.pi * f / sampleRate;
      final attack = math.min(1.0, i / (sampleRate * 0.006));
      final release = math.min(1.0, (n - i) / (sampleRate * 0.03));
      final env = attack * release * (1 - 0.45 * t);
      out[i] = (math.sin(phase) + harmonics * math.sin(2 * phase)) * env * volume / (1 + harmonics);
    }
    return out;
  }

  static List<double> silence(int ms) => List<double>.filled(sampleRate * ms ~/ 1000, 0);

  static List<double> concat(List<List<double>> parts) => [for (final p in parts) ...p];

  static Uint8List dice() {
    final rng = math.Random(7);
    final parts = <List<double>>[];
    for (var k = 0; k < 7; k++) {
      final n = sampleRate * 28 ~/ 1000;
      final click = List<double>.filled(n, 0);
      for (var i = 0; i < n; i++) {
        final env = math.exp(-i / (n * 0.22));
        click[i] = (rng.nextDouble() * 2 - 1) * env * 0.5 +
            math.sin(2 * math.pi * (180 + k * 25) * i / sampleRate) * env * 0.3;
      }
      parts.add(click);
      parts.add(silence(35 + k * 9));
    }
    return encode(concat(parts));
  }

  /// Original synthesized soft wooden/plastic bounce. No external sample.
  static Uint8List diceBounce() => encode(concat([
        tone(freq: 155, freqEnd: 95, ms: 55, volume: 0.28, harmonics: 0.45),
        tone(freq: 82, freqEnd: 62, ms: 45, volume: 0.12, harmonics: 0.2),
      ]));

  /// Short, warm settle cue synthesized from two quiet tones.
  static Uint8List diceSettle() => encode(concat([
        tone(freq: 392, freqEnd: 330, ms: 80, volume: 0.22, harmonics: 0.1),
        silence(18),
        tone(freq: 494, ms: 95, volume: 0.20, harmonics: 0.1),
      ]));

  static Uint8List hop() => encode(tone(freq: 420, freqEnd: 640, ms: 90, volume: 0.45));

  static Uint8List snake() => encode(tone(freq: 640, freqEnd: 130, ms: 650, volume: 0.5, vibrato: 0.05));

  static Uint8List ladder() => encode(concat([
        for (final f in const [392.0, 494.0, 587.0, 784.0]) tone(freq: f, ms: 95, volume: 0.45),
      ]));

  static Uint8List win() => encode(concat([
        tone(freq: 523, ms: 140, volume: 0.5),
        tone(freq: 659, ms: 140, volume: 0.5),
        tone(freq: 784, ms: 140, volume: 0.5),
        tone(freq: 1047, ms: 520, volume: 0.5, vibrato: 0.01),
      ]));

  /// A calm looping pentatonic tune (about 6 seconds).
  static Uint8List music() {
    const scale = [262.0, 294.0, 330.0, 392.0, 440.0, 523.0];
    const pattern = [0, 2, 4, 2, 3, 1, 2, 0, 1, 3, 5, 3, 4, 2, 3, 1];
    final parts = <List<double>>[];
    for (final i in pattern) {
      parts.add(tone(freq: scale[i], ms: 320, volume: 0.28, harmonics: 0.1));
      parts.add(silence(40));
    }
    return encode(concat(parts));
  }
}
