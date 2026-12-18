import 'package:material_ui/material_ui.dart';

import '../../core/state/app_state.dart';

/// Loudness against distress, two lines over the last two weeks. The point of
/// the screen is that they are not the same number. Only this app has it.
class SignatureSection extends StatelessWidget {
  const SignatureSection({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final lang = state.lang;
    final entries = state.displayEntries.take(14).toList().reversed.toList();
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          lang == 'ar' ? 'الشدة مقابل الضيق' : 'Loudness against distress',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 4),
        Text(
          lang == 'ar'
              ? 'خطان منفصلان: الصوت قد يكون عالياً والضيق منخفضاً، وهذا هو الهدف.'
              : 'Two separate lines: a loud quiet day is the goal, not a contradiction.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 120,
          width: double.infinity,
          child: entries.length < 2
              ? Center(
                  child: Text(
                    lang == 'ar'
                        ? 'سجّل يومين على الأقل ليظهر الخط.'
                        : 'Log two days to see the lines.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                )
              : CustomPaint(
                  painter: _TwoLinePainter(
                    loud: entries
                        .map((e) => ((e.values['loudness'] as num?)?.toDouble() ?? 0) / 10)
                        .toList(),
                    distress: entries
                        .map((e) => ((e.values['distress'] as num?)?.toDouble() ?? 0) / 10)
                        .toList(),
                    loudColor: scheme.primary,
                    distressColor: scheme.error,
                  ),
                ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            _Legend(color: scheme.primary, label: lang == 'ar' ? 'الشدة' : 'Loudness'),
            const SizedBox(width: 16),
            _Legend(color: scheme.error, label: lang == 'ar' ? 'الضيق' : 'Distress'),
          ],
        ),
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(width: 10, height: 10, color: color),
        const SizedBox(width: 6),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

class _TwoLinePainter extends CustomPainter {
  _TwoLinePainter({
    required this.loud,
    required this.distress,
    required this.loudColor,
    required this.distressColor,
  });

  final List<double> loud;
  final List<double> distress;
  final Color loudColor;
  final Color distressColor;

  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()
      ..color = const Color(0xFFE3E6EA)
      ..strokeWidth = 1;
    for (var i = 0; i <= 4; i++) {
      final y = size.height * i / 4;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    void line(List<double> values, Color color) {
      final paint = Paint()
        ..color = color
        ..strokeWidth = 2.5
        ..style = PaintingStyle.stroke;
      final path = Path();
      for (var i = 0; i < values.length; i++) {
        final x = values.length == 1 ? 0.0 : size.width * i / (values.length - 1);
        final y = size.height * (1 - values[i].clamp(0.0, 1.0));
        if (i == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      canvas.drawPath(path, paint);
    }

    line(loud, loudColor);
    line(distress, distressColor);
  }

  @override
  bool shouldRepaint(_TwoLinePainter oldDelegate) =>
      oldDelegate.loud != loud || oldDelegate.distress != distress;
}
