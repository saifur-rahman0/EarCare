import 'package:flutter/material.dart';
import 'package:ear_care_app/core/audio/audiology_constants.dart';
import 'package:ear_care_app/core/models/clinical_models.dart';
import 'package:ear_care_app/core/theme/app_theme.dart';
import 'package:ear_care_app/features/hearing/tests/frequency_test_screen.dart';
import 'package:ear_care_app/features/hearing/tests/online_screening_screen.dart';
import 'package:ear_care_app/features/hearing/tests/pure_tone_test_screen.dart';
import 'package:ear_care_app/features/hearing/tests/speech_noise_test_screen.dart';

/// Shared navigation, completion tracking, and color-coded result summaries
/// across all 7 headset audiometry tests.
class HearingTestRouter {
  static Widget screenForTest(HearingTestType type) {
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

  static HearingTestType? nextTestAfter(HearingTestType current) {
    final list = HearingTestType.values;
    final idx = list.indexOf(current);
    if (idx < 0 || idx + 1 >= list.length) return null;
    return list[idx + 1];
  }

  static PageRoute<T> buildTransitionRoute<T>(Widget page) {
    return PageRouteBuilder<T>(
      transitionDuration: const Duration(milliseconds: 320),
      reverseTransitionDuration: const Duration(milliseconds: 260),
      pageBuilder: (_, _, _) => page,
      transitionsBuilder: (_, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0.06, 0),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  static bool isEarComplete(EarHearingProfile prof, HearingTestType type) {
    switch (type) {
      case HearingTestType.pureToneAudiometry:
        return prof.ptaThresholds.length >= AudiologyConstants.ptaFrequencies.length;
      case HearingTestType.onlineScreening:
        return prof.screeningStatus != null;
      case HearingTestType.digitsInNoise:
        return prof.dinSrtDbSnr != null;
      case HearingTestType.speechInNoise:
        return prof.sinSnrLossDb != null;
      case HearingTestType.frequencyTest:
        return prof.maxAudibleHz != null && prof.pitchJndHz != null;
      case HearingTestType.extendedHighFrequency:
        return prof.ehfThresholds.length >= AudiologyConstants.ehfFrequencies.length;
      case HearingTestType.modifiedHughsonWestlake:
        return prof.hughsonThresholds.length >=
            AudiologyConstants.hughsonWestlakeOrder.toSet().length;
    }
  }

  static bool hasAnyDataForTest(EarHearingProfile prof, HearingTestType type) {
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

  static double? _averageMap(Map<int, double> map) {
    if (map.isEmpty) return null;
    return map.values.reduce((a, b) => a + b) / map.length;
  }

  static String earResultSummary(EarHearingProfile prof, HearingTestType type) {
    switch (type) {
      case HearingTestType.pureToneAudiometry:
        final avg = _averageMap(prof.ptaThresholds);
        if (avg == null) return 'Pending';
        return '${avg.toStringAsFixed(0)} dB avg • ${_shortDbGrade(avg)}';
      case HearingTestType.onlineScreening:
        return prof.screeningStatus ?? 'Pending';
      case HearingTestType.digitsInNoise:
        final srt = prof.dinSrtDbSnr;
        if (srt == null) return 'Pending';
        return '${srt.toStringAsFixed(1)} dB SNR';
      case HearingTestType.speechInNoise:
        final loss = prof.sinSnrLossDb;
        if (loss == null) return 'Pending';
        return '${loss.toStringAsFixed(1)} dB Loss';
      case HearingTestType.frequencyTest:
        if (prof.maxAudibleHz == null && prof.pitchJndHz == null) {
          return 'Pending';
        }
        final fText = prof.maxAudibleHz != null
            ? '${(prof.maxAudibleHz! / 1000).toStringAsFixed(1)} kHz'
            : '--';
        final jText = prof.pitchJndHz != null
            ? '${prof.pitchJndHz!.toStringAsFixed(1)} Hz JND'
            : '--';
        return '$fText • $jText';
      case HearingTestType.extendedHighFrequency:
        final avg = _averageMap(prof.ehfThresholds);
        if (avg == null) return 'Pending';
        return '${avg.toStringAsFixed(0)} dB EHF';
      case HearingTestType.modifiedHughsonWestlake:
        final avg = _averageMap(prof.hughsonThresholds);
        if (avg == null) return 'Pending';
        return '${avg.toStringAsFixed(0)} dB HL • ${_shortDbGrade(avg)}';
    }
  }

  static Color earResultColor(EarHearingProfile prof, HearingTestType type) {
    switch (type) {
      case HearingTestType.pureToneAudiometry:
        return AppTheme.hearingDbColor(_averageMap(prof.ptaThresholds));
      case HearingTestType.onlineScreening:
        return AppTheme.screeningColor(prof.screeningStatus);
      case HearingTestType.digitsInNoise:
        return AppTheme.dinColor(prof.dinSrtDbSnr);
      case HearingTestType.speechInNoise:
        return AppTheme.sinColor(prof.sinSnrLossDb);
      case HearingTestType.frequencyTest:
        if (prof.maxAudibleHz != null) {
          return AppTheme.maxFreqColor(prof.maxAudibleHz);
        }
        return AppTheme.jndColor(prof.pitchJndHz);
      case HearingTestType.extendedHighFrequency:
        return AppTheme.hearingDbColor(_averageMap(prof.ehfThresholds));
      case HearingTestType.modifiedHughsonWestlake:
        return AppTheme.hearingDbColor(_averageMap(prof.hughsonThresholds));
    }
  }

  static String _shortDbGrade(double avg) {
    if (avg <= 20) return 'Normal';
    if (avg <= 34) return 'Mild';
    if (avg <= 49) return 'Moderate';
    return 'Severe+';
  }
}
