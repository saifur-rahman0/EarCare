import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:ear_care_app/core/audio/stereo_audio_engine.dart';
import 'package:ear_care_app/core/models/clinical_models.dart';
import 'package:ear_care_app/core/services/session_scope.dart';
import 'package:ear_care_app/core/theme/app_theme.dart';
import 'package:ear_care_app/features/hearing/widgets/test_header_bar.dart';
import 'package:ear_care_app/features/hearing/widgets/test_progression_card.dart';

enum _PairPhase { idle, tone1, gap, tone2, awaitingAnswer }

class FrequencyTestScreen extends StatefulWidget {
  const FrequencyTestScreen({super.key});

  @override
  State<FrequencyTestScreen> createState() => _FrequencyTestScreenState();
}

class _FrequencyTestScreenState extends State<FrequencyTestScreen> {
  EarSide _activeEar = EarSide.left;
  bool _earInitialized = false;

  // --- Part A: Logarithmic Frequency Sweep (20 Hz -> 20,000 Hz) ---
  bool _sweeping = false;
  bool _isDemoSweep = false;
  bool _sweepReachedEnd = false;
  double _liveSweepHz = 20.0;
  double _sweepBaseDbfs = -34.0;
  int? _activeVerifyHz;
  Timer? _sweepTimer;

