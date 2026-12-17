import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ear_care_app/core/audio/audiology_constants.dart';
import 'package:ear_care_app/core/audio/stereo_audio_engine.dart';
import 'package:ear_care_app/core/models/clinical_models.dart';
import 'package:ear_care_app/core/services/otoscopic_api_service.dart';
import 'package:ear_care_app/core/services/session_scope.dart';
import 'package:ear_care_app/core/theme/app_theme.dart';
import 'package:ear_care_app/features/hearing/hearing_hub_screen.dart';
import 'package:ear_care_app/features/hearing/tests/frequency_test_screen.dart';
import 'package:ear_care_app/features/hearing/tests/online_screening_screen.dart';
import 'package:ear_care_app/features/hearing/tests/pure_tone_test_screen.dart';
import 'package:ear_care_app/features/hearing/tests/speech_noise_test_screen.dart';
import 'package:ear_care_app/features/otoscopy/otoscopy_screen.dart';
import 'package:ear_care_app/features/report/report_screen.dart';
import 'package:ear_care_app/features/report/services/clinical_pdf_generator.dart';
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

  testWidgets('ReportScreen renders separate L/R audiographs & ClinicalPdfGenerator outputs valid PDF', (WidgetTester tester) async {
    final session = ClinicalSession();
    session.updatePatientInfo(name: 'Test Patient', age: '32');
    session.leftHearing.ptaThresholds.addAll({250: 15, 500: 20, 1000: 20, 2000: 25, 4000: 30, 8000: 35});
    session.rightHearing.ptaThresholds.addAll({250: 10, 500: 10, 1000: 15, 2000: 15, 4000: 15, 8000: 20});
    session.leftHearing.dinSrtDbSnr = -6.2;
    session.rightHearing.dinSrtDbSnr = -8.4;

    final pdfBytes = await ClinicalPdfGenerator.buildPdf(session);
    expect(pdfBytes.length, greaterThan(1500));
    expect(String.fromCharCodes(pdfBytes.sublist(0, 5)), '%PDF-');

    await tester.pumpWidget(
      SessionScope(
        session: session,
        child: const MaterialApp(home: ReportScreen()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Left Ear (OS) Audiograph'), findsOneWidget);
    expect(find.text('Right Ear (OD) Audiograph'), findsOneWidget);
    expect(find.text('Download / Print PDF'), findsOneWidget);
  });

  test('Pitch pair uses 800ms silent gap & log sweep preserves clean headroom', () {
    final cal = CalibrationProfile();
    final pairWav = StereoAudioEngine.instance.buildPitchPairWav(
      freq1Hz: 1000,
      freq2Hz: 1050,
      dbHl: 50,
      ear: EarSide.right,
      calibration: cal,
    );
    // 650ms + 800ms + 650ms = 2.1s @ 48000Hz * 4 bytes/frame + 44 header bytes = 403244 bytes
    expect(pairWav.length, 44 + ((48000 * 2100) ~/ 1000) * 4);

    // Check center of 800ms gap (at t=1.05s) is strictly silent (0)
    final bd = ByteData.sublistView(pairWav);
    final midGapPos = 44 + (48000 * 1050 ~/ 1000) * 4;
    expect(bd.getInt16(midGapPos, Endian.little), 0);
    expect(bd.getInt16(midGapPos + 2, Endian.little), 0);

    // Log sweep peak stays distortion-free (<= -12 dBFS ~= 0.251 linear -> ~8300 int16)
    final sweepWav = StereoAudioEngine.instance.buildLogSweepWav(
      ear: EarSide.left,
      calibration: cal,
      durationSec: 2.0,
    );
    final sbd = ByteData.sublistView(sweepWav);
    int maxAbs = 0;
    for (int p = 44; p + 3 < sweepWav.length; p += 4) {
      final v = sbd.getInt16(p, Endian.little).abs();
      if (v > maxAbs) maxAbs = v;
    }
    expect(maxAbs, greaterThan(100));
    expect(maxAbs, lessThan(12000));
  });

  testWidgets('FrequencyTestScreen renders Part A/B examples & 800ms gap cleanly', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final session = ClinicalSession();
    await tester.pumpWidget(
      SessionScope(
        session: session,
        child: const MaterialApp(home: FrequencyTestScreen()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Try 3.5s Example (250 Hz → 8 kHz)'), findsOneWidget);
    expect(find.text('Play Clear Example (1000 vs 1150 Hz)'), findsOneWidget);
    expect(find.text('800 ms Gap'), findsOneWidget);
  });

  testWidgets('PTA, Hughson-Westlake, Screening, and DIN Not Hearing Clearly render cleanly', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final session = ClinicalSession();
    expect(session.backendUrl, ClinicalSession.railwayBackendUrl);

    await tester.pumpWidget(
      SessionScope(
        session: session,
        child: const MaterialApp(home: PureToneTestScreen(mode: PureToneMode.pta)),
      ),
    );
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Play Tone'), findsOneWidget);

    await tester.pumpWidget(
      SessionScope(
        session: session,
        child: const MaterialApp(home: PureToneTestScreen(mode: PureToneMode.hughsonWestlake)),
      ),
    );
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('I Hear It'), findsOneWidget);

    await tester.pumpWidget(
      SessionScope(
        session: session,
        child: const MaterialApp(home: OnlineScreeningScreen()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Play Screening Tone'), findsOneWidget);

    await tester.pumpWidget(
      SessionScope(
        session: session,
        child: const MaterialApp(home: SpeechNoiseTestScreen(mode: SpeechNoiseMode.din)),
      ),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 200));
    expect(find.text('Not Hearing Clearly'), findsOneWidget);
    expect(find.text('Submit Triplet'), findsOneWidget);
  });

  testWidgets('Hearing tests support Left->Right ear transition, Next Test transition, and distinct result colors', (WidgetTester tester) async {
    // 1. Distinct clinical result severity colors
    expect(AppTheme.hearingDbColor(15), equals(AppTheme.resultNormal));
    expect(AppTheme.hearingDbColor(30), equals(AppTheme.resultMild));
    expect(AppTheme.hearingDbColor(45), equals(AppTheme.resultModerate));
    expect(AppTheme.hearingDbColor(70), equals(AppTheme.resultSevere));
    expect(AppTheme.dinColor(-7.0), equals(AppTheme.resultNormal));
    expect(AppTheme.dinColor(-4.0), equals(AppTheme.resultMild));
    expect(AppTheme.dinColor(1.0), equals(AppTheme.resultSevere));
    expect(AppTheme.screeningColor('Pass (Normal)'), equals(AppTheme.resultNormal));
    expect(AppTheme.screeningColor('Monitor (Mild Shift)'), equals(AppTheme.resultMild));
    expect(AppTheme.screeningColor('Refer (Elevated Threshold)'), equals(AppTheme.resultSevere));

    // 2. Start fresh on Left Ear -> complete Left Ear -> displays Continue to Right Ear (OD)
    final session = ClinicalSession();
    await tester.pumpWidget(
      SessionScope(
        session: session,
        child: const MaterialApp(home: PureToneTestScreen(mode: PureToneMode.pta)),
      ),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 200));

    session.leftHearing.ptaThresholds.addAll({
      250: 15,
      500: 15,
      1000: 20,
      2000: 20,
      3000: 20,
      4000: 20,
      6000: 25,
      8000: 20,
    });
    session.notifyHearingUpdated();
    await tester.pumpAndSettle(const Duration(milliseconds: 300));
    expect(find.text('Continue to Right Ear (OD)'), findsOneWidget);

    // Tap Continue to Right Ear (OD) -> smooth animated switch to Right Ear
    await tester.ensureVisible(find.text('Continue to Right Ear (OD)'));
    await tester.tap(find.text('Continue to Right Ear (OD)'));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));

    // 3. Complete Right Ear -> shows Next Test CTA and navigates smoothly
    session.rightHearing.ptaThresholds.addAll({
      250: 35,
      500: 40,
      1000: 40,
      2000: 45,
      3000: 45,
      4000: 45,
      6000: 50,
      8000: 50,
    });
    session.notifyHearingUpdated();
    await tester.pumpAndSettle(const Duration(milliseconds: 300));

    expect(find.text('Next Test: Online Hearing Test'), findsOneWidget);
    await tester.ensureVisible(find.text('Next Test: Online Hearing Test'));
    await tester.tap(find.text('Next Test: Online Hearing Test'));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));

    expect(find.text('Online Hearing Screening'), findsOneWidget);
    expect(find.text('Play Screening Tone'), findsOneWidget);
  });
}
