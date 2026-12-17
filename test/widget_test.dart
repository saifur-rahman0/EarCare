import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ear_care_app/core/models/clinical_models.dart';
import 'package:ear_care_app/core/services/otoscopic_api_service.dart';
import 'package:ear_care_app/core/services/session_scope.dart';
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
}
