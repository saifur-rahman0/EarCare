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
    final activeColor =
        activeEar == EarSide.left ? AppTheme.leftEarBlue : AppTheme.rightEarRed;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: activeColor.withValues(alpha: 0.45),
          width: 1.4,
        ),
        boxShadow: [
          BoxShadow(
            color: activeColor.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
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
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _earButton(EarSide.left, AppTheme.leftEarBlue, leftDone),
                const Icon(
                  Icons.arrow_forward_rounded,
                  size: 16,
                  color: AppTheme.textMuted,
                ),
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
        if (activeEar == side) return;
        StereoAudioEngine.instance.stop();
        onEarChanged(side);
      },
    );
  }
}

/// Smooth directional slide + fade transition when switching between Left (OS) and Right (OD) ears.
class AnimatedEarWorkspace extends StatelessWidget {
  final EarSide activeEar;
  final Widget child;

  const AnimatedEarWorkspace({
    super.key,
    required this.activeEar,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 340),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (widget, animation) {
        final isIncoming = widget.key == ValueKey<EarSide>(activeEar);
        final sign = activeEar == EarSide.right ? 1.0 : -1.0;
        final beginOffset = isIncoming
            ? Offset(0.05 * sign, 0)
            : Offset(-0.05 * sign, 0);
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: beginOffset,
              end: Offset.zero,
            ).animate(animation),
            child: widget,
          ),
        );
      },
      child: KeyedSubtree(
        key: ValueKey<EarSide>(activeEar),
        child: child,
      ),
    );
  }
}

/// Color-coded clinical result badge used inside hearing tests, the hub, and clinical report tables.
class ClinicalResultBadge extends StatelessWidget {
  final String text;
  final Color color;
  final IconData? icon;
  final Color? earDotColor;
  final bool compact;

  const ClinicalResultBadge({
    super.key,
    required this.text,
    required this.color,
    this.icon,
    this.earDotColor,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 4 : 6,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.42)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (earDotColor != null) ...[
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: earDotColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
          ],
          if (icon != null) ...[
            Icon(icon, size: compact ? 13 : 15, color: color),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w800,
                fontSize: compact ? 11.5 : 12.5,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
