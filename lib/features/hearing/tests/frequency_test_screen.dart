import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:ear_care_app/core/audio/stereo_audio_engine.dart';
import 'package:ear_care_app/core/models/clinical_models.dart';
import 'package:ear_care_app/core/services/session_scope.dart';
import 'package:ear_care_app/core/theme/app_theme.dart';
import 'package:ear_care_app/features/hearing/widgets/test_header_bar.dart';

class FrequencyTestScreen extends StatefulWidget {
  const FrequencyTestScreen({super.key});

  @override
  State<FrequencyTestScreen> createState() => _FrequencyTestScreenState();
}

class _FrequencyTestScreenState extends State<FrequencyTestScreen> {
  EarSide _activeEar = EarSide.left;

  // Part A: Log sweep 20 Hz -> 20,000 Hz over 12 seconds
  bool _sweeping = false;
  double _liveSweepHz = 20.0;
  Timer? _sweepTimer;

  // Part B: 2AFC Pitch JND at 1000 Hz
  double _deltaHz = 32.0;
  bool _secondIsHigher = true;
  bool _playingPair = false;
  int _correctStreak = 0;
  int _jndTrials = 0;
  final List<double> _reversals = [];

  @override
  void dispose() {
    _sweepTimer?.cancel();
    StereoAudioEngine.instance.stop();
    super.dispose();
  }

