import 'package:flutter_test/flutter_test.dart';
import 'package:tinnitus/features/sound/noise.dart';

void main() {
  final synth = NoiseSynth();

  test('every sound renders audible samples and a valid wav', () {
    for (final kind in SoundKind.values) {
      final samples = synth.render(kind, seconds: 2);
      expect(samples.length, synth.sampleRate * 2);
      var peak = 0.0;
      for (final s in samples) {
        if (s.abs() > peak) peak = s.abs();
      }
      expect(peak, greaterThan(0.05), reason: '${kind.name} is silent');
      final wav = synth.wav(samples);
      expect(String.fromCharCodes(wav.sublist(0, 4)), 'RIFF');
      expect(String.fromCharCodes(wav.sublist(8, 12)), 'WAVE');
      expect(wav.length, 44 + samples.length * 2);
      expect(peak.isFinite, isTrue);
    }
  });

  test('the three noises have the spectral shape they are named for', () {
    // A first-difference high-pass stands in for a spectrum: white keeps most
    // of its energy up high, pink less, brown least. If the filter broke, this
    // ordering would fail even though every file would still play.
    final white = NoiseSynth.brightness(synth.render(SoundKind.white, seconds: 2));
    final pink = NoiseSynth.brightness(synth.render(SoundKind.pink, seconds: 2));
    final brown = NoiseSynth.brightness(synth.render(SoundKind.brown, seconds: 2));
    expect(white, greaterThan(pink), reason: 'white should be brighter than pink');
    expect(pink, greaterThan(brown), reason: 'pink should be brighter than brown');
  });

  test('every sound arrives at the same loudness', () {
    // The person sets the volume just below their tinnitus. If switching sound
    // changes the level, that setting is lost, so loudness is measured here
    // rather than trusted: peaky textures must be lifted to the same RMS, not
    // turned down to fit under the ceiling.
    double rms(List<double> samples) {
      var energy = 0.0;
      for (final s in samples) {
        energy += s * s;
      }
      return (energy / samples.length).abs();
    }

    final levels = {
      for (final kind in SoundKind.values)
        kind.name: rms(synth.level(synth.render(kind, seconds: 3))),
    };
    final lowest = levels.values.reduce((a, b) => a < b ? a : b);
    final highest = levels.values.reduce((a, b) => a > b ? a : b);
    expect(highest / lowest, lessThan(1.25),
        reason: 'sounds differ in level by more than 1 dB: $levels');
    for (final kind in SoundKind.values) {
      final samples = synth.level(synth.render(kind, seconds: 3));
      var peak = 0.0;
      for (final s in samples) {
        if (s.abs() > peak) peak = s.abs();
      }
      expect(peak, lessThan(0.98), reason: '${kind.name} clips');
    }
  });

  test('the pitch band moves with the slider', () {
    final low = NoiseSynth.brightness(synth.shapedBand(synth.sampleRate * 2, 800));
    final high = NoiseSynth.brightness(synth.shapedBand(synth.sampleRate * 2, 6000));
    expect(high, greaterThan(low), reason: 'a 6 kHz band must be brighter than an 800 Hz band');
  });
}
