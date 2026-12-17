import 'dart:convert';
import 'package:flutter/foundation.dart';

enum EarSide { left, right }

extension EarSideX on EarSide {
  String get label => this == EarSide.left ? 'Left Ear (OS)' : 'Right Ear (OD)';
  String get shortCode => this == EarSide.left ? 'left' : 'right';
}

enum HearingTestType {
  pureToneAudiometry,
  onlineScreening,
  digitsInNoise,
  speechInNoise,
  frequencyTest,
  extendedHighFrequency,
  modifiedHughsonWestlake,
}

extension HearingTestTypeX on HearingTestType {
  String get title {
    switch (this) {
      case HearingTestType.pureToneAudiometry:
        return 'Pure Tone Audiometry (PTA)';
      case HearingTestType.onlineScreening:
        return 'Online Hearing Test';
      case HearingTestType.digitsInNoise:
        return 'Digits-in-Noise (DIN) Test';
      case HearingTestType.speechInNoise:
        return 'Speech-in-Noise (SIN) Test';
      case HearingTestType.frequencyTest:
        return 'Frequency Hearing Test';
      case HearingTestType.extendedHighFrequency:
        return 'Extended High-Frequency Hearing Test';
      case HearingTestType.modifiedHughsonWestlake:
        return 'Modified Hughson-Westlake Test';
    }
  }

  String get purpose {
    switch (this) {
      case HearingTestType.pureToneAudiometry:
        return 'Measures hearing sensitivity across 250–8000 Hz in dB HL.';
      case HearingTestType.onlineScreening:
        return 'Fast 2-minute speech-band hearing screening using headphones.';
      case HearingTestType.digitsInNoise:
        return 'Measures speech-in-noise SRT (dB SNR) with EN/BN digit triplets.';
      case HearingTestType.speechInNoise:
        return 'Evaluates sentence keyword recognition in 4-talker babble noise.';
      case HearingTestType.frequencyTest:
        return 'Checks audible pitch range (20 Hz–20 kHz) & pitch JND at 1000 Hz.';
      case HearingTestType.extendedHighFrequency:
        return 'Tests cochlear basal high frequencies (9,000–16,000 Hz).';
      case HearingTestType.modifiedHughsonWestlake:
        return 'Gold-standard ASHA up-5 / down-10 dB adaptive threshold staircase.';
    }
  }
}

class OtoscopicResult {
  final EarSide ear;
  final String modelUsed;
  final String gradcamBackbone;
  final String predictedClass;
  final double confidence;
  final double shannonEntropy;
  final double maxEntropy;
  final String uncertaintyLabel;
  final Map<String, double> probabilities;
  final String clinicalDescription;
  final String urgency;
  final int urgencyLevel;
  final String triageRecommendation;
  final String hearingBridgeReason;
  final List<String> recommendedHearingTests;
  final Uint8List originalImageBytes;
  final Uint8List gradcamImageBytes;
  final double inferenceMs;

  const OtoscopicResult({
    required this.ear,
    required this.modelUsed,
    required this.gradcamBackbone,
    required this.predictedClass,
    required this.confidence,
    required this.shannonEntropy,
    required this.maxEntropy,
    required this.uncertaintyLabel,
    required this.probabilities,
    required this.clinicalDescription,
    required this.urgency,
    required this.urgencyLevel,
    required this.triageRecommendation,
    required this.hearingBridgeReason,
    required this.recommendedHearingTests,
    required this.originalImageBytes,
    required this.gradcamImageBytes,
    required this.inferenceMs,
  });

