import 'dart:async';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/digits.dart';
import '../../core/state/app_state.dart';
import 'noise.dart';

/// The sound screen: pick a sound, set it just below the tinnitus, set a timer.
/// Everything is synthesised on the phone, so it works with no connection and
/// there is nothing to license.
class SoundPage extends StatefulWidget {
  const SoundPage({super.key, required this.state});

  final AppState state;

  @override
  State<SoundPage> createState() => _SoundPageState();
}

class _SoundPageState extends State<SoundPage> {
  final AudioPlayer _player = AudioPlayer();
  final NoiseSynth _synth = NoiseSynth();

  SoundKind _kind = SoundKind.pink;
  bool _playing = false;
  bool _shaped = false;
  double _pitch = 3000;
  double _volume = 0.35;
  int _minutes = 30;
  Timer? _timer;
  int _remaining = 0;
  Uint8List? _cached;
  String _cacheKey = '';

  @override
  void initState() {
    super.initState();
    _player.setReleaseMode(ReleaseMode.loop);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _player.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    final key = '${_kind.name}-${_shaped ? _pitch.round() : 0}';
    if (_cacheKey != key || _cached == null) {
      final samples = _shaped
          ? _synth.shapedBand(_synth.sampleRate * 12, _pitch)
          : _synth.render(_kind);
      _cached = _synth.wav(samples);
      _cacheKey = key;
    }
    await _player.setVolume(_volume);
    await _player.play(BytesSource(_cached!));
    setState(() {
      _playing = true;
      _remaining = _minutes * 60;
    });
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() => _remaining -= 1);
      if (_remaining <= 0) {
        _stop();
      }
    });
  }

  Future<void> _stop() async {
    _timer?.cancel();
    await _player.stop();
    if (mounted) {
      setState(() {
        _playing = false;
        _remaining = 0;
      });
    }
  }

  String _clock(int seconds) {
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return lat('$m:$s');
  }

  @override
  Widget build(BuildContext context) {
    final lang = widget.state.lang;
    final scheme = Theme.of(context).colorScheme;
    final ar = lang == 'ar';

    return Scaffold(
      appBar: AppBar(title: Text(ar ? 'أصوات' : 'Sounds')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          Card(
            color: scheme.secondaryContainer.withValues(alpha: 0.45),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    ar
                        ? 'اضبط الصوت أقل من الطنين قليلاً، لا أعلى منه.'
                        : 'Set the sound just below the tinnitus, never above it.',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    ar
                        ? 'إن غطّى الصوت الطنين تماماً سيعود أعلى عند إيقافه. الهدف أن يبقى شيء يسير مسموعاً.'
                        : 'If the sound hides the tinnitus completely, it comes back louder when it stops. Leave it faintly audible.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Icon(Icons.volume_down, color: scheme.onSurfaceVariant),
                      Expanded(
                        child: Slider(
                          value: _volume,
                          onChanged: (v) async {
                            setState(() => _volume = v);
                            if (_playing) await _player.setVolume(v);
                          },
                        ),
                      ),
                      Icon(Icons.volume_up, color: scheme.onSurfaceVariant),
                    ],
                  ),
                  FilledButton.icon(
                    onPressed: _playing ? _stop : _start,
                    icon: Icon(_playing ? Icons.stop : Icons.play_arrow),
                    label: Text(
                      _playing
                          ? (ar ? 'إيقاف' : 'Stop')
                          : (ar ? 'تشغيل' : 'Play'),
                    ),
                  ),
                  if (_playing)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        ar
                            ? 'يتوقف بعد ${_clock(_remaining)}'
                            : 'Stops in ${_clock(_remaining)}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(ar ? 'اختر الصوت' : 'Choose a sound',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 6),
          for (final kind in SoundKind.values)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: Icon(
                  _kind == kind ? Icons.check_circle : Icons.circle_outlined,
                  color: _kind == kind ? scheme.primary : scheme.outlineVariant,
                ),
                title: Text(ar ? kind.labelAr() : kind.labelEn(),
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text(ar ? kind.whatAr() : kind.whatEn()),
                onTap: () async {
                  final wasPlaying = _playing;
                  if (wasPlaying) await _stop();
                  setState(() {
                    _kind = kind;
                    _shaped = false;
                  });
                  if (wasPlaying) await _start();
                },
              ),
            ),
          const SizedBox(height: 4),
          Text(ar ? 'طابق نغمة طنينك' : 'Match your tinnitus pitch',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(
            ar
                ? 'حرّك المؤشر حتى يقترب النطاق من نغمة طنينك، ثم شغّله. استخدمه إن كان الطنين رفيعاً وثابتاً.'
                : 'Move the slider until the band sits near your tinnitus tone, then play it. Use this when the tinnitus is thin and steady.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          Row(
            children: [
              Text(lat('${_pitch.round()} Hz')),
              Expanded(
                child: Slider(
                  value: _pitch,
                  min: 500,
                  max: 8000,
                  onChanged: (v) => setState(() {
                    _pitch = v;
                    _shaped = true;
                  }),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(ar ? 'المؤقت' : 'Timer',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            children: [
              for (final minutes in [15, 30, 60])
                ChoiceChip(
                  label: Text('${lat(minutes)} ${ar ? 'دقيقة' : 'min'}'),
                  selected: _minutes == minutes,
                  onSelected: (_) => setState(() => _minutes = minutes),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.volume_down,
                  size: 18, color: Theme.of(context).colorScheme.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  ar
                      ? 'اجعله هادئًا بما يكفي لسماع جرس إنذار الغرفة، ودع المؤقت يوقفه. الساعات الطويلة بصوت عالٍ قد تُضر بالسمع.'
                      : 'Keep it quiet enough to hear a smoke alarm, and let the timer stop it. Hours at a loud level can damage hearing.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
