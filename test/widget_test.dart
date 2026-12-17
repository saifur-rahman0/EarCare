import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ear_care_app/core/audio/audiology_constants.dart';
import 'package:ear_care_app/core/audio/stereo_audio_engine.dart';
import 'package:ear_care_app/core/models/clinical_models.dart';
import 'package:ear_care_app/core/services/otoscopic_api_service.dart';
import 'package:ear_care_app/core/services/session_scope.dart';
import 'package:ear_care_app/features/hearing/hearing_hub_screen.dart';
import 'package:ear_care_app/features/otoscopy/otoscopy_screen.dart';
import 'package:ear_care_app/main.dart';

// 1x1 transparent PNG bytes for UI widget verification
final Uint8List _dummyPngBytes = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
);

class _FakeOtoscopicApiService extends OtoscopicApiService {
  const _FakeOtoscopicApiService();

  @override
  Future<BackendHealthStatus> checkHealth(String baseUrl) async {
    return const BackendHealthStatus(
      isOnline: true,
      device: 'cpu',
      availableModels: ['ensemble', 'resnet50', 'efficientnet', 'densenet'],
    );
  }
}

void main() {
  testWidgets('EarCare Home Screen renders cleanly on mobile & desktop viewports', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const EarCareApp());
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('EarCare Clinical'), findsOneWidget);
    expect(find.text('Start Otoscopic Test'), findsOneWidget);
    expect(find.text('Start Hearing Test'), findsOneWidget);
    expect(find.text('Interactive Auditory Physiology'), findsOneWidget);

    tester.view.physicalSize = const Size(1280, 800);
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Start Otoscopic Test'), findsOneWidget);
    expect(find.text('Start Hearing Test'), findsOneWidget);
  });

  testWidgets('OtoscopyScreen displays AI result, Grad-CAM toggle, and hearing bridge', (WidgetTester tester) async {
    final session = ClinicalSession();
    session.setOtoscopicResult(
      OtoscopicResult(
        ear: EarSide.left,
        modelUsed: 'ensemble',
        gradcamBackbone: 'densenet',
        predictedClass: 'Cerumen Impaction',
        confidence: 0.94,
        shannonEntropy: 0.31,
        maxEntropy: 2.32,
        uncertaintyLabel: 'High Certainty',
        probabilities: const {
          'Cerumen Impaction': 0.94,
          'Normal': 0.03,
          'Acute Otitis Media': 0.01,
          'Chronic Otitis Media': 0.01,
          'Myringosclerosis': 0.01,
        },
        clinicalDescription: 'Ear canal occluded by cerumen.',
        urgency: 'Routine',
        urgencyLevel: 2,
        triageRecommendation: 'Safe cerumen removal advised.',
        hearingBridgeReason: 'Conductive attenuation screening recommended.',
        recommendedHearingTests: const ['Pure Tone Audiometry (PTA)', 'Online Hearing Test'],
        originalImageBytes: _dummyPngBytes,
        gradcamImageBytes: _dummyPngBytes,
        inferenceMs: 120.0,
      ),
    );

    await tester.pumpWidget(
      SessionScope(
        session: session,
        child: const MaterialApp(
          home: OtoscopyScreen(apiService: _FakeOtoscopicApiService()),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Cerumen Impaction'), findsAtLeastNWidgets(2));
    expect(find.text('Proceed to Recommended Hearing Test'), findsOneWidget);
  });

  test('AudiologyConstants enforces ISO RETSPL scaling and -3 dBFS safety cap', () {
    final cal = CalibrationProfile();
    final dbfs1k = AudiologyConstants.dbHlToDbfs(40, 1000, cal);
    final dbfs250 = AudiologyConstants.dbHlToDbfs(40, 250, cal);
    final dbfsMax = AudiologyConstants.dbHlToDbfs(120, 16000, cal);

    expect(dbfs250, greaterThan(dbfs1k)); // Lower ear sensitivity at 250 Hz -> higher gain
    expect(dbfsMax, equals(AudiologyConstants.maxSafeDbfs));
  });

  test('StereoAudioEngine produces 48 kHz RIFF WAV with strict L/R isolation', () {
    final cal = CalibrationProfile();
    final wavLeft = StereoAudioEngine.instance.buildPureToneWav(
      freqHz: 1000,
      dbHl: 45,
      ear: EarSide.left,
      calibration: cal,
      pulsed: false,
      durationMs: 200,
    );
    expect(String.fromCharCodes(wavLeft.sublist(0, 4)), 'RIFF');
    expect(String.fromCharCodes(wavLeft.sublist(8, 12)), 'WAVE');
    final bd = ByteData.sublistView(wavLeft);
    expect(bd.getUint32(24, Endian.little), 48000);
    expect(bd.getUint16(22, Endian.little), 2);

    // Check right channel samples are identically 0 when Left ear is active
    bool rightAlwaysZero = true;
    int leftPeak = 0;
    for (int pos = 44; pos + 3 < wavLeft.length; pos += 4) {
      final l = bd.getInt16(pos, Endian.little).abs();
      final r = bd.getInt16(pos + 2, Endian.little);
      if (l > leftPeak) leftPeak = l;
      if (r != 0) rightAlwaysZero = false;
    }
    expect(rightAlwaysZero, isTrue);
    expect(leftPeak, greaterThan(10));
  });

  testWidgets('HearingHubScreen lists all 7 tests and suggested badges', (WidgetTester tester) async {
    final session = ClinicalSession();
    await tester.pumpWidget(
      SessionScope(
        session: session,
        child: const MaterialApp(
          home: HearingHubScreen(
            suggestedTestNames: ['Pure Tone Audiometry (PTA)', 'Digits-in-Noise (DIN) Test'],
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Pure Tone Audiometry (PTA)'), findsOneWidget);
    expect(find.text('Modified Hughson-Westlake Test'), findsOneWidget);
    expect(find.text('Extended High-Frequency Hearing Test'), findsOneWidget);
    expect(find.text('Recommended from Otoscopy'), findsNWidgets(2));
  });
}
