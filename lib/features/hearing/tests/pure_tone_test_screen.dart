import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:ear_care_app/core/audio/audiology_constants.dart';
import 'package:ear_care_app/core/audio/stereo_audio_engine.dart';
import 'package:ear_care_app/core/models/clinical_models.dart';
import 'package:ear_care_app/core/services/session_scope.dart';
import 'package:ear_care_app/core/theme/app_theme.dart';
import 'package:ear_care_app/features/hearing/widgets/test_header_bar.dart';
import 'package:ear_care_app/features/hearing/widgets/test_progression_card.dart';

enum PureToneMode { pta, ehf, hughsonWestlake }

class PureToneTestScreen extends StatefulWidget {
  final PureToneMode mode;

  const PureToneTestScreen({super.key, required this.mode});

  @override
  State<PureToneTestScreen> createState() => _PureToneTestScreenState();
}

class _PureToneTestScreenState extends State<PureToneTestScreen> {
  EarSide _activeEar = EarSide.left;
  bool _earInitialized = false;
  int _freqIdx = 0;
  double _currentDbHl = 30.0;
  bool _isPlaying = false;
  String _statusText = 'Press "Play Pulsed Tone" and lower volume until barely audible.';

  // Hughson-Westlake automated staircase state
  bool _hwRunning = false;
  bool _hwFamiliarized = false;
  bool _hwAwaitingResponse = false;
  bool _hwLastWasDescending = false;
  final Map<int, int> _hwAscHits = {};
  final Map<int, int> _hwAscTotal = {};
  int? _first1kHzThreshold;
  Timer? _hwTimer;

  List<int> get _frequencies {
    switch (widget.mode) {
      case PureToneMode.pta:
        return AudiologyConstants.ptaFrequencies;
      case PureToneMode.ehf:
        return AudiologyConstants.ehfFrequencies;
      case PureToneMode.hughsonWestlake:
        return AudiologyConstants.hughsonWestlakeOrder;
    }
  }

  String get _screenTitle {
    switch (widget.mode) {
      case PureToneMode.pta:
        return 'Pure Tone Audiometry (PTA)';
      case PureToneMode.ehf:
        return 'Extended High-Frequency (9–16 kHz)';
      case PureToneMode.hughsonWestlake:
        return 'Modified Hughson-Westlake Test';
    }
  }

  HearingTestType get _testType {
    switch (widget.mode) {
      case PureToneMode.pta:
        return HearingTestType.pureToneAudiometry;
      case PureToneMode.ehf:
        return HearingTestType.extendedHighFrequency;
      case PureToneMode.hughsonWestlake:
        return HearingTestType.modifiedHughsonWestlake;
    }
  }

  double get _minDb => widget.mode == PureToneMode.ehf ? 0.0 : -10.0;
  double get _maxDb => widget.mode == PureToneMode.ehf ? 85.0 : 90.0;

  @override
  void initState() {
    super.initState();
    _currentDbHl = widget.mode == PureToneMode.ehf ? 40.0 : 30.0;
    if (widget.mode == PureToneMode.hughsonWestlake) {
      _statusText = 'Press "Start Staircase" and tap "I Hear It" whenever you hear a beep.';
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_earInitialized) return;
    _earInitialized = true;
    final session = SessionScope.of(context);
    final leftCount = _targetMap(session.leftHearing).length;
    final rightCount = _targetMap(session.rightHearing).length;
    final needed = _frequencies.toSet().length;
    if (leftCount >= needed && rightCount < needed) {
      _activeEar = EarSide.right;
    }
  }

  void _switchEar(EarSide ear) {
    _hwTimer?.cancel();
    StereoAudioEngine.instance.stop();
    setState(() {
      _activeEar = ear;
      _freqIdx = 0;
      _hwRunning = false;
      _hwAwaitingResponse = false;
      _isPlaying = false;
      _currentDbHl = widget.mode == PureToneMode.ehf ? 40.0 : 30.0;
      _statusText = widget.mode == PureToneMode.hughsonWestlake
          ? 'Switched to ${ear.label}. Press "Start Staircase" when ready.'
          : 'Switched to ${ear.label}. Play tone & adjust slider to threshold.';
    });
  }

