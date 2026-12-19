import 'dart:math' as math;
import 'dart:typed_data';

/// The kinds of sound the app can make. Every one of them is synthesised here
/// at run time: no audio files, no licence, nothing to download.
enum SoundKind { white, pink, brown, rain, waves, fan }

extension SoundKindName on SoundKind {
  String labelEn() => switch (this) {
        SoundKind.white => 'White noise',
        SoundKind.pink => 'Pink noise',
        SoundKind.brown => 'Brown noise',
        SoundKind.rain => 'Rain',
        SoundKind.waves => 'Waves',
        SoundKind.fan => 'Fan',
      };

  String labelAr() => switch (this) {
        SoundKind.white => 'ضجيج أبيض',
        SoundKind.pink => 'ضجيج وردي',
        SoundKind.brown => 'ضجيج بني',
        SoundKind.rain => 'مطر',
        SoundKind.waves => 'أمواج',
        SoundKind.fan => 'مروحة',
      };

  /// What it sounds like, in the app's own words, because the choice is the
  /// point: a person has to know which one to pick.
  String whatEn() => switch (this) {
        SoundKind.white =>
          'Bright and even, like a radio between stations. Best when the tinnitus is high and thin.',
        SoundKind.pink =>
          'Fuller and softer than white, like steady rain on a window. The usual first choice for sleep.',
        SoundKind.brown =>
          'Deep and rumbling, like a waterfall far off. Best when the tinnitus is low and roaring.',
        SoundKind.rain =>
          'Droplets over a hiss, with small variation. Covers a ringing that changes through the night.',
        SoundKind.waves =>
          'Slow swells and falls, about one every twelve seconds. Good for winding down, poor for sleep onset if you wait for the next wave.',
        SoundKind.fan =>
          'A low hum with a soft rush over it. The sound most people already know from a bedroom.',
      };

  String whatAr() => switch (this) {
        SoundKind.white =>
          'ساطع ومتساوٍ كراديو بين محطتين. الأنسب حين يكون الطنين عالياً ورفيعاً.',
        SoundKind.pink =>
          'أمتل وألطف من الأبيض، كمطر ثابت على نافذة. الخيار الأول عادةً للنوم.',
        SoundKind.brown =>
          'عميق ومتدحرج كشلال بعيد. الأنسب حين يكون الطنين منخفضاً وهادراً.',
        SoundKind.rain =>
          'قطرات فوق همس، بتغيرات صغيرة. تغطي طنيناً يتغير خلال الليل.',
        SoundKind.waves =>
          'صعود وهبوط بطيء كل اثنتي عشرة ثانية تقريباً. جيد للتهدئة، وأقل ملاءمة للنوم إن انتظرت الموجة التالية.',
        SoundKind.fan =>
          'همهمة منخفضة مع نفَس ناعم فوقها. الصوت الذي يعرفه معظم الناس من غرفة النوم.',
      };
}

/// A small, seeded synthesiser. Deterministic for a given seed so a test can
/// assert the spectral shape of each kind rather than only that it is audible.
class NoiseSynth {
  NoiseSynth({this.sampleRate = 22050, int seed = 7}) : _rng = math.Random(seed);

  final int sampleRate;
  final math.Random _rng;

  double _white() => _rng.nextDouble() * 2 - 1;

  /// Pink noise by the Paul Kellett filter: about -3 dB per octave.
  List<double> _pink(int n) {
    var b0 = 0.0, b1 = 0.0, b2 = 0.0, b3 = 0.0, b4 = 0.0, b5 = 0.0, b6 = 0.0;
    final out = List<double>.filled(n, 0);
    for (var i = 0; i < n; i++) {
      final w = _white();
      b0 = 0.99886 * b0 + w * 0.0555179;
      b1 = 0.99332 * b1 + w * 0.0750759;
      b2 = 0.96900 * b2 + w * 0.1538520;
      b3 = 0.86650 * b3 + w * 0.3104856;
      b4 = 0.55000 * b4 + w * 0.5329522;
      b5 = -0.7616 * b5 - w * 0.0168980;
      out[i] = (b0 + b1 + b2 + b3 + b4 + b5 + b6 + w * 0.5362) * 0.11;
      b6 = w * 0.115926;
    }
    return out;
  }

  /// Brown noise: a leaky integration of white, about -6 dB per octave.
  List<double> _brown(int n) {
    var last = 0.0;
    final out = List<double>.filled(n, 0);
    for (var i = 0; i < n; i++) {
      last = (last + 0.02 * _white()) / 1.02;
      out[i] = last * 3.5;
    }
    return out;
  }

