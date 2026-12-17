import 'dart:typed_data';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:ear_care_app/core/theme/app_theme.dart';

class LiveCameraDialog extends StatefulWidget {
  final String earLabel;

  const LiveCameraDialog({super.key, required this.earLabel});

  @override
  State<LiveCameraDialog> createState() => _LiveCameraDialogState();
}

class _LiveCameraDialogState extends State<LiveCameraDialog> {
  List<CameraDescription> _cameras = const [];
  CameraController? _controller;
  int _selectedCameraIdx = 0;
  bool _loading = true;
  bool _capturing = false;
  bool _flashOn = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _initCameras();
  }

  Future<void> _initCameras() async {
    try {
      final cams = await availableCameras();
      if (!mounted) return;
      if (cams.isEmpty) {
        setState(() {
          _loading = false;
          _error = 'No live camera or USB otoscope detected on this device. Please use "Upload Image" instead.';
        });
        return;
      }
      _cameras = cams;
      // Prefer external or back camera if available
      final extIdx = cams.indexWhere(
        (c) => c.lensDirection == CameraLensDirection.external,
      );
      _selectedCameraIdx = extIdx >= 0 ? extIdx : 0;
      await _startController(_cameras[_selectedCameraIdx]);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error =
            'Live camera preview is unavailable on this platform ($e). Use "Upload Image" to select an otoscopic photo.';
      });
    }
  }

  Future<void> _startController(CameraDescription cam) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final prev = _controller;
    _controller = null;
    await prev?.dispose();

    final ctrl = CameraController(
      cam,
      ResolutionPreset.high,
      enableAudio: false,
    );
    try {
      await ctrl.initialize();
      if (!mounted) {
        await ctrl.dispose();
        return;
      }
      setState(() {
        _controller = ctrl;
        _loading = false;
        _flashOn = false;
      });
    } catch (e) {
      await ctrl.dispose();
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Failed to open camera "${cam.name}": $e';
      });
    }
  }

  Future<void> _switchCamera() async {
    if (_cameras.length < 2) return;
    _selectedCameraIdx = (_selectedCameraIdx + 1) % _cameras.length;
    await _startController(_cameras[_selectedCameraIdx]);
  }

  Future<void> _toggleFlash() async {
    final ctrl = _controller;
    if (ctrl == null || !ctrl.value.isInitialized) return;
    try {
      final next = !_flashOn;
      await ctrl.setFlashMode(next ? FlashMode.torch : FlashMode.off);
      if (mounted) setState(() => _flashOn = next);
    } catch (_) {
      // Flash not supported on webcams/USB otoscopes with built-in LEDs
    }
  }

  Future<void> _capture() async {
    final ctrl = _controller;
    if (ctrl == null || !ctrl.value.isInitialized || _capturing) return;
    setState(() => _capturing = true);
    try {
      final xfile = await ctrl.takePicture();
      final Uint8List bytes = await xfile.readAsBytes();
      if (mounted) Navigator.pop(context, bytes);
    } catch (e) {
      if (mounted) {
        setState(() {
          _capturing = false;
          _error = 'Capture failed: $e';
        });
      }
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 540, maxHeight: 620),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const Icon(Icons.videocam_rounded, color: AppTheme.teal),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Live Otoscope / Camera • ${widget.earLabel}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15.5,
                        color: AppTheme.navy,
                      ),
                    ),
                  ),
                  if (_cameras.length > 1)
                    IconButton(
                      tooltip: 'Switch Camera / USB Otoscope',
                      icon: const Icon(Icons.cameraswitch_rounded),
                      onPressed: _switchCamera,
                    ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.black,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: _loading
                      ? const Center(
                          child: CircularProgressIndicator(color: Colors.white),
                        )
                      : _error != null
                          ? Center(
                              child: Padding(
                                padding: const EdgeInsets.all(20),
                                child: Text(
                                  _error!,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(color: Colors.white70),
                                ),
                              ),
                            )
                          : Stack(
                              fit: StackFit.expand,
                              children: [
                                Center(child: CameraPreview(_controller!)),
                                // Speculum alignment circular reticle
                                Center(
                                  child: Container(
                                    width: 190,
                                    height: 190,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: const Color(0xFF5EEAD4)
                                            .withValues(alpha: 0.7),
                                        width: 2,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: _controller != null ? _toggleFlash : null,
                    icon: Icon(
                      _flashOn ? Icons.flash_on_rounded : Icons.flash_off_rounded,
                      size: 18,
                    ),
                    label: Text(_flashOn ? 'Light On' : 'Light'),
                  ),
                  const Spacer(),
                  ElevatedButton.icon(
                    onPressed: (_controller != null && !_capturing) ? _capture : null,
                    icon: const Icon(Icons.camera_alt_rounded, size: 18),
                    label: Text(_capturing ? 'Capturing...' : 'Capture Eardrum'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
