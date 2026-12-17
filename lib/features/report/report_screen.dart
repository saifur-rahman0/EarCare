import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'package:ear_care_app/core/models/clinical_models.dart';
import 'package:ear_care_app/core/services/session_scope.dart';
import 'package:ear_care_app/core/theme/app_theme.dart';
import 'package:ear_care_app/features/hearing/widgets/test_header_bar.dart';
import 'package:ear_care_app/features/report/services/clinical_pdf_generator.dart';
import 'package:ear_care_app/features/report/widgets/audiogram_chart.dart';

class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key});

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  late TextEditingController _nameCtrl;
  late TextEditingController _ageCtrl;
  bool _showOverlay = false;
  bool _exporting = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final session = SessionScope.of(context);
    _nameCtrl = TextEditingController(text: session.patientName);
    _ageCtrl = TextEditingController(text: session.patientAge);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _ageCtrl.dispose();
    super.dispose();
  }

  Future<void> _exportPdf({required bool shareMode}) async {
    final session = SessionScope.of(context);
    session.updatePatientInfo(name: _nameCtrl.text, age: _ageCtrl.text);
    setState(() => _exporting = true);
    try {
      final bytes = await ClinicalPdfGenerator.buildPdf(session);
      if (shareMode) {
        await Printing.sharePdf(
          bytes: bytes,
          filename: 'EarCare_Clinical_Report.pdf',
        );
      } else {
        await Printing.layoutPdf(
          name: 'EarCare_Clinical_Report.pdf',
          onLayout: (_) async => bytes,
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('PDF generation error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = SessionScope.of(context);
    final isWide = MediaQuery.of(context).size.width >= 900;

    final leftChart = AudiogramChart(
      title: 'Left Ear (OS) Audiograph',
      leftThresholds: session.leftHearing.combinedStandardThresholds,
      leftEhfThresholds: session.leftHearing.ehfThresholds,
    );
    final rightChart = AudiogramChart(
      title: 'Right Ear (OD) Audiograph',
      rightThresholds: session.rightHearing.combinedStandardThresholds,
      rightEhfThresholds: session.rightHearing.ehfThresholds,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Audiographs & Clinical PDF Report'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1120),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Patient Info + Export Actions
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Report Header & PDF Export',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15.5,
                              color: AppTheme.navy,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 12,
                            runSpacing: 10,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              SizedBox(
                                width: 240,
                                child: TextField(
                                  controller: _nameCtrl,
                                  onChanged: (v) =>
                                      session.updatePatientInfo(name: v),
                                  decoration: const InputDecoration(
                                    labelText: 'Patient Name (Optional)',
                                    border: OutlineInputBorder(),
                                    isDense: true,
                                  ),
                                ),
                              ),
                              SizedBox(
                                width: 140,
                                child: TextField(
                                  controller: _ageCtrl,
                                  onChanged: (v) =>
                                      session.updatePatientInfo(age: v),
                                  decoration: const InputDecoration(
                                    labelText: 'Age (Years)',
                                    border: OutlineInputBorder(),
                                    isDense: true,
                                  ),
                                ),
                              ),
                              ElevatedButton.icon(
                                onPressed: _exporting
                                    ? null
                                    : () => _exportPdf(shareMode: false),
                                icon: _exporting
                                    ? const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Icon(Icons.picture_as_pdf_rounded),
                                label: Text(
                                  _exporting
                                      ? 'Generating PDF...'
                                      : 'Download / Print PDF',
                                ),
                              ),
                              OutlinedButton.icon(
                                onPressed: _exporting
                                    ? null
                                    : () => _exportPdf(shareMode: true),
                                icon: const Icon(Icons.share_rounded, size: 18),
                                label: const Text('Share PDF'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Separate Left & Right Audiographs
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Expanded(
                        child: Text(
                          'Separate Ear Audiographs (ISO / WHO Standard)',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.navy,
                          ),
                        ),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text('Overlay', style: TextStyle(fontSize: 12.5)),
                          Switch(
                            value: _showOverlay,
                            activeThumbColor: AppTheme.teal,
                            onChanged: (v) => setState(() => _showOverlay = v),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  if (isWide)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: leftChart),
                        const SizedBox(width: 14),
                        Expanded(child: rightChart),
                      ],
                    )
                  else ...[
                    leftChart,
                    const SizedBox(height: 12),
                    rightChart,
                  ],

                  if (_showOverlay) ...[
                    const SizedBox(height: 12),
                    AudiogramChart(
                      title: 'Combined Binaural Overlay (Left vs. Right)',
                      leftThresholds:
                          session.leftHearing.combinedStandardThresholds,
                      rightThresholds:
                          session.rightHearing.combinedStandardThresholds,
                      leftEhfThresholds: session.leftHearing.ehfThresholds,
                      rightEhfThresholds: session.rightHearing.ehfThresholds,
                    ),
                  ],

                  const SizedBox(height: 16),
                  _buildMetricsSummaryCard(session),
                  const SizedBox(height: 16),

                  // Correlated Clinical Interpretation
                  Card(
                    color: const Color(0xFFF0F9FF),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.medical_information_rounded, color: AppTheme.navy),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Integrated Otoscopic + Audiometric Correlation',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 15,
                                    color: AppTheme.navy,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            session.buildCorrelatedClinicalSummary(),
                            style: const TextStyle(
                              fontSize: 13.5,
                              color: AppTheme.textDark,
                              height: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMetricsSummaryCard(ClinicalSession session) {
    final l = session.leftHearing;
    final r = session.rightHearing;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Left vs. Right Ear Diagnostic Summary',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 15.5,
                color: AppTheme.navy,
              ),
            ),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columns: const [
                  DataColumn(label: Text('Diagnostic Metric')),
                  DataColumn(label: Text('Left Ear (OS)')),
                  DataColumn(label: Text('Right Ear (OD)')),
                ],
                rows: [
                  _row(
                    'Otoscopic AI',
                    session.leftOtoscopic?.predictedClass ?? 'Pending',
                    session.rightOtoscopic?.predictedClass ?? 'Pending',
                    leftColor: AppTheme.otoscopicClassColor(session.leftOtoscopic?.predictedClass),
                    rightColor: AppTheme.otoscopicClassColor(session.rightOtoscopic?.predictedClass),
                  ),
                  _row(
                    'PTA4 Average',
                    l.pta4Average != null ? '${l.pta4Average!.toStringAsFixed(1)} dB HL' : '-',
                    r.pta4Average != null ? '${r.pta4Average!.toStringAsFixed(1)} dB HL' : '-',
                    leftColor: AppTheme.hearingDbColor(l.pta4Average),
                    rightColor: AppTheme.hearingDbColor(r.pta4Average),
                  ),
                  _row(
                    'WHO Grade',
                    l.whoGrade,
                    r.whoGrade,
                    leftColor: AppTheme.hearingDbColor(l.pta4Average),
                    rightColor: AppTheme.hearingDbColor(r.pta4Average),
                  ),
                  _row(
                    'Quick Screening',
                    l.screeningStatus ?? '-',
                    r.screeningStatus ?? '-',
                    leftColor: AppTheme.screeningColor(l.screeningStatus),
                    rightColor: AppTheme.screeningColor(r.screeningStatus),
                  ),
                  _row(
                    'Digits-in-Noise (DIN)',
                    l.dinClassification,
                    r.dinClassification,
                    leftColor: AppTheme.dinColor(l.dinSrtDbSnr),
                    rightColor: AppTheme.dinColor(r.dinSrtDbSnr),
                  ),
                  _row(
                    'Speech-in-Noise (SIN)',
                    l.sinClassification,
                    r.sinClassification,
                    leftColor: AppTheme.sinColor(l.sinSnrLossDb),
                    rightColor: AppTheme.sinColor(r.sinSnrLossDb),
                  ),
                  _row(
                    'Upper Frequency Cutoff',
                    l.maxAudibleHz != null ? '${l.maxAudibleHz!.round()} Hz' : '-',
                    r.maxAudibleHz != null ? '${r.maxAudibleHz!.round()} Hz' : '-',
                    leftColor: AppTheme.maxFreqColor(l.maxAudibleHz),
                    rightColor: AppTheme.maxFreqColor(r.maxAudibleHz),
                  ),
                  _row(
                    'Pitch JND (1 kHz)',
                    l.pitchJndHz != null ? '${l.pitchJndHz!.toStringAsFixed(1)} Hz' : '-',
                    r.pitchJndHz != null ? '${r.pitchJndHz!.toStringAsFixed(1)} Hz' : '-',
                    leftColor: AppTheme.jndColor(l.pitchJndHz),
                    rightColor: AppTheme.jndColor(r.pitchJndHz),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  DataRow _row(
    String label,
    String left,
    String right, {
    Color leftColor = AppTheme.resultMuted,
    Color rightColor = AppTheme.resultMuted,
  }) {
    final leftPending = left == '-' || left == 'Pending' || left == 'Not Measured';
    final rightPending = right == '-' || right == 'Pending' || right == 'Not Measured';
    return DataRow(
      cells: [
        DataCell(Text(label, style: const TextStyle(fontWeight: FontWeight.w600))),
        DataCell(
          leftPending
              ? Text(left, style: const TextStyle(color: AppTheme.textMuted))
              : ClinicalResultBadge(compact: true, text: left, color: leftColor),
        ),
        DataCell(
          rightPending
              ? Text(right, style: const TextStyle(color: AppTheme.textMuted))
              : ClinicalResultBadge(compact: true, text: right, color: rightColor),
        ),
      ],
    );
  }
}
