import 'package:flutter/material.dart';
import 'package:ear_care_app/core/models/clinical_models.dart';
import 'package:ear_care_app/core/services/session_scope.dart';
import 'package:ear_care_app/core/theme/app_theme.dart';
import 'package:ear_care_app/features/hearing/tests/frequency_test_screen.dart';
import 'package:ear_care_app/features/hearing/tests/online_screening_screen.dart';
import 'package:ear_care_app/features/hearing/tests/pure_tone_test_screen.dart';
import 'package:ear_care_app/features/hearing/tests/speech_noise_test_screen.dart';
import 'package:ear_care_app/features/hearing/widgets/calibration_dialog.dart';
import 'package:ear_care_app/features/report/report_screen.dart';

class HearingHubScreen extends StatelessWidget {
  final List<String> suggestedTestNames;

  const HearingHubScreen({
    super.key,
    this.suggestedTestNames = const [],
  });

  Widget _screenForTest(HearingTestType type) {
    switch (type) {
      case HearingTestType.pureToneAudiometry:
        return const PureToneTestScreen(mode: PureToneMode.pta);
      case HearingTestType.onlineScreening:
        return const OnlineScreeningScreen();
      case HearingTestType.digitsInNoise:
        return const SpeechNoiseTestScreen(mode: SpeechNoiseMode.din);
      case HearingTestType.speechInNoise:
        return const SpeechNoiseTestScreen(mode: SpeechNoiseMode.sin);
      case HearingTestType.frequencyTest:
        return const FrequencyTestScreen();
      case HearingTestType.extendedHighFrequency:
        return const PureToneTestScreen(mode: PureToneMode.ehf);
      case HearingTestType.modifiedHughsonWestlake:
        return const PureToneTestScreen(mode: PureToneMode.hughsonWestlake);
    }
  }

  bool _isEarDone(EarHearingProfile prof, HearingTestType type) {
    switch (type) {
      case HearingTestType.pureToneAudiometry:
        return prof.ptaThresholds.isNotEmpty;
      case HearingTestType.onlineScreening:
        return prof.screeningStatus != null;
      case HearingTestType.digitsInNoise:
        return prof.dinSrtDbSnr != null;
      case HearingTestType.speechInNoise:
        return prof.sinSnrLossDb != null;
      case HearingTestType.frequencyTest:
        return prof.maxAudibleHz != null || prof.pitchJndHz != null;
      case HearingTestType.extendedHighFrequency:
        return prof.ehfThresholds.isNotEmpty;
      case HearingTestType.modifiedHughsonWestlake:
        return prof.hughsonThresholds.isNotEmpty;
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = SessionScope.of(context);
    final cal = session.calibration;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Headset Hearing & Audiometry'),
        actions: [
          if (session.hasAnyHearing || session.hasAnyOtoscopic)
            TextButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ReportScreen()),
                );
              },
              icon: const Icon(Icons.picture_as_pdf_rounded, size: 18),
              label: const Text('Audiogram & PDF'),
            ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 960),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Calibration Card
                  Card(
                    color: cal.isCalibrated
                        ? const Color(0xFFF0FDFA)
                        : const Color(0xFFFFFBEB),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 12,
                        runSpacing: 10,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                cal.isCalibrated
                                    ? Icons.verified_rounded
                                    : Icons.headphones_rounded,
                                color: cal.isCalibrated
                                    ? AppTheme.teal
                                    : const Color(0xFFD97706),
                              ),
                              const SizedBox(width: 10),
                              Flexible(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      cal.isCalibrated
                                          ? 'Calibrated (${cal.headphoneType} • ${cal.zeroDbHlDbfsOffset.round()} dBFS)'
                                          : 'Step 1: Verify Headset & 0 dB HL Anchor',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 13.5,
                                        color: AppTheme.navy,
                                      ),
                                    ),
                                    Text(
                                      cal.stereoVerified
                                          ? 'L/R Stereo Channel Check Passed • 48 kHz Isolation Active'
                                          : 'Run quick stereo check & 1000 Hz calibration before testing',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppTheme.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          ElevatedButton.icon(
                            onPressed: () {
                              showDialog(
                                context: context,
                                builder: (_) => const CalibrationDialog(),
                              );
                            },
                            icon: const Icon(Icons.tune_rounded, size: 17),
                            label: Text(cal.isCalibrated ? 'Recalibrate' : 'Calibrate Headset'),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  const Text(
                    '7 Clinical Headset Hearing Tests (Left & Right Ears)',
                    style: TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.navy,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Select any assessment below. Each test runs independently on Left (OS) and Right (OD) ears.',
                    style: TextStyle(fontSize: 13, color: AppTheme.textMuted),
                  ),
                  const SizedBox(height: 12),

                  ...List.generate(HearingTestType.values.length, (index) {
                    final test = HearingTestType.values[index];
                    final isSuggested = suggestedTestNames.contains(test.title);
                    final leftDone = _isEarDone(session.leftHearing, test);
                    final rightDone = _isEarDone(session.rightHearing, test);

                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(
                          color: isSuggested ? AppTheme.teal : AppTheme.cardBorder,
                          width: isSuggested ? 1.8 : 1.0,
                        ),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => _screenForTest(test)),
                          );
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            children: [
                              CircleAvatar(
                                backgroundColor: isSuggested
                                    ? AppTheme.teal.withValues(alpha: 0.15)
                                    : const Color(0xFFF1F5F9),
                                child: Text(
                                  '${index + 1}',
                                  style: TextStyle(
                                    color: isSuggested ? AppTheme.teal : AppTheme.navy,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 4,
                                      crossAxisAlignment: WrapCrossAlignment.center,
                                      children: [
                                        Text(
                                          test.title,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 15,
                                            color: AppTheme.navy,
                                          ),
                                        ),
                                        if (isSuggested)
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: AppTheme.teal.withValues(alpha: 0.14),
                                              borderRadius: BorderRadius.circular(10),
                                            ),
                                            child: const Text(
                                              'Recommended from Otoscopy',
                                              style: TextStyle(
                                                color: AppTheme.teal,
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      test.purpose,
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        color: AppTheme.textMuted,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Wrap(
                                      spacing: 8,
                                      children: [
                                        _earStatusChip('Left (OS)', leftDone, AppTheme.leftEarBlue),
                                        _earStatusChip('Right (OD)', rightDone, AppTheme.rightEarRed),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),

                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(backgroundColor: AppTheme.navy),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const ReportScreen()),
                        );
                      },
                      icon: const Icon(Icons.assessment_rounded),
                      label: const Text('Generate Separate Left/Right Audiograms & PDF Report'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _earStatusChip(String label, bool done, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: done ? color.withValues(alpha: 0.12) : const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            done ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
            size: 13,
            color: done ? color : const Color(0xFF94A3B8),
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: done ? color : AppTheme.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
