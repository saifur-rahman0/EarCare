import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';

class SoundPhysicsCard extends StatefulWidget {
  final double frequencyHz;
  final double levelDb;
  final ValueChanged<double> onFrequencyChanged;
  final ValueChanged<double> onLevelChanged;

  const SoundPhysicsCard({
    super.key,
    required this.frequencyHz,
    required this.levelDb,
    required this.onFrequencyChanged,
    required this.onLevelChanged,
  });

  @override
  State<SoundPhysicsCard> createState() => _SoundPhysicsCardState();
}

class _SoundPhysicsCardState extends State<SoundPhysicsCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _waveCtrl;

  @override
  void initState() {
    super.initState();
    _waveCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
  }

  @override
  void dispose() {
    _waveCtrl.dispose();
    super.dispose();
  }

  String _pitchCategory(double hz) {
    if (hz < 500) return 'Low Frequency (Bass / Vowel Energy)';
    if (hz <= 4000) return 'Speech-Critical Midband (PTA Core)';
    if (hz <= 8000) return 'High Frequency (Consonant Clarity)';
    return 'Extended High Frequency (Cochlear Basal Turn)';
  }

  String _loudnessCategory(double db) {
    if (db <= 20) return 'Threshold / Whisper Range (Normal Hearing)';
    if (db <= 45) return 'Quiet Conversation Range (Mild Loss Boundary)';
    if (db <= 65) return 'Normal Conversational Speech (~60–65 dB SPL)';
    return 'Elevated / Loud Level (Safe Cap <= 85 dB)';
  }

  @override
  Widget build(BuildContext context) {
    final logVal = math.log(widget.frequencyHz.clamp(125, 16000)) / math.ln2;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.graphic_eq_rounded, color: AppTheme.teal, size: 22),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Acoustics Science: Frequency (Hz) & Intensity (dB HL)',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.navy,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              height: 76,
              width: double.infinity,
              decoration: BoxDecoration(
                color: const Color(0xFFF0F9FF),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFBAE6FD)),
              ),
              child: AnimatedBuilder(
                animation: _waveCtrl,
                builder: (context, _) {
                  return CustomPaint(
                    painter: _SineWavePainter(
                      phase: _waveCtrl.value * 2 * math.pi,
                      freqHz: widget.frequencyHz,
                      levelDb: widget.levelDb,
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: 8,
                runSpacing: 2,
                children: [
                  Text(
                    'Pitch / Frequency: ${widget.frequencyHz.round()} Hz',
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                  Text(
                    _pitchCategory(widget.frequencyHz),
                    style: const TextStyle(fontSize: 11.5, color: AppTheme.teal, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
            Slider(
              value: logVal.clamp(math.log(125) / math.ln2, math.log(16000) / math.ln2),
              min: math.log(125) / math.ln2,
              max: math.log(16000) / math.ln2,
              activeColor: AppTheme.teal,
              onChanged: (v) {
                final hz = math.pow(2, v).toDouble();
                widget.onFrequencyChanged(hz);
              },
            ),
            SizedBox(
              width: double.infinity,
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: 8,
                runSpacing: 2,
                children: [
                  Text(
                    'Loudness / Level: ${widget.levelDb.round()} dB HL',
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                  Text(
                    _loudnessCategory(widget.levelDb),
                    style: const TextStyle(fontSize: 11.5, color: AppTheme.textMuted),
                  ),
                ],
              ),
            ),
            Slider(
              value: widget.levelDb.clamp(10, 80),
              min: 10,
              max: 80,
              divisions: 14,
              activeColor: AppTheme.navy,
              onChanged: widget.onLevelChanged,
            ),
          ],
        ),
      ),
    );
  }
}

class _SineWavePainter extends CustomPainter {
  final double phase;
  final double freqHz;
  final double levelDb;

  _SineWavePainter({
    required this.phase,
    required this.freqHz,
    required this.levelDb,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final midY = size.height / 2;
    final cycles = (math.log(freqHz.clamp(125, 16000) / 125) / math.ln2) * 3.2 + 2.0;
    final amp = (levelDb / 80.0).clamp(0.12, 1.0) * (size.height * 0.38);

    // Zero baseline
    canvas.drawLine(
      Offset(0, midY),
      Offset(size.width, midY),
      Paint()..color = const Color(0xFF94A3B8).withValues(alpha: 0.4),
    );

    final path = Path();
    for (double x = 0; x <= size.width; x += 2) {
      final t = x / size.width;
      final y = midY + math.sin(t * cycles * 2 * math.pi - phase * 2) * amp;
      if (x == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = AppTheme.teal
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _SineWavePainter oldDelegate) {
    return oldDelegate.phase != phase ||
        oldDelegate.freqHz != freqHz ||
        oldDelegate.levelDb != levelDb;
  }
}
