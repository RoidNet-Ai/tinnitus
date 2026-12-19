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

  test('the pitch band moves with the slider', () {
    final low = NoiseSynth.brightness(synth.shapedBand(synth.sampleRate * 2, 800));
    final high = NoiseSynth.brightness(synth.shapedBand(synth.sampleRate * 2, 6000));
    expect(high, greaterThan(low), reason: 'a 6 kHz band must be brighter than an 800 Hz band');
  });
}
