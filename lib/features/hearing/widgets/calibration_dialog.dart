import 'package:flutter/material.dart';
import 'package:ear_care_app/core/audio/stereo_audio_engine.dart';
import 'package:ear_care_app/core/models/clinical_models.dart';
import 'package:ear_care_app/core/services/session_scope.dart';
import 'package:ear_care_app/core/theme/app_theme.dart';

class CalibrationDialog extends StatefulWidget {
  const CalibrationDialog({super.key});

  @override
  State<CalibrationDialog> createState() => _CalibrationDialogState();
}

class _CalibrationDialogState extends State<CalibrationDialog> {
  late String _headphoneType;
  late double _anchorDbfs;
  bool _leftHeard = false;
  bool _rightHeard = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final cal = SessionScope.of(context).calibration;
    _headphoneType = cal.headphoneType;
    _anchorDbfs = cal.zeroDbHlDbfsOffset;
  }

  Future<void> _playStereoChime(EarSide ear) async {
    final wav = StereoAudioEngine.instance.buildRawDbfsToneWav(
      freqHz: 1000,
      dbfs: -28.0,
      ear: ear,
      durationMs: 650,
    );
    await StereoAudioEngine.instance.playWavBytes(wav);
    if (!mounted) return;
    setState(() {
      if (ear == EarSide.left) {
        _leftHeard = true;
      } else {
        _rightHeard = true;
      }
    });
  }

  Future<void> _playAnchorTone() async {
    final wav = StereoAudioEngine.instance.buildRawDbfsToneWav(
      freqHz: 1000,
      dbfs: _anchorDbfs,
      ear: EarSide.left,
      durationMs: 850,
    );
    await StereoAudioEngine.instance.playWavBytes(wav);
  }

  void _saveAndClose() {
    StereoAudioEngine.instance.stop();
    final session = SessionScope.of(context);
    session.calibration
      ..headphoneType = _headphoneType
      ..zeroDbHlDbfsOffset = _anchorDbfs
      ..stereoVerified = _leftHeard && _rightHeard
      ..isCalibrated = true;
    session.markCalibrationUpdated();
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const Icon(Icons.tune_rounded, color: AppTheme.teal, size: 24),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Headset & Acoustic Calibration',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.navy,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () {
                      StereoAudioEngine.instance.stop();
                      Navigator.pop(context);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                'Set device media volume to ~50% in a quiet room (<40 dBA) before calibrating your 1000 Hz 0 dB HL reference.',
                style: TextStyle(fontSize: 12.5, color: AppTheme.textMuted, height: 1.4),
              ),
              const Divider(height: 22),

              // 1. Headphone Type
              const Text(
                '1. Headphone Profile (Sensitivity Trim)',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: AppTheme.navy),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: ['In-Ear Earbuds', 'Over-Ear Headphones', 'Studio Monitor'].map((type) {
                  final selected = _headphoneType == type;
                  return ChoiceChip(
                    label: Text(type),
                    selected: selected,
                    onSelected: (_) => setState(() => _headphoneType = type),
                    selectedColor: AppTheme.teal.withValues(alpha: 0.16),
                    labelStyle: TextStyle(
                      color: selected ? AppTheme.teal : AppTheme.textDark,
                      fontWeight: FontWeight.w600,
                      fontSize: 12.5,
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),

              // 2. Stereo L/R Check
              const Text(
                '2. Stereo Channel Orientation Check (48 kHz Isolated)',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: AppTheme.navy),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(
                          color: _leftHeard ? AppTheme.leftEarBlue : AppTheme.cardBorder,
                          width: _leftHeard ? 1.8 : 1.0,
                        ),
                      ),
                      onPressed: () => _playStereoChime(EarSide.left),
                      icon: Icon(
                        _leftHeard ? Icons.check_circle_rounded : Icons.volume_up_rounded,
                        color: AppTheme.leftEarBlue,
                        size: 18,
                      ),
                      label: const Text('Test Left'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(
                          color: _rightHeard ? AppTheme.rightEarRed : AppTheme.cardBorder,
                          width: _rightHeard ? 1.8 : 1.0,
                        ),
                      ),
                      onPressed: () => _playStereoChime(EarSide.right),
                      icon: Icon(
                        _rightHeard ? Icons.check_circle_rounded : Icons.volume_up_rounded,
                        color: AppTheme.rightEarRed,
                        size: 18,
                      ),
                      label: const Text('Test Right'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // 3. Biological 1000 Hz 0 dB HL Anchor
              const Text(
                '3. 1000 Hz Reference Anchor (0 dB HL Baseline)',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: AppTheme.navy),
              ),
              const SizedBox(height: 4),
              Text(
                'Adjust until a 1000 Hz tone is barely audible (${_anchorDbfs.round()} dBFS), or keep standard preset (-68 dBFS).',
                style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
              ),
              Slider(
                value: _anchorDbfs.clamp(-85.0, -45.0),
                min: -85.0,
                max: -45.0,
                divisions: 40,
                activeColor: AppTheme.teal,
                label: '${_anchorDbfs.round()} dBFS',
                onChanged: (v) => setState(() => _anchorDbfs = v),
              ),
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: _playAnchorTone,
                    icon: const Icon(Icons.play_arrow_rounded, size: 18),
                    label: const Text('Play 1000 Hz'),
                  ),
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: () => setState(() => _anchorDbfs = -68.0),
                    child: const Text('Reset -68 dBFS'),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _saveAndClose,
                  icon: const Icon(Icons.check_rounded),
                  label: const Text('Save Calibration & Continue'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