  // --- Part B: 2AFC Pitch Discrimination (650ms Tone1 + 800ms Gap + 650ms Tone2) ---
  static const int _maxJndTrials = 8;
  double _deltaHz = 32.0;
  bool _secondIsHigher = true;
  bool _pairGenerated = false;
  _PairPhase _pairPhase = _PairPhase.idle;
  int _correctStreak = 0;
  int _jndTrials = 0;
  final List<double> _reversals = [];
  String? _lastJndFeedback;
  bool? _lastJndCorrect;
  bool _jndCompleted = false;
  Timer? _phaseTimer1;
  Timer? _phaseTimer2;
  Timer? _phaseTimer3;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_earInitialized) return;
    _earInitialized = true;
    final session = SessionScope.of(context);
    final leftDone = session.leftHearing.maxAudibleHz != null &&
        session.leftHearing.pitchJndHz != null;
    final rightDone = session.rightHearing.maxAudibleHz != null &&
        session.rightHearing.pitchJndHz != null;
    if (leftDone && !rightDone) {
      _activeEar = EarSide.right;
    }
  }

  void _switchEar(EarSide ear) {
    _cancelAllTimers();
    StereoAudioEngine.instance.stop();
    setState(() {
      _activeEar = ear;
      _sweeping = false;
      _sweepReachedEnd = false;
      _liveSweepHz = 20.0;
    });
    _resetPartB();
  }

  @override
  void dispose() {
    _cancelAllTimers();
    StereoAudioEngine.instance.stop();
    super.dispose();
  }

  void _cancelAllTimers() {
    _sweepTimer?.cancel();
    _phaseTimer1?.cancel();
    _phaseTimer2?.cancel();
    _phaseTimer3?.cancel();
  }

  String _bandLabel(double hz) {
    if (hz < 60) return 'Sub-Bass (20–60 Hz)';
    if (hz < 250) return 'Bass Warmth (60–250 Hz)';
    if (hz < 2000) return 'Core Midrange (250–2,000 Hz)';
    if (hz < 6000) return 'Speech Clarity (2,000–6,000 Hz)';
    if (hz < 12000) return 'High Brilliance (6,000–12,000 Hz)';
    return 'Ultrasonic Edge (12,000–20,000 Hz)';
  }

  String _ageNormText(double maxHz) {
    if (maxHz >= 17000) return 'Matches healthy <25 yrs baseline (17–20 kHz)';
    if (maxHz >= 15000) return 'Matches typical 25–35 yrs range (15–17 kHz)';
    if (maxHz >= 13000) return 'Matches typical 35–45 yrs range (13–15 kHz)';
    if (maxHz >= 11000) return 'Matches typical 45–60 yrs range (11–13 kHz)';
    return 'Reduced upper extension (<11 kHz); verify with PTA / EHF';
  }

  String _jndGradeText(double jndHz) {
    if (jndHz <= 5.0) return 'Sharp Pitch Resolution (<= 5 Hz • Excellent)';
    if (jndHz <= 15.0) return 'Normal Adult Pitch Discrimination (5–15 Hz)';
    return 'Mildly Elevated Pitch Threshold (> 15 Hz)';
  }

  Future<void> _startSweep({bool demoOnly = false}) async {
    final session = SessionScope.of(context);
    _sweepTimer?.cancel();

    final startHz = demoOnly ? 250.0 : 20.0;
    final endHz = demoOnly ? 8000.0 : 20000.0;
    final durationSec = demoOnly ? 3.5 : 16.0;

    final wav = StereoAudioEngine.instance.buildLogSweepWav(
      startHz: startHz,
      endHz: endHz,
      durationSec: durationSec,
      baseDbfs: _sweepBaseDbfs,
      ear: _activeEar,
      calibration: session.calibration,
    );

    setState(() {
      _sweeping = true;
      _isDemoSweep = demoOnly;
      _sweepReachedEnd = false;
      _liveSweepHz = startHz;
    });

    await StereoAudioEngine.instance.playWavBytes(wav);

    final started = DateTime.now();
    final ratio = endHz / startHz;
    _sweepTimer = Timer.periodic(const Duration(milliseconds: 60), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      final elapsed = DateTime.now().difference(started).inMilliseconds / 1000.0;
      if (elapsed >= durationSec) {
        t.cancel();
        setState(() {
          _sweeping = false;
          _liveSweepHz = endHz;
          _sweepReachedEnd = !demoOnly;
        });
        return;
      }
      final instHz = startHz * math.pow(ratio, elapsed / durationSec);
      setState(() => _liveSweepHz = instHz);
    });
  }

  void _stopSweepAndRecordMax({double? explicitHz}) {
    _sweepTimer?.cancel();
    StereoAudioEngine.instance.stop();
    final recorded = (explicitHz ?? _liveSweepHz).roundToDouble();
    final session = SessionScope.of(context);
    final prof =
        _activeEar == EarSide.left ? session.leftHearing : session.rightHearing;
    prof.minAudibleHz ??= 25.0;
    prof.maxAudibleHz = recorded;
    session.notifyHearingUpdated();
    setState(() {
      _sweeping = false;
      _sweepReachedEnd = false;
      _liveSweepHz = recorded;
    });
  }

  Future<void> _playVerificationTone(int freqHz) async {
    StereoAudioEngine.instance.stop();
    setState(() => _activeVerifyHz = freqHz);
    final wav = StereoAudioEngine.instance.buildRawDbfsToneWav(
      freqHz: freqHz.toDouble(),
      dbfs: _sweepBaseDbfs,
      ear: _activeEar,
      durationMs: 900,
    );
    await StereoAudioEngine.instance.playWavBytes(wav);
    await Future.delayed(const Duration(milliseconds: 950));
    if (mounted) setState(() => _activeVerifyHz = null);
  }

  Future<void> _playExamplePitchPair() async {
    _cancelPitchTimers();
    final session = SessionScope.of(context);
    final wav = StereoAudioEngine.instance.buildPitchPairWav(
      freq1Hz: 1000.0,
      freq2Hz: 1150.0,
      dbHl: 50.0,
      ear: _activeEar,
      calibration: session.calibration,
      toneMs: 650,
      gapMs: 800,
    );
    _runPairPhaseAnimation(awaitAfter: false);
    await StereoAudioEngine.instance.playWavBytes(wav);
  }

  void _cancelPitchTimers() {
    _phaseTimer1?.cancel();
    _phaseTimer2?.cancel();
    _phaseTimer3?.cancel();
  }

  void _runPairPhaseAnimation({bool awaitAfter = true}) {
    _cancelPitchTimers();
    setState(() => _pairPhase = _PairPhase.tone1);
    _phaseTimer1 = Timer(const Duration(milliseconds: 650), () {
      if (mounted) setState(() => _pairPhase = _PairPhase.gap);
    });
    _phaseTimer2 = Timer(const Duration(milliseconds: 1450), () {
      if (mounted) setState(() => _pairPhase = _PairPhase.tone2);
    });
    _phaseTimer3 = Timer(const Duration(milliseconds: 2150), () {
      if (mounted) {
        setState(() {
          _pairPhase = awaitAfter ? _PairPhase.awaitingAnswer : _PairPhase.idle;
        });
      }
    });
  }

  Future<void> _playTestPitchPair({required bool replay}) async {
    final session = SessionScope.of(context);
    if (!replay || !_pairGenerated) {
      _secondIsHigher = math.Random().nextBool();
      _pairGenerated = true;
    }

    final f1 = _secondIsHigher ? 1000.0 : 1000.0 + _deltaHz;
    final f2 = _secondIsHigher ? 1000.0 + _deltaHz : 1000.0;

    final wav = StereoAudioEngine.instance.buildPitchPairWav(
      freq1Hz: f1,
      freq2Hz: f2,
      dbHl: 50.0,
      ear: _activeEar,
      calibration: session.calibration,
      toneMs: 650,
      gapMs: 800,
    );
    _runPairPhaseAnimation(awaitAfter: true);
    await StereoAudioEngine.instance.playWavBytes(wav);
  }

  void _answerPitchPair(bool userChoseSecondHigher) {
    if (_pairPhase != _PairPhase.awaitingAnswer) return;

    final correct = userChoseSecondHigher == _secondIsHigher;
    _jndTrials++;
    double nextDelta = _deltaHz;
    String feedback;

    if (correct) {
      _correctStreak++;
      if (_correctStreak >= 2) {
        _correctStreak = 0;
        _reversals.add(_deltaHz);
        nextDelta = (_deltaHz / 2.0).clamp(1.0, 64.0);
        feedback = 'Correct! Tightening pitch difference to ${nextDelta.round()} Hz.';
      } else {
        feedback = 'Correct! One more right at ${_deltaHz.round()} Hz to step down.';
      }
    } else {
      _correctStreak = 0;
      _reversals.add(_deltaHz);
      nextDelta = (_deltaHz * 2.0).clamp(1.0, 64.0);
      feedback = 'Not quite — widening pitch difference to ${nextDelta.round()} Hz.';
    }

    _deltaHz = nextDelta;
    _pairGenerated = false;

    final finished = _jndTrials >= _maxJndTrials || (correct && _deltaHz <= 1.0 && _jndTrials >= 5);
    if (finished) {
      final session = SessionScope.of(context);
      final prof =
          _activeEar == EarSide.left ? session.leftHearing : session.rightHearing;
      final jnd = _reversals.isNotEmpty
          ? _reversals.reduce((a, b) => a + b) / _reversals.length
          : _deltaHz;
      prof.pitchJndHz = jnd;
      session.notifyHearingUpdated();
    }

    setState(() {
      _lastJndCorrect = correct;
      _lastJndFeedback = feedback;
      _pairPhase = _PairPhase.idle;
      _jndCompleted = finished;
    });
  }

  void _resetPartB() {
    _cancelPitchTimers();
    StereoAudioEngine.instance.stop();
    setState(() {
      _deltaHz = 32.0;
      _jndTrials = 0;
      _correctStreak = 0;
      _reversals.clear();
      _pairGenerated = false;
      _pairPhase = _PairPhase.idle;
      _lastJndFeedback = null;
      _lastJndCorrect = null;
      _jndCompleted = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final session = SessionScope.of(context);
    final prof =
        _activeEar == EarSide.left ? session.leftHearing : session.rightHearing;
    final earColor =
        _activeEar == EarSide.left ? AppTheme.leftEarBlue : AppTheme.rightEarRed;

    return Scaffold(
      appBar: AppBar(title: const Text('Frequency & Pitch Discrimination')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 880),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  EarSelectorAndStopBar(
                    activeEar: _activeEar,
                    leftDone: session.leftHearing.maxAudibleHz != null &&
                        session.leftHearing.pitchJndHz != null,
                    rightDone: session.rightHearing.maxAudibleHz != null &&
                        session.rightHearing.pitchJndHz != null,
                    onEarChanged: _switchEar,
                  ),
                  const SizedBox(height: 14),
                  AnimatedEarWorkspace(
                    activeEar: _activeEar,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildPartACard(prof, earColor),
                        const SizedBox(height: 16),
                        _buildPartBCard(prof, earColor),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  TestProgressionCard(
                    testType: HearingTestType.frequencyTest,
                    activeEar: _activeEar,
                    onSwitchEar: _switchEar,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPartACard(EarHearingProfile prof, Color earColor) {
    final sweepProgress =
        (math.log(_liveSweepHz.clamp(20.0, 20000.0) / 20.0) / math.log(1000.0))
            .clamp(0.0, 1.0);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 15,
                  backgroundColor: earColor.withValues(alpha: 0.14),
                  child: Text(
                    'A',
                    style: TextStyle(fontWeight: FontWeight.w800, color: earColor),
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Audible Frequency Range (20 Hz → 20,000 Hz Sweep)',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                      color: AppTheme.navy,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF0F9FF),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFBAE6FD)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'How it works & Example:',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                      color: AppTheme.navy,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Pitch rises smoothly from deep bass (20 Hz) to a high whistle (20,000 Hz) at a gentle, distortion-free level. '
                    'Tap "Stop — Sound Faded Out" the instant the whistle disappears.',
                    style: TextStyle(fontSize: 12.2, color: AppTheme.textMuted, height: 1.4),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      SizedBox(
                        height: 38,
                        child: OutlinedButton.icon(
                          onPressed: _sweeping ? null : () => _startSweep(demoOnly: true),
                          icon: const Icon(Icons.play_circle_outline_rounded, size: 17),
                          label: const Text('Try 3.5s Example (250 Hz → 8 kHz)'),
                        ),
                      ),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          const Text('Level:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                          ChoiceChip(
                            label: const Text('Gentle (-34 dB)'),
                            selected: _sweepBaseDbfs == -34.0,
                            onSelected: _sweeping ? null : (_) => setState(() => _sweepBaseDbfs = -34.0),
                          ),
                          ChoiceChip(
                            label: const Text('Soft (-42 dB)'),
                            selected: _sweepBaseDbfs == -42.0,
                            onSelected: _sweeping ? null : (_) => setState(() => _sweepBaseDbfs = -42.0),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Fixed-height Frequency Display (Zero jitter via tabularFigures)
            Center(
              child: Column(
                children: [
                  Text(
                    '${_liveSweepHz.round()} Hz',
                    style: TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.w800,
                      color: earColor,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  SizedBox(
                    height: 20,
                    child: Text(
                      _isDemoSweep ? 'Demo Example Sweep Active...' : _bandLabel(_liveSweepHz),
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: sweepProgress,
                minHeight: 10,
                backgroundColor: const Color(0xFFE2E8F0),
                valueColor: AlwaysStoppedAnimation<Color>(earColor),
              ),
            ),
            const SizedBox(height: 4),
            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('20 Hz', style: TextStyle(fontSize: 10, color: AppTheme.textMuted)),
                Text('1 kHz', style: TextStyle(fontSize: 10, color: AppTheme.textMuted)),
                Text('4 kHz', style: TextStyle(fontSize: 10, color: AppTheme.textMuted)),
                Text('12 kHz', style: TextStyle(fontSize: 10, color: AppTheme.textMuted)),
                Text('20 kHz', style: TextStyle(fontSize: 10, color: AppTheme.textMuted)),
              ],
            ),
            const SizedBox(height: 14),

            // Fixed-Size Start / Stop Row
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(backgroundColor: earColor),
                      onPressed: _sweeping ? null : () => _startSweep(demoOnly: false),
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: Text(_sweeping && !_isDemoSweep ? 'Sweeping...' : 'Start 16s Sweep'),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: OutlinedButton.icon(
                      onPressed: _sweeping && !_isDemoSweep
                          ? () => _stopSweepAndRecordMax()
                          : null,
                      icon: const Icon(Icons.stop_circle_outlined),
                      label: const Text('Stop — Faded Out'),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Fixed-height confirmation slot (prevents shifting chips below!)
            Container(
              width: double.infinity,
              constraints: const BoxConstraints(minHeight: 58),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: _sweepReachedEnd ? const Color(0xFFF0FDFA) : const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _sweepReachedEnd ? AppTheme.teal : AppTheme.cardBorder,
                ),
              ),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 10,
                runSpacing: 8,
                children: [
                  Text(
                    _sweepReachedEnd
                        ? 'Sweep finished at 20,000 Hz! Heard all the way?'
                        : 'Single-Tone Verification & Manual Cutoff:',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                      color: AppTheme.navy,
                    ),
                  ),
                  SizedBox(
                    height: 36,
                    child: ElevatedButton.icon(
                      onPressed: () => _stopSweepAndRecordMax(explicitHz: 20000),
                      icon: const Icon(Icons.check_rounded, size: 16),
                      label: const Text('Record 20 kHz'),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [10000, 12000, 14000, 16000, 18000, 20000].map((hz) {
                final playingThis = _activeVerifyHz == hz;
                return SizedBox(
                  width: 96,
                  height: 38,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      backgroundColor: playingThis ? earColor.withValues(alpha: 0.12) : null,
                    ),
                    onPressed: () => _playVerificationTone(hz),
                    icon: Icon(
                      playingThis ? Icons.graphic_eq_rounded : Icons.volume_up_rounded,
                      size: 15,
                      color: earColor,
                    ),
                    label: Text('${hz ~/ 1000} kHz', style: const TextStyle(fontSize: 12)),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              children: [12000, 14000, 16000, 18000, 20000].map((hz) {
                return TextButton(
                  onPressed: () => _stopSweepAndRecordMax(explicitHz: hz.toDouble()),
                  child: Text('Save ${hz ~/ 1000} kHz'),
                );
              }).toList(),
            ),

            const Divider(height: 22),
            prof.maxAudibleHz != null
                ? ClinicalResultBadge(
                    text:
                        '${_activeEar.label} Cutoff: ${prof.maxAudibleHz!.round()} Hz • ${_ageNormText(prof.maxAudibleHz!)}',
                    color: AppTheme.maxFreqColor(prof.maxAudibleHz),
                    icon: Icons.check_circle_rounded,
                  )
                : Row(
                    children: [
                      const Icon(Icons.info_outline_rounded, color: AppTheme.textMuted, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Run the sweep or pure-tone check above to save ${_activeEar.label} upper cutoff.',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textMuted,
                            fontSize: 12.8,
                          ),
                        ),
                      ),
                    ],
                  ),
          ],
        ),
      ),
    );
  }

  Widget _buildPartBCard(EarHearingProfile prof, Color earColor) {
    final bool busyPlaying = _pairPhase == _PairPhase.tone1 ||
        _pairPhase == _PairPhase.gap ||
        _pairPhase == _PairPhase.tone2;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 15,
                  backgroundColor: AppTheme.navy.withValues(alpha: 0.12),
                  child: const Text(
                    'B',
                    style: TextStyle(fontWeight: FontWeight.w800, color: AppTheme.navy),
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Pitch Discrimination (JND at 1,000 Hz • 800 ms Gap)',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                      color: AppTheme.navy,
                    ),
                  ),
                ),
                Container(
                  width: 138,
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'T${_jndTrials.clamp(0, _maxJndTrials)}/$_maxJndTrials • Δf=${_deltaHz.round()}Hz',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 11.5,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.cardBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Example: 1,000 Hz (Tone 1)  ➜  0.8s Silent Gap  ➜  1,150 Hz (Tone 2)',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5, color: AppTheme.navy),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Each tone holds steady for 650 ms with a clear 800 ms pause between them. '
                    'In this example, Tone 2 is higher (+150 Hz). Normal adult resolution is ~2–5 Hz.',
                    style: TextStyle(fontSize: 12.2, color: AppTheme.textMuted, height: 1.4),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 38,
                    child: OutlinedButton.icon(
                      onPressed: busyPlaying ? null : _playExamplePitchPair,
                      icon: const Icon(Icons.music_note_rounded, size: 17),
                      label: const Text('Play Clear Example (1000 vs 1150 Hz)'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Live 3-Stage Sequence Indicator
            Row(
              children: [
                _phasePill('1. Tone 1 (650 ms)', _pairPhase == _PairPhase.tone1, earColor),
                const SizedBox(width: 6),
                _phasePill('800 ms Gap', _pairPhase == _PairPhase.gap, AppTheme.textMuted),
                const SizedBox(width: 6),
                _phasePill('2. Tone 2 (650 ms)', _pairPhase == _PairPhase.tone2, earColor),
              ],
            ),
            const SizedBox(height: 14),

            // Fixed Play + Replay Row (Buttons NEVER jump or appear/disappear)
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: SizedBox(
                    height: 48,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(backgroundColor: AppTheme.navy),
                      onPressed: busyPlaying || _jndCompleted
                          ? null
                          : () => _playTestPitchPair(replay: false),
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: Text('Play Test Pair (Δf=${_deltaHz.round()} Hz)'),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: OutlinedButton.icon(
                      onPressed: (!busyPlaying && _pairGenerated && !_jndCompleted)
                          ? () => _playTestPitchPair(replay: true)
                          : null,
                      icon: const Icon(Icons.replay_rounded, size: 18),
                      label: const Text('Replay'),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Fixed-Height 2AFC Answer Buttons
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 52,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(
                          color: _pairPhase == _PairPhase.awaitingAnswer
                              ? earColor
                              : AppTheme.cardBorder,
                          width: _pairPhase == _PairPhase.awaitingAnswer ? 1.8 : 1.0,
                        ),
                      ),
                      onPressed: _pairPhase == _PairPhase.awaitingAnswer
                          ? () => _answerPitchPair(false)
                          : null,
                      icon: const Icon(Icons.looks_one_outlined),
                      label: const Text('1st Tone Higher'),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SizedBox(
                    height: 52,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(
                          color: _pairPhase == _PairPhase.awaitingAnswer
                              ? earColor
                              : AppTheme.cardBorder,
                          width: _pairPhase == _PairPhase.awaitingAnswer ? 1.8 : 1.0,
                        ),
                      ),
                      onPressed: _pairPhase == _PairPhase.awaitingAnswer
                          ? () => _answerPitchPair(true)
                          : null,
                      icon: const Icon(Icons.looks_two_outlined),
                      label: const Text('2nd Tone Higher'),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Fixed-height Feedback Container (Zero jumping after answers)
            Container(
              width: double.infinity,
              height: 40,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              alignment: Alignment.centerLeft,
              decoration: BoxDecoration(
                color: _lastJndFeedback == null
                    ? const Color(0xFFF8FAFC)
                    : ((_lastJndCorrect ?? true)
                        ? const Color(0xFFF0FDF4)
                        : const Color(0xFFFFF7ED)),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                _lastJndFeedback ?? 'Press "Play Test Pair", listen carefully, then select which tone was higher.',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: _lastJndFeedback == null
                      ? AppTheme.textMuted
                      : ((_lastJndCorrect ?? true)
                          ? const Color(0xFF15803D)
                          : const Color(0xFFC2410C)),
                ),
              ),
            ),

            const Divider(height: 22),
            Row(
              children: [
                Expanded(
                  child: prof.pitchJndHz != null
                      ? Align(
                          alignment: Alignment.centerLeft,
                          child: ClinicalResultBadge(
                            text:
                                '${_activeEar.label} JND: ${prof.pitchJndHz!.toStringAsFixed(1)} Hz '
                                '(${(prof.pitchJndHz! / 10.0).toStringAsFixed(2)}%) • ${_jndGradeText(prof.pitchJndHz!)}',
                            color: AppTheme.jndColor(prof.pitchJndHz),
                            icon: Icons.check_circle_rounded,
                          ),
                        )
                      : Row(
                          children: [
                            const Icon(Icons.info_outline_rounded, color: AppTheme.textMuted, size: 18),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Complete $_maxJndTrials trials to calculate pitch resolution JND.',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.textMuted,
                                  fontSize: 12.8,
                                ),
                              ),
                            ),
                          ],
                        ),
                ),
                TextButton(
                  onPressed: _resetPartB,
                  child: const Text('Restart'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _phasePill(String label, bool active, Color activeColor) {
    return Expanded(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        height: 34,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        decoration: BoxDecoration(
          color: active ? activeColor : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(10),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: active ? Colors.white : AppTheme.textMuted,
          ),
        ),
      ),
    );
  }
}
