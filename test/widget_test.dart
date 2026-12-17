import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ear_care_app/main.dart';

void main() {
  testWidgets('EarCare Home Screen renders cleanly on mobile & desktop viewports', (WidgetTester tester) async {
    // 1. Mobile viewport (390x844)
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

    // 2. Desktop / Web viewport (1280x800)
    tester.view.physicalSize = const Size(1280, 800);
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Start Otoscopic Test'), findsOneWidget);
    expect(find.text('Start Hearing Test'), findsOneWidget);
  });
}
