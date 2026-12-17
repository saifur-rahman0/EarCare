import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:ear_care_app/core/models/clinical_models.dart';
import 'package:ear_care_app/core/theme/app_theme.dart';

class AudiogramChart extends StatelessWidget {
  final String title;
  final Map<int, double>? leftThresholds;
  final Map<int, double>? rightThresholds;
  final Map<int, double>? leftEhfThresholds;
  final Map<int, double>? rightEhfThresholds;

  const AudiogramChart({
    super.key,
    required this.title,
    this.leftThresholds,
    this.rightThresholds,
    this.leftEhfThresholds,
    this.rightEhfThresholds,
  });

  @override
  Widget build(BuildContext context) {
    final hasEhf = (leftEhfThresholds?.isNotEmpty ?? false) ||
        (rightEhfThresholds?.isNotEmpty ?? false);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 10,
              runSpacing: 6,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                    color: AppTheme.navy,
                  ),
                ),
                Wrap(
                  spacing: 12,
                  children: [
                    if (rightThresholds != null || rightEhfThresholds != null)
                      _legendItem('Right (OD) ○', AppTheme.rightEarRed),
                    if (leftThresholds != null || leftEhfThresholds != null)
                      _legendItem('Left (OS) ×', AppTheme.leftEarBlue),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 265,
              width: double.infinity,
              child: CustomPaint(
                painter: _AudiogramPainter(
                  leftThresholds: leftThresholds ?? const {},
                  rightThresholds: rightThresholds ?? const {},
                  leftEhf: leftEhfThresholds ?? const {},
                  rightEhf: rightEhfThresholds ?? const {},
                  showEhf: hasEhf,
                ),
              ),
            ),
            const SizedBox(height: 8),
            const Wrap(
              spacing: 10,
              runSpacing: 4,
              children: [
                _BandChip('≤20 Normal', Color(0xFFDCFCE7)),
                _BandChip('20–34 Mild', Color(0xFFFEF9C3)),
                _BandChip('35–49 Mod', Color(0xFFFFEDD5)),
                _BandChip('50–64 Mod-Sev', Color(0xFFFEE2E2)),
                _BandChip('65–79 Sev', Color(0xFFFECACA)),
                _BandChip('80+ Profound', Color(0xFFFCA5A5)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _legendItem(String text, Color color) {
    return Text(
      text,
      style: TextStyle(
        color: color,
        fontSize: 12,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _BandChip extends StatelessWidget {
  final String label;
  final Color color;

  const _BandChip(this.label, this.color);

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
            border: Border.all(color: Colors.black12),
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(fontSize: 10.5, color: AppTheme.textMuted),
        ),
      ],
    );
  }
}

class _AudiogramPainter extends CustomPainter {
  final Map<int, double> leftThresholds;
  final Map<int, double> rightThresholds;
  final Map<int, double> leftEhf;
  final Map<int, double> rightEhf;
  final bool showEhf;

  _AudiogramPainter({
    required this.leftThresholds,
    required this.rightThresholds,
    required this.leftEhf,
    required this.rightEhf,
    required this.showEhf,
  });

  static const double _minDb = -10.0;
  static const double _maxDb = 100.0;

  @override
  void paint(Canvas canvas, Size size) {
    const padLeft = 42.0;
    const padRight = 14.0;
    const padTop = 12.0;
    const padBottom = 30.0;

    final plotRect = Rect.fromLTWH(
      padLeft,
      padTop,
      size.width - padLeft - padRight,
      size.height - padTop - padBottom,
    );
    if (plotRect.width <= 40 || plotRect.height <= 40) return;

    final minFreq = 125.0;
    final maxFreq = showEhf ? 16000.0 : 8000.0;
    final logMin = math.log(minFreq);
    final logMax = math.log(maxFreq);

    double xForFreq(num f) {
      final frac = ((math.log(f.toDouble()) - logMin) / (logMax - logMin)).clamp(0.0, 1.0);
      return plotRect.left + frac * plotRect.width;
    }

    double yForDb(double db) {
      final frac = ((db - _minDb) / (_maxDb - _minDb)).clamp(0.0, 1.0);
      return plotRect.top + frac * plotRect.height;
    }

    // 1. WHO Hearing Severity Shading Bands
    final bands = [
      (_minDb, 20.0, const Color(0xFFDCFCE7)),
      (20.0, 34.0, const Color(0xFFFEF9C3)),
      (34.0, 49.0, const Color(0xFFFFEDD5)),
      (49.0, 64.0, const Color(0xFFFEE2E2)),
      (64.0, 79.0, const Color(0xFFFECACA)),
      (79.0, _maxDb, const Color(0xFFFCA5A5)),
    ];
    for (final (y1Db, y2Db, color) in bands) {
      final top = yForDb(y1Db);
      final bottom = yForDb(y2Db);
      canvas.drawRect(
        Rect.fromLTRB(plotRect.left, top, plotRect.right, bottom),
        Paint()..color = color.withValues(alpha: 0.45),
      );
    }

    // 2. Gridlines (Horizontal dB HL)
    final gridPaint = Paint()
      ..color = const Color(0xFFCBD5E1)
      ..strokeWidth = 0.8;

    for (int db = -10; db <= 100; db += 10) {
      final y = yForDb(db.toDouble());
      canvas.drawLine(Offset(plotRect.left, y), Offset(plotRect.right, y), gridPaint);
      _drawText(
        canvas,
        '$db',
        Offset(4, y - 6),
        width: padLeft - 8,
        align: TextAlign.right,
      );
    }

    // 3. Vertical Frequency Gridlines
    final freqs = showEhf
        ? [125, 250, 500, 1000, 2000, 4000, 8000, 12500, 16000]
        : [125, 250, 500, 1000, 2000, 4000, 8000];
    for (final f in freqs) {
      final x = xForFreq(f);
      canvas.drawLine(Offset(x, plotRect.top), Offset(x, plotRect.bottom), gridPaint);
      final lbl = f >= 1000
          ? '${(f / 1000).toStringAsFixed(f % 1000 == 0 ? 0 : 1)}k'
          : '$f';
      _drawText(
        canvas,
        lbl,
        Offset(x - 16, plotRect.bottom + 6),
        width: 32,
        align: TextAlign.center,
      );
    }

    // Axis border
    canvas.drawRect(
      plotRect,
      Paint()
        ..color = const Color(0xFF64748B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    // 4. Plot Right Ear (OD - Red Circles)
    _drawEarSeries(
      canvas,
      {...rightThresholds, if (showEhf) ...rightEhf},
      AppTheme.rightEarRed,
      EarSide.right,
      xForFreq,
      yForDb,
    );

    // 5. Plot Left Ear (OS - Blue Crosses)
    _drawEarSeries(
      canvas,
      {...leftThresholds, if (showEhf) ...leftEhf},
      AppTheme.leftEarBlue,
      EarSide.left,
      xForFreq,
      yForDb,
    );
  }

  void _drawEarSeries(
    Canvas canvas,
    Map<int, double> data,
    Color color,
    EarSide side,
    double Function(num) xForFreq,
    double Function(double) yForDb,
  ) {
    if (data.isEmpty) return;
    final entries = data.entries.toList()..sort((a, b) => a.key.compareTo(b.key));
    final points = entries.map((e) => Offset(xForFreq(e.key), yForDb(e.value))).toList();

    if (points.length >= 2) {
      final path = Path()..moveTo(points.first.dx, points.first.dy);
      for (int i = 1; i < points.length; i++) {
        path.lineTo(points[i].dx, points[i].dy);
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2,
      );
    }

    final markerPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;

    for (final pt in points) {
      if (side == EarSide.right) {
        canvas.drawCircle(pt, 5.5, Paint()..color = Colors.white);
        canvas.drawCircle(pt, 5.5, markerPaint);
      } else {
        const r = 5.2;
        canvas.drawLine(Offset(pt.dx - r, pt.dy - r), Offset(pt.dx + r, pt.dy + r), markerPaint);
        canvas.drawLine(Offset(pt.dx - r, pt.dy + r), Offset(pt.dx + r, pt.dy - r), markerPaint);
      }
    }
  }

  void _drawText(
    Canvas canvas,
    String text,
    Offset offset, {
    required double width,
    required TextAlign align,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(
          color: AppTheme.textMuted,
          fontSize: 10,
          fontWeight: FontWeight.w600,
        ),
      ),
      textAlign: align,
      textDirection: TextDirection.ltr,
    )..layout(minWidth: width, maxWidth: width);
    tp.paint(canvas, offset);
  }

  @override
  bool shouldRepaint(covariant _AudiogramPainter oldDelegate) => true;
}