  Future<void> _startSweep() async {
    final session = SessionScope.of(context);
    _sweepTimer?.cancel();
    const durationSec = 12.0;
    final wav = StereoAudioEngine.instance.buildLogSweepWav(
      startHz: 20.0,
      endHz: 20000.0,
      durationSec: durationSec,
      dbHl: 50.0,
      ear: _activeEar,
      calibration: session.calibration,
    );
    setState(() {
      _sweeping = true;
      _liveSweepHz = 20.0;
    });
    await StereoAudioEngine.instance.playWavBytes(wav);

    final started = DateTime.now();
    _sweepTimer = Timer.periodic(const Duration(milliseconds: 80), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      final elapsed = DateTime.now().difference(started).inMilliseconds / 1000.0;
      if (elapsed >= durationSec) {
        t.cancel();
        setState(() {
          _sweeping = false;
          _liveSweepHz = 20000.0;
        });
        return;
      }
      final instHz = 20.0 * math.pow(1000.0, elapsed / durationSec);
      setState(() => _liveSweepHz = instHz);
    });
  }

  void _stopSweepAndRecordMax() {
    _sweepTimer?.cancel();
    StereoAudioEngine.instance.stop();
    final session = SessionScope.of(context);
    final prof =
        _activeEar == EarSide.left ? session.leftHearing : session.rightHearing;
    prof.minAudibleHz ??= 25.0;
    prof.maxAudibleHz = _liveSweepHz.roundToDouble();
    session.notifyHearingUpdated();
    setState(() => _sweeping = false);
  }

  Future<void> _playPitchPair() async {
    final session = SessionScope.of(context);
    _secondIsHigher = math.Random().nextBool();
    final f1 = _secondIsHigher ? 1000.0 : 1000.0 + _deltaHz;
    final f2 = _secondIsHigher ? 1000.0 + _deltaHz : 1000.0;

    setState(() => _playingPair = true);
    final wav = StereoAudioEngine.instance.buildPitchPairWav(
      freq1Hz: f1,
      freq2Hz: f2,
      dbHl: 50.0,
      ear: _activeEar,
      calibration: session.calibration,
    );
    await StereoAudioEngine.instance.playWavBytes(wav);
    await Future.delayed(const Duration(milliseconds: 1200));
    if (mounted) setState(() => _playingPair = false);
  }

  void _answerPitchPair(bool userChoseSecondHigher) {
    final correct = userChoseSecondHigher == _secondIsHigher;
    _jndTrials++;

    if (correct) {
      _correctStreak++;
      if (_correctStreak >= 2) {
        _correctStreak = 0;
        _reversals.add(_deltaHz);
        _deltaHz = (_deltaHz / 2.0).clamp(1.0, 64.0);
      }
    } else {
      _correctStreak = 0;
      _reversals.add(_deltaHz);
      _deltaHz = (_deltaHz * 2.0).clamp(1.0, 64.0);
    }

    if (_jndTrials >= 8 || _deltaHz <= 1.0) {
      final session = SessionScope.of(context);
      final prof =
          _activeEar == EarSide.left ? session.leftHearing : session.rightHearing;
      final jnd = _reversals.isNotEmpty
          ? _reversals.reduce((a, b) => a + b) / _reversals.length
          : _deltaHz;
      prof.pitchJndHz = jnd;
      session.notifyHearingUpdated();
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final session = SessionScope.of(context);
    final prof =
        _activeEar == EarSide.left ? session.leftHearing : session.rightHearing;
    final earColor =
        _activeEar == EarSide.left ? AppTheme.leftEarBlue : AppTheme.rightEarRed;

    return Scaffold(
      appBar: AppBar(title: const Text('Frequency & Pitch Discrimination Test')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 820),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  EarSelectorAndStopBar(
                    activeEar: _activeEar,
                    leftDone: session.leftHearing.maxAudibleHz != null &&
                        session.leftHearing.pitchJndHz != null,
                    rightDone: session.rightHearing.maxAudibleHz != null &&
                        session.rightHearing.pitchJndHz != null,
                    onEarChanged: (ear) {
                      _sweepTimer?.cancel();
                      setState(() {
                        _activeEar = ear;
                        _sweeping = false;
                        _deltaHz = 32.0;
                        _jndTrials = 0;
                        _correctStreak = 0;
                        _reversals.clear();
                      });
                    },
                  ),
                  const SizedBox(height: 12),

                  // Part A: Log Frequency Sweep
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Part A: Logarithmic Frequency Sweep (20 Hz → 20,000 Hz)',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                              color: AppTheme.navy,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Start the sweep at 50 dB HL and tap "Stop — Sound Became Inaudible" as soon as you can no longer hear the rising pitch.',
                            style: TextStyle(fontSize: 12.5, color: AppTheme.textMuted),
                          ),
                          const SizedBox(height: 14),
                          Center(
                            child: Text(
                              '${_liveSweepHz.round()} Hz',
                              style: TextStyle(
                                fontSize: 32,
                                fontWeight: FontWeight.w800,
                                color: earColor,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            alignment: WrapAlignment.center,
                            children: [
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(backgroundColor: earColor),
                                onPressed: _sweeping ? null : _startSweep,
                                icon: const Icon(Icons.play_arrow_rounded),
                                label: const Text('Start 20 Hz–20 kHz Sweep'),
                              ),
                              OutlinedButton.icon(
                                onPressed: _sweeping ? _stopSweepAndRecordMax : null,
                                icon: const Icon(Icons.stop_circle_outlined),
                                label: const Text('Stop — Sound Became Inaudible'),
                              ),
                            ],
                          ),
                          if (prof.maxAudibleHz != null) ...[
                            const SizedBox(height: 12),
                            Text(
                              '${_activeEar.label} Upper Audible Cutoff: ${prof.maxAudibleHz!.round()} Hz',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: earColor,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Part B: 2AFC Pitch JND
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Part B: Pitch Discrimination (2AFC JND around 1000 Hz) • Δf = ${_deltaHz.toStringAsFixed(0)} Hz',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                              color: AppTheme.navy,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Two tones play back-to-back at 50 dB HL. Select which tone had the higher pitch (normal adult JND ≈ 2–5 Hz).',
                            style: TextStyle(fontSize: 12.5, color: AppTheme.textMuted),
                          ),
                          const SizedBox(height: 14),
                          Center(
                            child: ElevatedButton.icon(
                              onPressed: _playingPair ? null : _playPitchPair,
                              icon: const Icon(Icons.music_note_rounded),
                              label: Text(_playingPair ? 'Playing Pair...' : 'Play Tone Pair'),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () => _answerPitchPair(false),
                                  child: const Text('1st Tone Higher'),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () => _answerPitchPair(true),
                                  child: const Text('2nd Tone Higher'),
                                ),
                              ),
                            ],
                          ),
                          if (prof.pitchJndHz != null) ...[
                            const SizedBox(height: 12),
                            Text(
                              '${_activeEar.label} Pitch JND: ${prof.pitchJndHz!.toStringAsFixed(1)} Hz '
                              '(${(prof.pitchJndHz! / 10.0).toStringAsFixed(2)}%)',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: earColor,
                              ),
                            ),
                          ],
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
}