  @override
  void dispose() {
    _hwTimer?.cancel();
    StereoAudioEngine.instance.stop();
    super.dispose();
  }

  EarHearingProfile _profile(ClinicalSession session, EarSide side) =>
      side == EarSide.left ? session.leftHearing : session.rightHearing;

  Map<int, double> _targetMap(EarHearingProfile prof) {
    switch (widget.mode) {
      case PureToneMode.pta:
        return prof.ptaThresholds;
      case PureToneMode.ehf:
        return prof.ehfThresholds;
      case PureToneMode.hughsonWestlake:
        return prof.hughsonThresholds;
    }
  }

  Future<void> _playCurrentTone({bool pulsed = true}) async {
    final session = SessionScope.of(context);
    final freq = _frequencies[_freqIdx];
    setState(() {
      _isPlaying = true;
      _statusText = 'Playing $freq Hz at ${_currentDbHl.round()} dB HL (${_activeEar.label})';
    });
    final wav = StereoAudioEngine.instance.buildPureToneWav(
      freqHz: freq.toDouble(),
      dbHl: _currentDbHl,
      ear: _activeEar,
      calibration: session.calibration,
      pulsed: pulsed,
    );
    await StereoAudioEngine.instance.playWavBytes(wav);
    await Future.delayed(const Duration(milliseconds: 1150));
    if (mounted) {
      setState(() => _isPlaying = false);
    }
  }

  void _saveManualThreshold() {
    final session = SessionScope.of(context);
    final prof = _profile(session, _activeEar);
    final freq = _frequencies[_freqIdx];
    _targetMap(prof)[freq] = _currentDbHl;
    session.notifyHearingUpdated();

    setState(() {
      _statusText = 'Saved $freq Hz = ${_currentDbHl.round()} dB HL for ${_activeEar.label}.';
      if (_freqIdx < _frequencies.length - 1) {
        _freqIdx++;
        _currentDbHl = widget.mode == PureToneMode.ehf ? 40.0 : 35.0;
      }
    });
  }

  void _startHughsonWestlake() {
    _hwTimer?.cancel();
    setState(() {
      _hwRunning = true;
      _freqIdx = 0;
      _currentDbHl = 30.0;
      _hwFamiliarized = false;
      _hwLastWasDescending = false;
      _hwAscHits.clear();
      _hwAscTotal.clear();
      _first1kHzThreshold = null;
      _statusText = 'Running ASHA Up-5 / Down-10 dB staircase on ${_activeEar.label}...';
    });
    _scheduleNextHwTrial();
  }

  void _stopHughsonWestlake() {
    _hwTimer?.cancel();
    StereoAudioEngine.instance.stop();
    setState(() {
      _hwRunning = false;
      _hwAwaitingResponse = false;
      _statusText = 'Hughson-Westlake paused. Press "Start / Resume" to continue.';
    });
  }

  void _scheduleNextHwTrial() {
    if (!_hwRunning || !mounted) return;
    final jitterMs = 700 + math.Random().nextInt(900);
    setState(() {
      _hwAwaitingResponse = false;
      _statusText = 'Listen carefully (${_frequencies[_freqIdx]} Hz)...';
    });
    _hwTimer = Timer(Duration(milliseconds: jitterMs), () async {
      if (!_hwRunning || !mounted) return;
      final session = SessionScope.of(context);
      final freq = _frequencies[_freqIdx];
      final wav = StereoAudioEngine.instance.buildPureToneWav(
        freqHz: freq.toDouble(),
        dbHl: _currentDbHl,
        ear: _activeEar,
        calibration: session.calibration,
        pulsed: true,
      );
      setState(() {
        _hwAwaitingResponse = true;
        _isPlaying = true;
        _statusText = 'Presenting $freq Hz @ ${_currentDbHl.round()} dB HL — respond below.';
      });
      await StereoAudioEngine.instance.playWavBytes(wav);

      _hwTimer = Timer(const Duration(milliseconds: 2400), () {
        if (!_hwRunning || !_hwAwaitingResponse || !mounted) return;
        _handleHwResponse(heard: false);
      });
    });
  }