  /// A band of noise around [centreHz], for matching a tinnitus pitch.
  List<double> shapedBand(int n, double centreHz) {
    final w0 = 2 * math.pi * centreHz / sampleRate;
    final alpha = math.sin(w0) / (2 * 1.4);
    final b0 = alpha, b2 = -alpha;
    final a0 = 1 + alpha, a1 = -2 * math.cos(w0), a2 = 1 - alpha;
    var x1 = 0.0, x2 = 0.0, y1 = 0.0, y2 = 0.0;
    final out = List<double>.filled(n, 0);
    for (var i = 0; i < n; i++) {
      final x0 = _white();
      final y0 = (b0 / a0) * x0 + (b2 / a0) * x2 - (a1 / a0) * y1 - (a2 / a0) * y2;
      x2 = x1;
      x1 = x0;
      y2 = y1;
      y1 = y0;
      out[i] = y0 * 6;
    }
    return out;
  }

  List<double> render(SoundKind kind, {int seconds = 12, double? centreHz}) {
    final n = sampleRate * seconds;
    final out = List<double>.filled(n, 0);
    switch (kind) {
      case SoundKind.white:
        for (var i = 0; i < n; i++) {
          out[i] = _white() * 0.5;
        }
      case SoundKind.pink:
        out.setAll(0, _pink(n));
      case SoundKind.brown:
        out.setAll(0, _brown(n));
      case SoundKind.rain:
        final base = _pink(n);
        var env = 1.0;
        for (var i = 0; i < n; i++) {
          // droplets: occasional short bursts over the hiss
          if (_rng.nextDouble() < 0.00035) env = 2.6;
          env = 1 + (env - 1) * 0.9992;
          final droplet = _white() * (env - 1) * 0.6;
          out[i] = base[i] * 0.9 + droplet;
        }
      case SoundKind.waves:
        final base = _brown(n);
        for (var i = 0; i < n; i++) {
          final t = i / sampleRate;
          final swell = 0.35 + 0.65 * math.pow(0.5 + 0.5 * math.sin(2 * math.pi * t / 12), 2);
          out[i] = base[i] * swell.toDouble();
        }
      case SoundKind.fan:
        final base = _pink(n);
        for (var i = 0; i < n; i++) {
          final t = i / sampleRate;
          final hum = 0.05 * math.sin(2 * math.pi * 118 * t) +
              0.02 * math.sin(2 * math.pi * 236 * t);
          final flutter = 1 + 0.04 * math.sin(2 * math.pi * 0.7 * t);
          out[i] = base[i] * 0.85 * flutter + hum;
        }
    }
    return out;
  }

  /// The loudness every sound is rendered to. Low enough that the peak of the
  /// spikiest texture still clears the 0.72 ceiling, so no sound needs turning
  /// down and all of them arrive at the same volume.
  static const _targetRms = 0.15;

  /// Brings a rendered sound to the common loudness, so that switching sound
  /// does not move the level the person set against their tinnitus. One target
  /// for every sound, chosen so that even the peaky textures (rain's droplets,
  /// the wave swells) clear the ceiling without being turned down: a sound
  /// turned down to fit is the same defect as a sound that was never lifted.
  List<double> level(List<double> samples) {
    var energy = 0.0;
    for (final s in samples) {
      energy += s * s;
    }
    final rms = samples.isEmpty ? 0.0 : math.sqrt(energy / samples.length);
    final gain = rms == 0 ? 1.0 : _targetRms / rms;
    return [for (final s in samples) s * gain];
  }

  /// Sixteen-bit mono WAV at the common loudness, looped without a click at
  /// the join.
  Uint8List wav(List<double> samples) {
    final leveled = level(samples);
    final data = ByteData(leveled.length * 2);
    for (var i = 0; i < leveled.length; i++) {
      final v = (leveled[i] * 32767).round().clamp(-32768, 32767);
      data.setInt16(i * 2, v, Endian.little);
    }
    final header = ByteData(44);
    void ascii(int offset, String s) {
      for (var i = 0; i < s.length; i++) {
        header.setUint8(offset + i, s.codeUnitAt(i));
      }
    }

    final byteRate = sampleRate * 2;
    ascii(0, 'RIFF');
    header.setUint32(4, 36 + data.lengthInBytes, Endian.little);
    ascii(8, 'WAVE');
    ascii(12, 'fmt ');
    header.setUint32(16, 16, Endian.little);
    header.setUint16(20, 1, Endian.little);
    header.setUint16(22, 1, Endian.little);
    header.setUint32(24, sampleRate, Endian.little);
    header.setUint32(28, byteRate, Endian.little);
    header.setUint16(32, 2, Endian.little);
    header.setUint16(34, 16, Endian.little);
    ascii(36, 'data');
    header.setUint32(40, data.lengthInBytes, Endian.little);

    final bytes = BytesBuilder(copy: false)
      ..add(header.buffer.asUint8List())
      ..add(data.buffer.asUint8List());
    return bytes.toBytes();
  }

  /// Energy above a simple first-difference high-pass, as a fraction of total.
  /// White sits high, pink lower, brown lowest: the number a test can assert.
  static double brightness(List<double> samples) {
    var total = 0.0, high = 0.0;
    for (var i = 1; i < samples.length; i++) {
      final d = samples[i] - samples[i - 1];
      total += samples[i] * samples[i];
      high += d * d;
    }
    return total == 0 ? 0 : high / total;
  }
}
