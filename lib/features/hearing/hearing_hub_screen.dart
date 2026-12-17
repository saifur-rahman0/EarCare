import 'package:flutter/material.dart';
import '../../core/models/clinical_models.dart';

class HearingHubScreen extends StatelessWidget {
  const HearingHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Headset Hearing & Audiometry')),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: HearingTestType.values.length,
        itemBuilder: (context, index) {
          final test = HearingTestType.values[index];
          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              leading: CircleAvatar(child: Text('${index + 1}')),
              title: Text(test.title),
              subtitle: Text(test.purpose),
            ),
          );
        },
      ),
    );
  }
}
