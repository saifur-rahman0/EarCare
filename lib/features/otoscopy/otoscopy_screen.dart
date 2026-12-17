import 'package:flutter/material.dart';

class OtoscopyScreen extends StatelessWidget {
  const OtoscopyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Otoscopic Ear Disease Test')),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Phase 3 will implement Left & Right Ear image upload, live camera/USB capture, '
            'FastAPI ensemble inference, Grad-CAM heatmaps, and post-otoscopy hearing test bridge.',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
