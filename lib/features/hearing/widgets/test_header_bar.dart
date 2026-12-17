import 'package:flutter/material.dart';
import 'package:ear_care_app/core/audio/stereo_audio_engine.dart';
import 'package:ear_care_app/core/models/clinical_models.dart';
import 'package:ear_care_app/core/theme/app_theme.dart';

class EarSelectorAndStopBar extends StatelessWidget {
  final EarSide activeEar;
  final ValueChanged<EarSide> onEarChanged;
  final bool leftDone;
  final bool rightDone;

  const EarSelectorAndStopBar({
    super.key,
    required this.activeEar,
    required this.onEarChanged,
    this.leftDone = false,
    this.rightDone = false,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 10,
          runSpacing: 10,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _earButton(EarSide.left, AppTheme.leftEarBlue, leftDone),
                _earButton(EarSide.right, AppTheme.rightEarRed, rightDone),
              ],
            ),
            TextButton.icon(
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFFDC2626),
                backgroundColor: const Color(0xFFFEF2F2),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: () => StereoAudioEngine.instance.stop(),
              icon: const Icon(Icons.volume_off_rounded, size: 18),
              label: const Text(
                'Stop Sound',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _earButton(EarSide side, Color color, bool done) {
    final selected = activeEar == side;
    return ChoiceChip(
      avatar: Icon(
        done ? Icons.check_circle_rounded : Icons.hearing_rounded,
        size: 16,
        color: selected ? Colors.white : color,
      ),
      label: Text(side.label),
      selected: selected,
      selectedColor: color,
      backgroundColor: color.withValues(alpha: 0.08),
      side: BorderSide(color: selected ? color : color.withValues(alpha: 0.35)),
      labelStyle: TextStyle(
        color: selected ? Colors.white : AppTheme.navy,
        fontWeight: FontWeight.w700,
        fontSize: 13,
      ),
      onSelected: (_) {
        StereoAudioEngine.instance.stop();
        onEarChanged(side);
      },
    );
  }
}