  void _handleHwResponse({required bool heard}) {
    _hwTimer?.cancel();
    StereoAudioEngine.instance.stop();
    if (!_hwRunning || !mounted) return;

    final session = SessionScope.of(context);
    final prof = _profile(session, _activeEar);
    final lvl = _currentDbHl.round();

    setState(() {
      _hwAwaitingResponse = false;
      _isPlaying = false;
    });

    if (!_hwFamiliarized) {
      if (heard) {
        _hwFamiliarized = true;
        _hwLastWasDescending = true;
        _currentDbHl = (_currentDbHl - 10.0).clamp(_minDb, _maxDb);
        _scheduleNextHwTrial();
      } else {
        if (_currentDbHl >= _maxDb) {
          _lockHwFrequencyThreshold(prof, session, _maxDb);
        } else {
          _currentDbHl = (_currentDbHl + 20.0).clamp(_minDb, _maxDb);
          _scheduleNextHwTrial();
        }
      }
      return;
    }

    if (!_hwLastWasDescending) {
      _hwAscTotal[lvl] = (_hwAscTotal[lvl] ?? 0) + 1;
      if (heard) {
        _hwAscHits[lvl] = (_hwAscHits[lvl] ?? 0) + 1;
      }
      final hits = _hwAscHits[lvl] ?? 0;
      final total = _hwAscTotal[lvl] ?? 0;
      if (hits >= 2 && total <= 4) {
        _lockHwFrequencyThreshold(prof, session, lvl.toDouble());
        return;
      }
    }

    if (heard) {
      _hwLastWasDescending = true;
      _currentDbHl = (_currentDbHl - 10.0).clamp(_minDb, _maxDb);
      if (_currentDbHl == _minDb && lvl == _minDb.round()) {
        _lockHwFrequencyThreshold(prof, session, _minDb);
        return;
      }
    } else {
      _hwLastWasDescending = false;
      if (_currentDbHl >= _maxDb) {
        _lockHwFrequencyThreshold(prof, session, _maxDb);
        return;
      }
      _currentDbHl = (_currentDbHl + 5.0).clamp(_minDb, _maxDb);
    }
    _scheduleNextHwTrial();
  }

