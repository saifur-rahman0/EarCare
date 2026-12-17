import 'dart:math' as math;
import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:ear_care_app/core/models/clinical_models.dart';

class ClinicalPdfGenerator {
  const ClinicalPdfGenerator._();

  static const PdfColor _navy = PdfColor.fromInt(0xFF0B1D3A);
  static const PdfColor _teal = PdfColor.fromInt(0xFF0D7377);
  static const PdfColor _muted = PdfColor.fromInt(0xFF475569);
  static const PdfColor _border = PdfColor.fromInt(0xFFCBD5E1);
  static const PdfColor _leftBlue = PdfColor.fromInt(0xFF2563EB);
  static const PdfColor _rightRed = PdfColor.fromInt(0xFFE63946);

  static String _asciiSafe(String s) {
    return s
        .replaceAll('\u2022', '|')
        .replaceAll('\u2014', '-')
        .replaceAll('\u2013', '-')
        .replaceAll('\u2264', '<=')
        .replaceAll('\u2265', '>=')
        .replaceAll('\u00B1', '+/-');
  }

  static Future<Uint8List> buildPdf(ClinicalSession session) async {
    final doc = pw.Document(
      title: 'EarCare Clinical Otoscopic & Audiology Report',
      author: 'EarCare Clinical Suite',
    );

    final now = DateTime.now();
    final timestamp =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')} '
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        footer: (context) => pw.Container(
          alignment: pw.Alignment.centerRight,
          margin: const pw.EdgeInsets.only(top: 8),
          child: pw.Text(
            'EarCare Clinical Screening Report | Page ${context.pageNumber} of ${context.pagesCount}',
            style: const pw.TextStyle(fontSize: 8.5, color: _muted),
          ),
        ),
        build: (context) => [
          // Title Banner
          pw.Container(
            padding: const pw.EdgeInsets.all(14),
            decoration: pw.BoxDecoration(
              color: _navy,
              borderRadius: pw.BorderRadius.circular(8),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'EarCare Clinical Diagnostic Report',
                      style: pw.TextStyle(
                        color: PdfColors.white,
                        fontSize: 16,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 3),
                    pw.Text(
                      'Otoscopic AI Recognition & Bilateral Headset Audiometry',
                      style: const pw.TextStyle(
                        color: PdfColor.fromInt(0xFF99F6E4),
                        fontSize: 9.5,
                      ),
                    ),
                  ],
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text(
                      'Date: $timestamp',
                      style: const pw.TextStyle(color: PdfColors.white, fontSize: 9),
                    ),
                    if (session.patientName.isNotEmpty || session.patientAge.isNotEmpty)
                      pw.Text(
                        'Patient: ${session.patientName.isEmpty ? "Anonymous" : session.patientName}'
                        '${session.patientAge.isEmpty ? "" : " (${session.patientAge} yrs)"}',
                        style: const pw.TextStyle(color: PdfColors.white, fontSize: 9),
                      ),
                  ],
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 12),

          // Calibration Metadata Bar
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: pw.BoxDecoration(
              color: const PdfColor.fromInt(0xFFF1F5F9),
              borderRadius: pw.BorderRadius.circular(6),
            ),
            child: pw.Text(
              'Calibration: ${session.calibration.headphoneType}  |  '
              '0 dB HL Anchor: ${session.calibration.zeroDbHlDbfsOffset.round()} dBFS  |  '
              'Stereo Check: ${session.calibration.stereoVerified ? "Verified" : "Preset"}  |  '
              'Sampling: 48,000 Hz PCM',
              style: const pw.TextStyle(fontSize: 8.5, color: _muted),
            ),
          ),
          pw.SizedBox(height: 16),

          // Section 1: Otoscopic AI Inspection
          if (session.hasAnyOtoscopic) ...[
            _sectionHeading('1. Otoscopic AI Inspection & Grad-CAM Attribution'),
            pw.SizedBox(height: 8),
            if (session.leftOtoscopic != null)
              _buildOtoscopicPdfBlock(session.leftOtoscopic!),
            if (session.rightOtoscopic != null) ...[
              pw.SizedBox(height: 8),
              _buildOtoscopicPdfBlock(session.rightOtoscopic!),
            ],
            pw.SizedBox(height: 14),
          ],

