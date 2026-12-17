import 'package:flutter/material.dart';
import 'package:ear_care_app/core/audio/stereo_audio_engine.dart';
import 'package:ear_care_app/core/models/clinical_models.dart';
import 'package:ear_care_app/core/services/session_scope.dart';
import 'package:ear_care_app/core/theme/app_theme.dart';
import 'package:ear_care_app/features/hearing/hearing_test_router.dart';
import 'package:ear_care_app/features/hearing/widgets/test_header_bar.dart';
import 'package:ear_care_app/features/report/report_screen.dart';

/// Unified footer progression card for all 7 hearing tests:
/// 1) Shows color-coded Left (OS) and Right (OD) outcomes side-by-side.
/// 2) Guides the transition from Left Ear -> Right Ear cleanly.
/// 3) Launches the next hearing test (or final Audiogram & PDF Report) once finished.
class TestProgressionCard extends StatelessWidget {
  final HearingTestType testType;
  final EarSide activeEar;
  final ValueChanged<EarSide> onSwitchEar;

  const TestProgressionCard({
    super.key,
    required this.testType,
    required this.activeEar,
    required this.onSwitchEar,
  });

  @override
  Widget build(BuildContext context) {
    final session = SessionScope.of(context);
    final leftDone = HearingTestRouter.isEarComplete(session.leftHearing, testType);
    final rightDone = HearingTestRouter.isEarComplete(session.rightHearing, testType);
    final leftSummary = HearingTestRouter.earResultSummary(session.leftHearing, testType);
    final rightSummary = HearingTestRouter.earResultSummary(session.rightHearing, testType);
    final leftResultColor = HearingTestRouter.earResultColor(session.leftHearing, testType);
    final rightResultColor = HearingTestRouter.earResultColor(session.rightHearing, testType);

    final bothDone = leftDone && rightDone;
    final activeDone = activeEar == EarSide.left ? leftDone : rightDone;
    final otherEar = activeEar == EarSide.left ? EarSide.right : EarSide.left;
    final otherDone = activeEar == EarSide.left ? rightDone : leftDone;
    final readyForOtherEar = activeDone && !otherDone;

    final nextTest = HearingTestRouter.nextTestAfter(testType);
    final otherColor =
        otherEar == EarSide.left ? AppTheme.leftEarBlue : AppTheme.rightEarRed;

    final Color borderColor;
    final Color cardBg;
    if (bothDone) {
      borderColor = AppTheme.resultNormal.withValues(alpha: 0.45);
      cardBg = const Color(0xFFF0FDF4);
    } else if (readyForOtherEar) {
      borderColor = otherColor.withValues(alpha: 0.5);
      cardBg = otherEar == EarSide.right
          ? const Color(0xFFFFF5F5)
          : const Color(0xFFEFF6FF);
    } else {
      borderColor = AppTheme.cardBorder;
      cardBg = Colors.white;
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor, width: (bothDone || readyForOtherEar) ? 1.5 : 1.0),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Row 1: Ear-by-ear color-coded status pills
            Row(
              children: [
                Icon(
                  bothDone
                      ? Icons.task_alt_rounded
                      : (readyForOtherEar
                          ? Icons.swap_horiz_rounded
                          : Icons.track_changes_rounded),
                  size: 19,
                  color: bothDone
                      ? AppTheme.resultNormal
                      : (readyForOtherEar ? otherColor : AppTheme.navy),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    bothDone
                        ? 'Both Ears Complete — Ready for Next Test'
                        : readyForOtherEar
                            ? '${activeEar.label} Complete — Switch to ${otherEar.label}'
                            : 'Binaural Progress (${leftDone || rightDone ? "1/2" : "0/2"} Ears Done)',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                      color: AppTheme.navy,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ClinicalResultBadge(
                  text: 'Left (OS): $leftSummary',
                  color: leftResultColor,
                  earDotColor: AppTheme.leftEarBlue,
                  icon: leftDone ? Icons.check_circle_rounded : Icons.schedule_rounded,
                ),
                ClinicalResultBadge(
                  text: 'Right (OD): $rightSummary',
                  color: rightResultColor,
                  earDotColor: AppTheme.rightEarRed,
                  icon: rightDone ? Icons.check_circle_rounded : Icons.schedule_rounded,
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Row 2: Smooth Animated Transition Action
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 240),
              child: bothDone
                  ? _buildBothDoneActions(context, nextTest)
                  : readyForOtherEar
                      ? _buildSwitchEarAction(otherEar, otherColor)
                      : _buildInProgressActions(context, otherEar, nextTest),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSwitchEarAction(EarSide targetEar, Color targetColor) {
    return Column(
      key: ValueKey('switch_${targetEar.shortCode}'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 48,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(backgroundColor: targetColor),
            onPressed: () {
              StereoAudioEngine.instance.stop();
              onSwitchEar(targetEar);
            },
            icon: const Icon(Icons.arrow_forward_rounded),
            label: Text('Continue to ${targetEar.label}'),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Audio channel will shift cleanly to ${targetEar.label} only.',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
        ),
      ],
    );
  }

  Widget _buildBothDoneActions(BuildContext context, HearingTestType? nextTest) {
    return Column(
      key: const ValueKey('both_done'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 48,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: nextTest != null ? AppTheme.teal : AppTheme.navy,
            ),
            onPressed: () => _goNext(context, nextTest),
            icon: Icon(
              nextTest != null ? Icons.arrow_forward_rounded : Icons.assessment_rounded,
            ),
            label: Text(
              nextTest != null
                  ? 'Next Test: ${nextTest.title}'
                  : 'Open L/R Audiograms & PDF Report',
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 42,
                child: OutlinedButton.icon(
                  onPressed: () {
                    StereoAudioEngine.instance.stop();
                    Navigator.push(
                      context,
                      HearingTestRouter.buildTransitionRoute(const ReportScreen()),
                    );
                  },
                  icon: const Icon(Icons.picture_as_pdf_rounded, size: 16),
                  label: const Text('View Report'),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: SizedBox(
                height: 42,
                child: OutlinedButton.icon(
                  onPressed: () {
                    StereoAudioEngine.instance.stop();
                    Navigator.pop(context);
                  },
                  icon: const Icon(Icons.grid_view_rounded, size: 16),
                  label: const Text('All 7 Tests'),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildInProgressActions(
    BuildContext context,
    EarSide otherEar,
    HearingTestType? nextTest,
  ) {
    return Row(
      key: ValueKey('progress_${otherEar.shortCode}'),
      children: [
        Expanded(
          child: SizedBox(
            height: 42,
            child: OutlinedButton.icon(
              onPressed: () {
                StereoAudioEngine.instance.stop();
                onSwitchEar(otherEar);
              },
              icon: const Icon(Icons.swap_horiz_rounded, size: 17),
              label: Text('Switch to ${otherEar.shortCode == 'left' ? 'Left (OS)' : 'Right (OD)'}'),
            ),
          ),
        ),
        if (nextTest != null) ...[
          const SizedBox(width: 8),
          Expanded(
            child: SizedBox(
              height: 42,
              child: OutlinedButton.icon(
                onPressed: () => _goNext(context, nextTest),
                icon: const Icon(Icons.skip_next_rounded, size: 17),
                label: const Text('Next Test'),
              ),
            ),
          ),
        ],
      ],
    );
  }

  void _goNext(BuildContext context, HearingTestType? nextTest) {
    StereoAudioEngine.instance.stop();
    if (nextTest != null) {
      Navigator.pushReplacement(
        context,
        HearingTestRouter.buildTransitionRoute(HearingTestRouter.screenForTest(nextTest)),
      );
    } else {
      Navigator.pushReplacement(
        context,
        HearingTestRouter.buildTransitionRoute(const ReportScreen()),
      );
    }
  }
}