  void _lockHwFrequencyThreshold(
    EarHearingProfile prof,
    ClinicalSession session,
    double thresholdDb,
  ) {
    final freq = _frequencies[_freqIdx];
    if (freq == 1000 && _freqIdx == 0) {
      _first1kHzThreshold = thresholdDb.round();
    } else if (freq == 1000 && _freqIdx == 4 && _first1kHzThreshold != null) {
      prof.hughsonReliable = (thresholdDb.round() - _first1kHzThreshold!).abs() <= 5;
    }
    prof.hughsonThresholds[freq] = thresholdDb;
    session.notifyHearingUpdated();

    if (_freqIdx < _frequencies.length - 1) {
      setState(() {
        _freqIdx++;
        _currentDbHl = 30.0;
        _hwFamiliarized = false;
        _hwLastWasDescending = false;
        _hwAscHits.clear();
        _hwAscTotal.clear();
        _statusText = 'Locked $freq Hz @ ${thresholdDb.round()} dB HL. Next: ${_frequencies[_freqIdx]} Hz.';
      });
      _scheduleNextHwTrial();
    } else {
      setState(() {
        _hwRunning = false;
        _hwAwaitingResponse = false;
        _statusText =
            'Completed for ${_activeEar.label}! PTA4: ${prof.pta4Average?.toStringAsFixed(1) ?? "-"} dB HL.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = SessionScope.of(context);
    final leftProf = session.leftHearing;
    final rightProf = session.rightHearing;
    final activeProf = _profile(session, _activeEar);
    final activeMap = _targetMap(activeProf);
    final freq = _frequencies[_freqIdx];
    final earColor =
        _activeEar == EarSide.left ? AppTheme.leftEarBlue : AppTheme.rightEarRed;

    return Scaffold(
      appBar: AppBar(title: Text(_screenTitle)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 920),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  EarSelectorAndStopBar(
                    activeEar: _activeEar,
                    leftDone: _targetMap(leftProf).length >= _frequencies.toSet().length,
                    rightDone: _targetMap(rightProf).length >= _frequencies.toSet().length,
                    onEarChanged: _switchEar,
                  ),
                  const SizedBox(height: 12),

                  AnimatedEarWorkspace(
                    activeEar: _activeEar,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Fixed-Size Frequency Tile Grid (Zero reflow when threshold saved!)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.mode == PureToneMode.ehf
                                ? 'Extended High Frequencies (48 kHz • ISO 389-5/8)'
                                : 'Test Frequencies (Hz)',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                              color: AppTheme.navy,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: List.generate(_frequencies.length, (i) {
                              final f = _frequencies[i];
                              final recorded = activeMap[f];
                              final selected = i == _freqIdx;
                              final label = f >= 1000
                                  ? '${(f / 1000).toStringAsFixed(f % 1000 == 0 ? 0 : 1)} kHz'
                                  : '$f Hz';
                              final sub = recorded != null ? '${recorded.round()} dB' : '-- dB';
                              return SizedBox(
                                width: 88,
                                height: 50,
                                child: OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                                    backgroundColor: selected
                                        ? earColor.withValues(alpha: 0.14)
                                        : const Color(0xFFF8FAFC),
                                    side: BorderSide(
                                      color: selected ? earColor : AppTheme.cardBorder,
                                      width: selected ? 1.8 : 1.0,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  onPressed: _hwRunning
                                      ? null
                                      : () => setState(() {
                                            _freqIdx = i;
                                            _currentDbHl = recorded ??
                                                (widget.mode == PureToneMode.ehf ? 40.0 : 30.0);
                                          }),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        label,
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w800,
                                          color: selected ? earColor : AppTheme.navy,
                                        ),
                                      ),
                                      Text(
                                        sub,
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w700,
                                          color: recorded != null
                                              ? AppTheme.hearingDbColor(recorded)
                                              : AppTheme.textMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Fixed-Layout Stimulus Control Card (Zero jumping!)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '$freq Hz',
                                      style: TextStyle(
                                        fontSize: 28,
                                        fontWeight: FontWeight.w800,
                                        color: earColor,
                                        fontFeatures: const [FontFeature.tabularFigures()],
                                      ),
                                    ),
                                    Text(
                                      'RETSPL Offset: +${AudiologyConstants.retsplOffsetDb(freq.toDouble()).toStringAsFixed(1)} dB',
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                width: 112,
                                height: 48,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: AppTheme.navy.withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Text(
                                  '${_currentDbHl.round()} dB HL',
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.navy,
                                    fontFeatures: [FontFeature.tabularFigures()],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          // Fixed-height status container prevents vertical shifts
                          Container(
                            height: 42,
                            alignment: Alignment.center,
                            child: Text(
                              _statusText,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.textDark,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),

                          if (widget.mode == PureToneMode.hughsonWestlake) ...[
                            SizedBox(
                              width: double.infinity,
                              height: 48,
                              child: ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _hwRunning ? AppTheme.textMuted : AppTheme.teal,
                                ),
                                onPressed: _hwRunning ? _stopHughsonWestlake : _startHughsonWestlake,
                                icon: Icon(_hwRunning ? Icons.pause_rounded : Icons.play_arrow_rounded),
                                label: Text(
                                  _hwRunning
                                      ? 'Pause Staircase'
                                      : 'Start Automated Up-5 / Down-10 dB Staircase',
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: SizedBox(
                                    height: 54,
                                    child: ElevatedButton.icon(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: const Color(0xFF16A34A),
                                      ),
                                      onPressed: (_hwRunning && _hwAwaitingResponse)
                                          ? () => _handleHwResponse(heard: true)
                                          : null,
                                      icon: const Icon(Icons.check_rounded),
                                      label: const Text('I Hear It'),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: SizedBox(
                                    height: 54,
                                    child: OutlinedButton.icon(
                                      onPressed: (_hwRunning && _hwAwaitingResponse)
                                          ? () => _handleHwResponse(heard: false)
                                          : null,
                                      icon: const Icon(Icons.hearing_disabled_rounded),
                                      label: const Text('Not Heard'),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ] else ...[
                            Slider(
                              value: _currentDbHl.clamp(_minDb, _maxDb),
                              min: _minDb,
                              max: _maxDb,
                              divisions: ((_maxDb - _minDb) / 5).round(),
                              activeColor: earColor,
                              label: '${_currentDbHl.round()} dB HL',
                              onChanged: (v) => setState(() => _currentDbHl = v),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                Expanded(
                                  child: SizedBox(
                                    height: 48,
                                    child: OutlinedButton(
                                      onPressed: () {
                                        setState(() {
                                          _currentDbHl = (_currentDbHl - 5).clamp(_minDb, _maxDb);
                                        });
                                        _playCurrentTone();
                                      },
                                      child: const Text('-5 dB'),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  flex: 2,
                                  child: SizedBox(
                                    height: 48,
                                    child: ElevatedButton.icon(
                                      style: ElevatedButton.styleFrom(backgroundColor: earColor),
                                      onPressed: _isPlaying ? null : () => _playCurrentTone(),
                                      icon: const Icon(Icons.volume_up_rounded, size: 19),
                                      label: Text(_isPlaying ? 'Playing...' : 'Play Tone'),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: SizedBox(
                                    height: 48,
                                    child: OutlinedButton(
                                      onPressed: () {
                                        setState(() {
                                          _currentDbHl = (_currentDbHl + 5).clamp(_minDb, _maxDb);
                                        });
                                        _playCurrentTone();
                                      },
                                      child: const Text('+5 dB'),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            SizedBox(
                              width: double.infinity,
                              height: 48,
                              child: ElevatedButton.icon(
                                onPressed: _saveManualThreshold,
                                icon: const Icon(Icons.save_alt_rounded),
                                label: Text('Save Threshold (${_currentDbHl.round()} dB HL)'),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Fixed-Presence Summary Card with Color-Coded Clinical Status
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Recorded Summary • ${_activeEar.label}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppTheme.navy,
                            ),
                          ),
                          const SizedBox(height: 8),
                          if (activeMap.isEmpty)
                            const Text(
                              'No thresholds saved for this ear yet.',
                              style: TextStyle(fontSize: 12.5, color: AppTheme.textMuted),
                            )
                          else
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: activeMap.entries.map((e) {
                                final c = AppTheme.hearingDbColor(e.value);
                                return ClinicalResultBadge(
                                  compact: true,
                                  text: '${e.key} Hz: ${e.value.round()} dB',
                                  color: c,
                                );
                              }).toList(),
                            ),
                          if (activeProf.pta4Average != null ||
                              (widget.mode == PureToneMode.ehf && activeMap.isNotEmpty) ||
                              (widget.mode == PureToneMode.hughsonWestlake &&
                                  activeProf.hughsonReliable != null)) ...[
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                if (activeProf.pta4Average != null)
                                  ClinicalResultBadge(
                                    text:
                                        'PTA4: ${activeProf.pta4Average!.toStringAsFixed(1)} dB HL • ${activeProf.whoGrade}',
                                    color: AppTheme.hearingDbColor(activeProf.pta4Average),
                                    icon: Icons.analytics_rounded,
                                  ),
                                if (widget.mode == PureToneMode.hughsonWestlake &&
                                    activeProf.hughsonReliable != null)
                                  ClinicalResultBadge(
                                    text: activeProf.hughsonReliable!
                                        ? 'Test-Retest Reliable (<= 5 dB)'
                                        : '1 kHz Variance > 5 dB — Recheck Advised',
                                    color: activeProf.hughsonReliable!
                                        ? AppTheme.resultNormal
                                        : AppTheme.resultMild,
                                    icon: activeProf.hughsonReliable!
                                        ? Icons.verified_rounded
                                        : Icons.warning_amber_rounded,
                                  ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  TestProgressionCard(
                    testType: _testType,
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
}