          // Section 2: Separate Left & Right Audiograms
          _sectionHeading('2. Separate Bilateral Pure-Tone Audiograms (Left & Right Ears)'),
          pw.SizedBox(height: 8),
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                child: _buildPdfAudiogramBox(
                  title: 'Left Ear (OS) - Blue X',
                  profile: session.leftHearing,
                  ear: EarSide.left,
                  accent: _leftBlue,
                ),
              ),
              pw.SizedBox(width: 12),
              pw.Expanded(
                child: _buildPdfAudiogramBox(
                  title: 'Right Ear (OD) - Red O',
                  profile: session.rightHearing,
                  ear: EarSide.right,
                  accent: _rightRed,
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 14),

          // Section 3: Speech, Noise, Frequency & EHF Table
          _sectionHeading('3. Comprehensive Auditory Metrics (Left vs. Right)'),
          pw.SizedBox(height: 8),
          _buildMetricsTable(session.leftHearing, session.rightHearing),
          pw.SizedBox(height: 14),

          // Section 4: Correlated Interpretation & Disclaimer
          _sectionHeading('4. Integrated Clinical Correlation'),
          pw.SizedBox(height: 6),
          pw.Container(
            width: double.infinity,
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: _border),
              borderRadius: pw.BorderRadius.circular(6),
            ),
            child: pw.Text(
              _asciiSafe(session.buildCorrelatedClinicalSummary()),
              style: const pw.TextStyle(fontSize: 9.5, color: _navy, lineSpacing: 3),
            ),
          ),
          pw.SizedBox(height: 12),
          pw.Container(
            width: double.infinity,
            padding: const pw.EdgeInsets.all(9),
            decoration: pw.BoxDecoration(
              color: const PdfColor.fromInt(0xFFFFFBEB),
              border: pw.Border.all(color: const PdfColor.fromInt(0xFFFDE68A)),
              borderRadius: pw.BorderRadius.circular(6),
            ),
            child: pw.Text(
              'Clinical Disclaimer: Consumer headphones vary in electro-acoustic sensitivity and '
              'cannot substitute for an ANSI/ISO calibrated clinical sound-booth audiometer or '
              'physical otolaryngology examination. If pain, discharge, sudden hearing drop, or '
              'asymmetric hearing loss is present, consult a licensed ENT specialist or audiologist.',
              style: const pw.TextStyle(fontSize: 8, color: _muted, lineSpacing: 2.5),
            ),
          ),
        ],
      ),
    );

    return doc.save();
  }

  static pw.Widget _sectionHeading(String text) {
    return pw.Container(
      padding: const pw.EdgeInsets.only(bottom: 4),
      decoration: const pw.BoxDecoration(
        border: pw.Border(bottom: pw.BorderSide(color: _teal, width: 1.5)),
      ),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: 12,
          fontWeight: pw.FontWeight.bold,
          color: _navy,
        ),
      ),
    );
  }

  static pw.Widget _buildOtoscopicPdfBlock(OtoscopicResult res) {
    final orig = pw.MemoryImage(res.originalImageBytes);
    final cam = pw.MemoryImage(res.gradcamImageBytes);
    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: _border),
        borderRadius: pw.BorderRadius.circular(6),
      ),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Column(
            children: [
              pw.Image(orig, width: 72, height: 72, fit: pw.BoxFit.cover),
              pw.SizedBox(height: 2),
              pw.Text('Original', style: const pw.TextStyle(fontSize: 7.5, color: _muted)),
            ],
          ),
          pw.SizedBox(width: 8),
          pw.Column(
            children: [
              pw.Image(cam, width: 72, height: 72, fit: pw.BoxFit.cover),
              pw.SizedBox(height: 2),
              pw.Text('Grad-CAM', style: const pw.TextStyle(fontSize: 7.5, color: _muted)),
            ],
          ),
          pw.SizedBox(width: 12),
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  '${res.ear.label}: ${res.predictedClass} (${res.urgency})',
                  style: pw.TextStyle(
                    fontSize: 10.5,
                    fontWeight: pw.FontWeight.bold,
                    color: _navy,
                  ),
                ),
                pw.SizedBox(height: 3),
                pw.Text(
                  'Confidence: ${(res.confidence * 100).toStringAsFixed(1)}%  |  '
                  'Shannon Entropy: ${res.shannonEntropy.toStringAsFixed(2)} bits (${res.uncertaintyLabel})  |  '
                  'Model: ${res.modelUsed}',
                  style: const pw.TextStyle(fontSize: 8.5, color: _teal),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  res.clinicalDescription,
                  style: const pw.TextStyle(fontSize: 8.5, color: _muted),
                ),
                pw.SizedBox(height: 3),
                pw.Text(
                  'Triage: ${res.triageRecommendation}',
                  style: const pw.TextStyle(fontSize: 8.5, color: _navy),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildPdfAudiogramBox({
    required String title,
    required EarHearingProfile profile,
    required EarSide ear,
    required PdfColor accent,
  }) {
    final thresholds = profile.combinedStandardThresholds;
    final ehf = profile.ehfThresholds;
    final showEhf = ehf.isNotEmpty;

    return pw.Container(
      padding: const pw.EdgeInsets.all(8),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: _border),
        borderRadius: pw.BorderRadius.circular(6),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            title,
            style: pw.TextStyle(
              fontSize: 10,
              fontWeight: pw.FontWeight.bold,
              color: accent,
            ),
          ),
          pw.SizedBox(height: 4),
          pw.SizedBox(
            width: 240,
            height: 145,
            child: pw.CustomPaint(
              size: const PdfPoint(240, 145),
              painter: (PdfGraphics canvas, PdfPoint size) {
                _paintVectorAudiogram(
                  canvas: canvas,
                  size: size,
                  data: {...thresholds, if (showEhf) ...ehf},
                  ear: ear,
                  accent: accent,
                  showEhf: showEhf,
                );
              },
            ),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            'PTA4: ${profile.pta4Average?.toStringAsFixed(1) ?? "-"} dB HL  |  '
            'Grade: ${_asciiSafe(profile.whoGrade)}',
            style: const pw.TextStyle(fontSize: 8, color: _navy),
          ),
        ],
      ),
    );
  }

  static void _paintVectorAudiogram({
    required PdfGraphics canvas,
    required PdfPoint size,
    required Map<int, double> data,
    required EarSide ear,
    required PdfColor accent,
    required bool showEhf,
  }) {
    const padL = 22.0;
    const padR = 8.0;
    const padB = 14.0;
    const padT = 8.0;
    final plotW = size.x - padL - padR;
    final plotH = size.y - padT - padB;

    const minDb = -10.0;
    const maxDb = 100.0;
    final minF = 125.0;
    final maxF = showEhf ? 16000.0 : 8000.0;
    final logMin = math.log(minF);
    final logMax = math.log(maxF);

    double xFor(num f) {
      final frac = ((math.log(f.toDouble()) - logMin) / (logMax - logMin)).clamp(0.0, 1.0);
      return padL + frac * plotW;
    }

    // PDF y=0 is bottom! So -10 dB HL is near top (padB + plotH), 100 dB HL is at padB
    double yFor(double db) {
      final frac = ((db - minDb) / (maxDb - minDb)).clamp(0.0, 1.0);
      return padB + (1.0 - frac) * plotH;
    }

    // Normal hearing band <= 20 dB HL (subtle green tint)
    canvas
      ..setFillColor(const PdfColor.fromInt(0xFFECFDF5))
      ..drawRect(padL, yFor(20.0), plotW, yFor(minDb) - yFor(20.0))
      ..fillPath();

    // Grid lines
    canvas
      ..setStrokeColor(const PdfColor.fromInt(0xFFE2E8F0))
      ..setLineWidth(0.5);
    for (int db = -10; db <= 100; db += 10) {
      final y = yFor(db.toDouble());
      canvas.drawLine(padL, y, padL + plotW, y);
    }
    final freqs = [125, 250, 500, 1000, 2000, 4000, 8000, if (showEhf) 16000];
    for (final f in freqs) {
      final x = xFor(f);
      canvas.drawLine(x, padB, x, padB + plotH);
    }
    canvas.strokePath();

    // Outer frame
    canvas
      ..setStrokeColor(const PdfColor.fromInt(0xFF64748B))
      ..setLineWidth(0.8)
      ..drawRect(padL, padB, plotW, plotH)
      ..strokePath();

    if (data.isEmpty) return;
    final sorted = data.entries.toList()..sort((a, b) => a.key.compareTo(b.key));
    final pts = sorted.map((e) => PdfPoint(xFor(e.key), yFor(e.value))).toList();

    canvas
      ..setStrokeColor(accent)
      ..setLineWidth(1.5);
    if (pts.length >= 2) {
      canvas.moveTo(pts.first.x, pts.first.y);
      for (int i = 1; i < pts.length; i++) {
        canvas.lineTo(pts[i].x, pts[i].y);
      }
      canvas.strokePath();
    }

    for (final p in pts) {
      if (ear == EarSide.right) {
        canvas
          ..setFillColor(PdfColors.white)
          ..drawEllipse(p.x, p.y, 3.2, 3.2)
          ..fillPath()
          ..setStrokeColor(accent)
          ..setLineWidth(1.4)
          ..drawEllipse(p.x, p.y, 3.2, 3.2)
          ..strokePath();
      } else {
        const r = 3.0;
        canvas
          ..setStrokeColor(accent)
          ..setLineWidth(1.4)
          ..drawLine(p.x - r, p.y - r, p.x + r, p.y + r)
          ..drawLine(p.x - r, p.y + r, p.x + r, p.y - r)
          ..strokePath();
      }
    }
  }

  static pw.Widget _buildMetricsTable(EarHearingProfile left, EarHearingProfile right) {
    String fmtMap(Map<int, double> m) {
      if (m.isEmpty) return 'Not tested';
      final entries = m.entries.toList()..sort((a, b) => a.key.compareTo(b.key));
      return entries.map((e) => '${e.key}Hz:${e.value.round()}dB').join(', ');
    }

    final rows = <List<String>>[
      ['Diagnostic Metric', 'Left Ear (OS)', 'Right Ear (OD)'],
      [
        'PTA4 Average (500-4k Hz)',
        left.pta4Average != null ? '${left.pta4Average!.toStringAsFixed(1)} dB HL' : 'Not tested',
        right.pta4Average != null ? '${right.pta4Average!.toStringAsFixed(1)} dB HL' : 'Not tested',
      ],
      ['WHO Hearing Grade', _asciiSafe(left.whoGrade), _asciiSafe(right.whoGrade)],
      ['Quick Screening', left.screeningStatus ?? 'Not tested', right.screeningStatus ?? 'Not tested'],
      ['Digits-in-Noise (DIN SRT)', left.dinClassification, right.dinClassification],
      ['Speech-in-Noise (SIN Loss)', left.sinClassification, right.sinClassification],
      [
        'Audible Frequency Cutoff',
        left.maxAudibleHz != null ? '${left.maxAudibleHz!.round()} Hz' : 'Not tested',
        right.maxAudibleHz != null ? '${right.maxAudibleHz!.round()} Hz' : 'Not tested',
      ],
      [
        'Pitch JND (at 1000 Hz)',
        left.pitchJndHz != null ? '${left.pitchJndHz!.toStringAsFixed(1)} Hz' : 'Not tested',
        right.pitchJndHz != null ? '${right.pitchJndHz!.toStringAsFixed(1)} Hz' : 'Not tested',
      ],
      [
        'Hughson-Westlake Reliability',
        left.hughsonReliable == null
            ? 'Not tested'
            : (left.hughsonReliable! ? 'Consistent (+/-5 dB)' : 'Retest Variance >5 dB'),
        right.hughsonReliable == null
            ? 'Not tested'
            : (right.hughsonReliable! ? 'Consistent (+/-5 dB)' : 'Retest Variance >5 dB'),
      ],
      ['Extended High-Freq (9-16k Hz)', fmtMap(left.ehfThresholds), fmtMap(right.ehfThresholds)],
    ];

    return pw.TableHelper.fromTextArray(
      data: rows,
      headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 8.5, color: PdfColors.white),
      headerDecoration: const pw.BoxDecoration(color: _navy),
      cellStyle: const pw.TextStyle(fontSize: 8, color: _navy),
      cellPadding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
      border: pw.TableBorder.all(color: _border, width: 0.6),
    );
  }
}
