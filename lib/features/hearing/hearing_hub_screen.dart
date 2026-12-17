import 'package:flutter/material.dart';
import 'package:ear_care_app/core/models/clinical_models.dart';
import 'package:ear_care_app/core/theme/app_theme.dart';

class HearingHubScreen extends StatelessWidget {
  final List<String> suggestedTestNames;

  const HearingHubScreen({
    super.key,
    this.suggestedTestNames = const [],
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Headset Hearing & Audiometry')),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: HearingTestType.values.length,
        itemBuilder: (context, index) {
          final test = HearingTestType.values[index];
          final isSuggested = suggestedTestNames.contains(test.title);
          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(
                color: isSuggested ? AppTheme.teal : AppTheme.cardBorder,
                width: isSuggested ? 1.8 : 1.0,
              ),
            ),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: isSuggested
                    ? AppTheme.teal.withValues(alpha: 0.15)
                    : const Color(0xFFF1F5F9),
                child: Text(
                  '${index + 1}',
                  style: TextStyle(
                    color: isSuggested ? AppTheme.teal : AppTheme.navy,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              title: Row(
                children: [
                  Expanded(
                    child: Text(
                      test.title,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  if (isSuggested)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.teal.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Text(
                        'Suggested',
                        style: TextStyle(
                          color: AppTheme.teal,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
              subtitle: Text(test.purpose),
            ),
          );
        },
      ),
    );
  }
}
