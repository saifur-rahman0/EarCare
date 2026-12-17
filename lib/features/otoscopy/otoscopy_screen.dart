import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:ear_care_app/core/models/clinical_models.dart';
import 'package:ear_care_app/core/services/otoscopic_api_service.dart';
import 'package:ear_care_app/core/services/session_scope.dart';
import 'package:ear_care_app/core/theme/app_theme.dart';
import 'package:ear_care_app/features/hearing/hearing_hub_screen.dart';
import 'package:ear_care_app/features/otoscopy/widgets/live_camera_dialog.dart';
import 'package:ear_care_app/features/otoscopy/widgets/otoscopic_result_card.dart';
import 'package:ear_care_app/features/report/report_screen.dart';

class OtoscopyScreen extends StatefulWidget {
  final OtoscopicApiService apiService;

  const OtoscopyScreen({
    super.key,
    this.apiService = const OtoscopicApiService(),
  });

  @override
  State<OtoscopyScreen> createState() => _OtoscopyScreenState();
}

class _OtoscopyScreenState extends State<OtoscopyScreen> {
  final ImagePicker _picker = ImagePicker();

  Uint8List? _leftImageBytes;
  String _leftFilename = 'left_ear.jpg';
  Uint8List? _rightImageBytes;
  String _rightFilename = 'right_ear.jpg';

