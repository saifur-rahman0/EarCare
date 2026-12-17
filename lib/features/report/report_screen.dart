import 'package:flutter/material.dart';

class ReportScreen extends StatelessWidget {
  const ReportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Audiogram & Clinical Report')),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Phase 5 will render separate Left & Right Ear Audiographs and generate downloadable PDF reports.',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