  factory OtoscopicResult.fromJson(Map<String, dynamic> json, EarSide ear) {
    final rawProbs = (json['probabilities'] as Map<String, dynamic>? ?? {});
    final probs = rawProbs.map((k, v) => MapEntry(k, (v as num).toDouble()));
    return OtoscopicResult(
      ear: ear,
      modelUsed: json['model_used'] as String? ?? 'ensemble',
      gradcamBackbone: json['gradcam_backbone'] as String? ?? 'densenet',
      predictedClass: json['predicted_class'] as String? ?? 'Normal',
      confidence: (json['confidence'] as num?)?.toDouble() ?? 0.0,
      shannonEntropy: (json['shannon_entropy'] as num?)?.toDouble() ?? 0.0,
      maxEntropy: (json['max_entropy'] as num?)?.toDouble() ?? 2.3219,
      uncertaintyLabel: json['uncertainty_label'] as String? ?? '',
      probabilities: probs,
      clinicalDescription: json['clinical_description'] as String? ?? '',
      urgency: json['urgency'] as String? ?? 'Healthy',
      urgencyLevel: (json['urgency_level'] as num?)?.toInt() ?? 0,
      triageRecommendation: json['triage_recommendation'] as String? ?? '',
      hearingBridgeReason: json['hearing_bridge_reason'] as String? ?? '',
      recommendedHearingTests:
          (json['recommended_hearing_tests'] as List<dynamic>? ?? [])
              .map((e) => e.toString())
              .toList(),
      originalImageBytes: base64Decode(json['original_image_base64'] as String),
      gradcamImageBytes: base64Decode(json['gradcam_image_base64'] as String),
      inferenceMs: (json['inference_ms'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class EarHearingProfile {
  final EarSide ear;
  final Map<int, double> ptaThresholds = {};
  final Map<int, double> hughsonThresholds = {};
  final Map<int, double> ehfThresholds = {};
  bool? hughsonReliable;
  String? screeningStatus;
  double? dinSrtDbSnr;
  String? dinLanguage;
  double? sinSnrLossDb;
  String? sinLanguage;
  double? minAudibleHz;
  double? maxAudibleHz;
  double? pitchJndHz;

  EarHearingProfile(this.ear);

  /// Merged standard audiogram points (prefer Hughson-Westlake if both measured, else PTA)
  Map<int, double> get combinedStandardThresholds {
    final merged = <int, double>{};
    merged.addAll(ptaThresholds);
    merged.addAll(hughsonThresholds);
    return merged;
  }

  /// WHO PTA4 average across 500, 1000, 2000, 4000 Hz
  double? get pta4Average {
    final map = combinedStandardThresholds;
    const freqs = [500, 1000, 2000, 4000];
    final vals = freqs.where(map.containsKey).map((f) => map[f]!).toList();
    if (vals.isEmpty) return null;
    return vals.reduce((a, b) => a + b) / vals.length;
  }

  String get whoGrade {
    final avg = pta4Average;
    if (avg == null) return 'Not Measured';
    if (avg <= 20) return 'Normal (≤20 dB HL)';
    if (avg <= 34) return 'Mild Loss (20–34 dB HL)';
    if (avg <= 49) return 'Moderate Loss (35–49 dB HL)';
    if (avg <= 64) return 'Moderately Severe (50–64 dB HL)';
    if (avg <= 79) return 'Severe Loss (65–79 dB HL)';
    return 'Profound Loss (≥80 dB HL)';
  }

  String get dinClassification {
    final srt = dinSrtDbSnr;
    if (srt == null) return 'Not Measured';
    if (srt <= -5.5) return 'Normal (${srt.toStringAsFixed(1)} dB SNR)';
    if (srt <= -3.0) return 'Borderline (${srt.toStringAsFixed(1)} dB SNR)';
    return 'Impaired (${srt.toStringAsFixed(1)} dB SNR)';
  }

  String get sinClassification {
    final loss = sinSnrLossDb;
    if (loss == null) return 'Not Measured';
    if (loss <= 3.0) return 'Normal (${loss.toStringAsFixed(1)} dB Loss)';
    if (loss <= 7.0) return 'Mild SNR Loss (${loss.toStringAsFixed(1)} dB)';
    if (loss <= 15.0) return 'Moderate SNR Loss (${loss.toStringAsFixed(1)} dB)';
    return 'Severe SNR Loss (${loss.toStringAsFixed(1)} dB)';
  }

  bool get hasAnyData =>
      ptaThresholds.isNotEmpty ||
      hughsonThresholds.isNotEmpty ||
      ehfThresholds.isNotEmpty ||
      screeningStatus != null ||
      dinSrtDbSnr != null ||
      sinSnrLossDb != null ||
      maxAudibleHz != null ||
      pitchJndHz != null;
}

class CalibrationProfile {
  String headphoneType = 'In-Ear Earbuds';
  double zeroDbHlDbfsOffset = -68.0; // Default 0 dB HL anchor in digital dBFS
  bool stereoVerified = false;
  bool isCalibrated = false;
  double? ambientRoomNoiseDb;
}

class ClinicalSession extends ChangeNotifier {
  String backendUrl = _defaultBackendUrl();
  String patientName = '';
  String patientAge = '';
  String selectedModel = 'ensemble';

  OtoscopicResult? leftOtoscopic;
  OtoscopicResult? rightOtoscopic;

  final EarHearingProfile leftHearing = EarHearingProfile(EarSide.left);
  final EarHearingProfile rightHearing = EarHearingProfile(EarSide.right);
  final CalibrationProfile calibration = CalibrationProfile();

  static String _defaultBackendUrl() {
    if (kIsWeb) return 'http://127.0.0.1:8000';
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000';
    }
    return 'http://127.0.0.1:8000';
  }

  void setOtoscopicResult(OtoscopicResult result) {
    if (result.ear == EarSide.left) {
      leftOtoscopic = result;
    } else {
      rightOtoscopic = result;
    }
    notifyListeners();
  }

  void updateBackendUrl(String url) {
    backendUrl = url.trim().replaceAll(RegExp(r'/+$'), '');
    notifyListeners();
  }

  void updatePatientInfo({String? name, String? age}) {
    if (name != null) patientName = name.trim();
    if (age != null) patientAge = age.trim();
    notifyListeners();
  }

  void markCalibrationUpdated() {
    notifyListeners();
  }

  void notifyHearingUpdated() {
    notifyListeners();
  }

  bool get hasAnyOtoscopic => leftOtoscopic != null || rightOtoscopic != null;
  bool get hasAnyHearing => leftHearing.hasAnyData || rightHearing.hasAnyData;

  OtoscopicResult? get highestUrgencyOtoscopic {
    final items = [leftOtoscopic, rightOtoscopic].whereType<OtoscopicResult>().toList();
    if (items.isEmpty) return null;
    items.sort((a, b) => b.urgencyLevel.compareTo(a.urgencyLevel));
    return items.first;
  }

  String buildCorrelatedClinicalSummary() {
    final buffer = StringBuffer();
    for (final side in [EarSide.left, EarSide.right]) {
      final oto = side == EarSide.left ? leftOtoscopic : rightOtoscopic;
      final hear = side == EarSide.left ? leftHearing : rightHearing;
      final pta4 = hear.pta4Average;

      buffer.write('${side.label}: ');
      if (oto != null && pta4 != null) {
        if (oto.predictedClass == 'Normal' && pta4 > 25) {
          buffer.writeln(
            'Tympanic membrane is visually Normal, yet PTA4 is ${pta4.toStringAsFixed(1)} dB HL (${hear.whoGrade}). '
            'This pattern suggests a potential sensorineural or hidden inner-ear component; ENT audiological referral advised.',
          );
        } else if (oto.predictedClass != 'Normal' && pta4 > 20) {
          buffer.writeln(
            '${oto.predictedClass} (${(oto.confidence * 100).toStringAsFixed(1)}%) aligns with reduced hearing thresholds '
            '(PTA4 ${pta4.toStringAsFixed(1)} dB HL), consistent with a likely conductive component.',
          );
        } else {
          buffer.writeln(
            '${oto.predictedClass} noted visually with hearing thresholds within normal range (PTA4 ${pta4.toStringAsFixed(1)} dB HL).',
          );
        }
      } else if (oto != null) {
        buffer.writeln(
          'Otoscopic finding: ${oto.predictedClass} (${(oto.confidence * 100).toStringAsFixed(1)}%). Hearing audiometry pending.',
        );
      } else if (pta4 != null) {
        buffer.writeln('Hearing status: ${hear.whoGrade} (PTA4 ${pta4.toStringAsFixed(1)} dB HL). Otoscopy not yet performed.');
      } else {
        buffer.writeln('No tests recorded for this ear yet.');
      }
    }
    return buffer.toString().trim();
  }
}