  BackendHealthStatus? _health;
  bool _checkingHealth = true;
  bool _analyzing = false;
  String? _errorMsg;
  BilateralPredictionResponse? _latestBridge;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_checkingHealth && _health == null) {
      _refreshHealth();
    }
  }

  Future<void> _refreshHealth() async {
    final session = SessionScope.of(context);
    setState(() => _checkingHealth = true);
    final status = await widget.apiService.checkHealth(session.backendUrl);
    if (!mounted) return;
    setState(() {
      _health = status;
      _checkingHealth = false;
    });
  }

  Future<void> _pickFromGallery(EarSide side) async {
    try {
      final XFile? picked = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 95,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      setState(() {
        _errorMsg = null;
        if (side == EarSide.left) {
          _leftImageBytes = bytes;
          _leftFilename = picked.name;
        } else {
          _rightImageBytes = bytes;
          _rightFilename = picked.name;
        }
      });
    } catch (e) {
      if (mounted) {
        setState(() => _errorMsg = 'Could not pick image: $e');
      }
    }
  }

  Future<void> _captureFromLiveCamera(EarSide side) async {
    final Uint8List? captured = await showDialog<Uint8List>(
      context: context,
      builder: (_) => LiveCameraDialog(earLabel: side.label),
    );
    if (captured == null || !mounted) return;
    setState(() {
      _errorMsg = null;
      if (side == EarSide.left) {
        _leftImageBytes = captured;
        _leftFilename = 'left_capture.jpg';
      } else {
        _rightImageBytes = captured;
        _rightFilename = 'right_capture.jpg';
      }
    });
  }

  Future<void> _runInference() async {
    if (_leftImageBytes == null && _rightImageBytes == null) {
      setState(() => _errorMsg = 'Please upload or capture at least one ear image first.');
      return;
    }
    final session = SessionScope.of(context);
    setState(() {
      _analyzing = true;
      _errorMsg = null;
    });

    try {
      if (_leftImageBytes != null && _rightImageBytes != null) {
        final res = await widget.apiService.predictBilateral(
          baseUrl: session.backendUrl,
          leftBytes: _leftImageBytes,
          leftFilename: _leftFilename,
          rightBytes: _rightImageBytes,
          rightFilename: _rightFilename,
          modelName: session.selectedModel,
        );
        if (res.left != null) session.setOtoscopicResult(res.left!);
        if (res.right != null) session.setOtoscopicResult(res.right!);
        if (!mounted) return;
        setState(() {
          _latestBridge = res;
          _analyzing = false;
        });
      } else if (_leftImageBytes != null) {
        final res = await widget.apiService.predictSingleEar(
          baseUrl: session.backendUrl,
          imageBytes: _leftImageBytes!,
          filename: _leftFilename,
          ear: EarSide.left,
          modelName: session.selectedModel,
        );
        session.setOtoscopicResult(res);
        if (!mounted) return;
        setState(() {
          _latestBridge = BilateralPredictionResponse(
            left: res,
            overallUrgency: res.urgency,
            suggestionHeadline: res.urgencyLevel > 0
                ? 'Recommended Next Step: Headset Hearing Screening'
                : 'Baseline Hearing Wellness Check Recommended',
            suggestionRationale: res.hearingBridgeReason,
            recommendedTests: res.recommendedHearingTests,
          );
          _analyzing = false;
        });
      } else if (_rightImageBytes != null) {
        final res = await widget.apiService.predictSingleEar(
          baseUrl: session.backendUrl,
          imageBytes: _rightImageBytes!,
          filename: _rightFilename,
          ear: EarSide.right,
          modelName: session.selectedModel,
        );
        session.setOtoscopicResult(res);
        if (!mounted) return;
        setState(() {
          _latestBridge = BilateralPredictionResponse(
            right: res,
            overallUrgency: res.urgency,
            suggestionHeadline: res.urgencyLevel > 0
                ? 'Recommended Next Step: Headset Hearing Screening'
                : 'Baseline Hearing Wellness Check Recommended',
            suggestionRationale: res.hearingBridgeReason,
            recommendedTests: res.recommendedHearingTests,
          );
          _analyzing = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _analyzing = false;
        _errorMsg =
            'AI diagnosis request failed. Ensure FastAPI backend is running at ${session.backendUrl}.\nDetails: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = SessionScope.of(context);
    final isWide = MediaQuery.of(context).size.width >= 820;

    final leftResult = session.leftOtoscopic;
    final rightResult = session.rightOtoscopic;
    final hasResults = leftResult != null || rightResult != null;
    final topFinding = session.highestUrgencyOtoscopic;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Otoscopic Ear Disease Test'),
        actions: [
          if (hasResults)
            TextButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ReportScreen()),
                );
              },
              icon: const Icon(Icons.picture_as_pdf_rounded, size: 18),
              label: const Text('Report'),
            ),
        ],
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
                  _buildServerAndModelBar(session),
                  const SizedBox(height: 14),

                  // Ear Input Cards (Left + Right)
                  if (isWide)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: _EarCaptureCard(
                            side: EarSide.left,
                            imageBytes: _leftImageBytes,
                            onUpload: () => _pickFromGallery(EarSide.left),
                            onLiveCamera: () => _captureFromLiveCamera(EarSide.left),
                            onClear: () => setState(() => _leftImageBytes = null),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: _EarCaptureCard(
                            side: EarSide.right,
                            imageBytes: _rightImageBytes,
                            onUpload: () => _pickFromGallery(EarSide.right),
                            onLiveCamera: () => _captureFromLiveCamera(EarSide.right),
                            onClear: () => setState(() => _rightImageBytes = null),
                          ),
                        ),
                      ],
                    )
                  else ...[
                    _EarCaptureCard(
                      side: EarSide.left,
                      imageBytes: _leftImageBytes,
                      onUpload: () => _pickFromGallery(EarSide.left),
                      onLiveCamera: () => _captureFromLiveCamera(EarSide.left),
                      onClear: () => setState(() => _leftImageBytes = null),
                    ),
                    const SizedBox(height: 12),
                    _EarCaptureCard(
                      side: EarSide.right,
                      imageBytes: _rightImageBytes,
                      onUpload: () => _pickFromGallery(EarSide.right),
                      onLiveCamera: () => _captureFromLiveCamera(EarSide.right),
                      onClear: () => setState(() => _rightImageBytes = null),
                    ),
                  ],

                  if (_errorMsg != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF2F2),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFFCA5A5)),
                      ),
                      child: Text(
                        _errorMsg!,
                        style: const TextStyle(color: Color(0xFF991B1B), fontSize: 13),
                      ),
                    ),
                  ],

                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _analyzing ? null : _runInference,
                      icon: _analyzing
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.biotech_rounded),
                      label: Text(
                        _analyzing
                            ? 'Running Deep Learning Inference & Grad-CAM...'
                            : 'Analyze Otoscopic Images',
                      ),
                    ),
                  ),

                  if (hasResults) ...[
                    const SizedBox(height: 24),
                    const Text(
                      'AI Otoscopic Diagnosis & Grad-CAM Explainability',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.navy,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (isWide && leftResult != null && rightResult != null)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: OtoscopicResultCard(result: leftResult)),
                          const SizedBox(width: 14),
                          Expanded(child: OtoscopicResultCard(result: rightResult)),
                        ],
                      )
                    else ...[
                      if (leftResult != null) ...[
                        OtoscopicResultCard(result: leftResult),
                        const SizedBox(height: 12),
                      ],
                      if (rightResult != null) ...[
                        OtoscopicResultCard(result: rightResult),
                        const SizedBox(height: 12),
                      ],
                    ],

                    // Post-Otoscopic Hearing Test Suggestion Card
                    const SizedBox(height: 16),
                    _buildPostOtoscopyHearingBridge(
                      context,
                      headline: _latestBridge?.suggestionHeadline ??
                          'Recommended Next Step: Headset Hearing Test',
                      rationale: _latestBridge?.suggestionRationale ??
                          topFinding?.hearingBridgeReason ??
                          'Complete a Left & Right headset hearing assessment to pair with your eardrum inspection.',
                      recommendedTests: _latestBridge?.recommendedTests ??
                          topFinding?.recommendedHearingTests ??
                          const [
                            'Pure Tone Audiometry (PTA)',
                            'Online Hearing Test',
                          ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildServerAndModelBar(ClinicalSession session) {
    final online = _health?.isOnline ?? false;
    final available = (_health?.availableModels.isNotEmpty ?? false)
        ? _health!.availableModels
        : const ['ensemble', 'efficientnet', 'densenet', 'resnet50'];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 10,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  online ? Icons.cloud_done_rounded : Icons.cloud_off_rounded,
                  color: online ? const Color(0xFF16A34A) : const Color(0xFFDC2626),
                  size: 20,
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _checkingHealth
                          ? 'Checking AI Backend...'
                          : online
                              ? 'AI Backend Connected (${_health!.device.toUpperCase()})'
                              : 'AI Backend Offline',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: AppTheme.navy,
                      ),
                    ),
                    Text(
                      session.backendUrl,
                      style: const TextStyle(fontSize: 11.5, color: AppTheme.textMuted),
                    ),
                  ],
                ),
                IconButton(
                  tooltip: 'Retry Connection',
                  icon: const Icon(Icons.refresh_rounded, size: 19),
                  onPressed: _refreshHealth,
                ),
              ],
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Model: ',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                ),
                DropdownButton<String>(
                  value: available.contains(session.selectedModel)
                      ? session.selectedModel
                      : available.first,
                  underline: const SizedBox.shrink(),
                  items: available.map((m) {
                    final label = m == 'ensemble'
                        ? 'Weighted Ensemble (Best)'
                        : m.toUpperCase();
                    return DropdownMenuItem(value: m, child: Text(label));
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setState(() => session.selectedModel = val);
                    }
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPostOtoscopyHearingBridge(
    BuildContext context, {
    required String headline,
    required String rationale,
    required List<String> recommendedTests,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0B1D3A), Color(0xFF0D7377)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.headphones_rounded, color: Color(0xFF5EEAD4)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  headline,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            rationale,
            style: const TextStyle(
              color: Color(0xFFE2E8F0),
              fontSize: 13.5,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: recommendedTests.map((testName) {
              return Chip(
                backgroundColor: Colors.white.withValues(alpha: 0.15),
                side: BorderSide.none,
                label: Text(
                  testName,
                  style: const TextStyle(
                    color: Color(0xFF99F6E4),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 12,
            runSpacing: 10,
            children: [
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF14B8A6),
                  foregroundColor: const Color(0xFF06282C),
                ),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => HearingHubScreen(
                        suggestedTestNames: recommendedTests,
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                label: const Text('Proceed to Recommended Hearing Test'),
              ),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white54),
                ),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const ReportScreen()),
                  );
                },
                icon: const Icon(Icons.picture_as_pdf_rounded, size: 18),
                label: const Text('Open Clinical Report'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EarCaptureCard extends StatelessWidget {
  final EarSide side;
  final Uint8List? imageBytes;
  final VoidCallback onUpload;
  final VoidCallback onLiveCamera;
  final VoidCallback onClear;

  const _EarCaptureCard({
    required this.side,
    required this.imageBytes,
    required this.onUpload,
    required this.onLiveCamera,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final earColor =
        side == EarSide.left ? AppTheme.leftEarBlue : AppTheme.rightEarRed;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 14,
                  backgroundColor: earColor.withValues(alpha: 0.14),
                  child: Text(
                    side == EarSide.left ? 'L' : 'R',
                    style: TextStyle(
                      color: earColor,
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    side.label,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      color: AppTheme.navy,
                    ),
                  ),
                ),
                if (imageBytes != null)
                  IconButton(
                    tooltip: 'Clear Image',
                    icon: const Icon(Icons.delete_outline_rounded, size: 20),
                    onPressed: onClear,
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              height: 180,
              width: double.infinity,
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: imageBytes != null ? earColor : AppTheme.cardBorder,
                  width: imageBytes != null ? 1.6 : 1.0,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: imageBytes != null
                  ? Image.memory(imageBytes!, fit: BoxFit.cover)
                  : const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.add_a_photo_outlined, size: 38, color: Color(0xFF94A3B8)),
                        SizedBox(height: 8),
                        Text(
                          'Upload otoscope photo or capture live',
                          style: TextStyle(fontSize: 12.5, color: AppTheme.textMuted),
                        ),
                      ],
                    ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onUpload,
                    icon: const Icon(Icons.photo_library_outlined, size: 17),
                    label: const Text('Upload'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onLiveCamera,
                    icon: const Icon(Icons.videocam_outlined, size: 17),
                    label: const Text('Live Cam'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
