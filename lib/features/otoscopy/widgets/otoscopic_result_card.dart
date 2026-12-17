import 'package:flutter/material.dart';
import 'package:ear_care_app/core/models/clinical_models.dart';
import 'package:ear_care_app/core/theme/app_theme.dart';

class OtoscopicResultCard extends StatefulWidget {
  final OtoscopicResult result;

  const OtoscopicResultCard({super.key, required this.result});

  @override
  State<OtoscopicResultCard> createState() => _OtoscopicResultCardState();
}

class _OtoscopicResultCardState extends State<OtoscopicResultCard> {
  bool _showGradCam = true;

  @override
  Widget build(BuildContext context) {
    final res = widget.result;
    final earColor = res.ear == EarSide.left
        ? AppTheme.leftEarBlue
        : AppTheme.rightEarRed;
    final urgencyColor = AppTheme.urgencyColor(res.urgency);

    final sortedProbs = res.probabilities.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header row: Ear tag + Urgency badge
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: earColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    res.ear.label,
                    style: TextStyle(
                      color: earColor,
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    res.predictedClass,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.navy,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: urgencyColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    res.urgency,
                    style: TextStyle(
                      color: urgencyColor,
                      fontWeight: FontWeight.w800,
                      fontSize: 11.5,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Visual image + Grad-CAM Toggle
            LayoutBuilder(
              builder: (context, constraints) {
                final sideBySide = constraints.maxWidth >= 500;
                if (sideBySide) {
                  return Row(
                    children: [
                      Expanded(
                        child: _labeledImage(
                          'Original Input',
                          res.originalImageBytes,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _labeledImage(
                          'Grad-CAM (${res.gradcamBackbone})',
                          res.gradcamImageBytes,
                        ),
                      ),
                    ],
                  );
                }
                return Column(
                  children: [
                    SegmentedButton<bool>(
                      segments: const [
                        ButtonSegment(value: false, label: Text('Original')),
                        ButtonSegment(value: true, label: Text('Grad-CAM Heatmap')),
                      ],
                      selected: {_showGradCam},
                      onSelectionChanged: (s) =>
                          setState(() => _showGradCam = s.first),
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.memory(
                        _showGradCam
                            ? res.gradcamImageBytes
                            : res.originalImageBytes,
                        height: 210,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 14),

            // Confidence & Shannon Entropy Telemetry
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _metricBadge(
                  Icons.verified_rounded,
                  'Confidence: ${(res.confidence * 100).toStringAsFixed(1)}%',
                  AppTheme.teal,
                ),
                _metricBadge(
                  Icons.analytics_outlined,
                  'Entropy: ${res.shannonEntropy.toStringAsFixed(2)} / ${res.maxEntropy.toStringAsFixed(2)} bits (${res.uncertaintyLabel})',
                  AppTheme.navy,
                ),
                _metricBadge(
                  Icons.speed_rounded,
                  '${res.inferenceMs.round()} ms • ${res.modelUsed}',
                  AppTheme.textMuted,
                ),
              ],
            ),
            const SizedBox(height: 14),

            // 5-Class Softmax Probabilities
            const Text(
              'Diagnostic Class Probabilities',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13,
                color: AppTheme.navy,
              ),
            ),
            const SizedBox(height: 8),
            ...sortedProbs.map((entry) {
              final isTop = entry.key == res.predictedClass;
              return Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          entry.key,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: isTop ? FontWeight.w700 : FontWeight.w500,
                            color: isTop ? AppTheme.navy : AppTheme.textMuted,
                          ),
                        ),
                        Text(
                          '${(entry.value * 100).toStringAsFixed(1)}%',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: isTop ? AppTheme.teal : AppTheme.textMuted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: entry.value.clamp(0.0, 1.0),
                        minHeight: 7,
                        backgroundColor: const Color(0xFFE2E8F0),
                        valueColor: AlwaysStoppedAnimation<Color>(
                          isTop ? AppTheme.teal : const Color(0xFF94A3B8),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
            const Divider(height: 22),

            // Clinical Description & Triage
            Text(
              res.clinicalDescription,
              style: const TextStyle(
                fontSize: 13,
                color: AppTheme.textDark,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: urgencyColor.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: urgencyColor.withValues(alpha: 0.25)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.medical_information_rounded, color: urgencyColor, size: 19),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      res.triageRecommendation,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppTheme.navy,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _labeledImage(String label, dynamic bytes) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppTheme.textMuted,
          ),
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.memory(
            bytes,
            height: 195,
            width: double.infinity,
            fit: BoxFit.cover,
          ),
        ),
      ],
    );
  }

  Widget _metricBadge(IconData icon, String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
