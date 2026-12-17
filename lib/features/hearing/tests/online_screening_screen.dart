import 'package:flutter/material.dart';
import 'package:ear_care_app/core/audio/audiology_constants.dart';
import 'package:ear_care_app/core/audio/stereo_audio_engine.dart';
import 'package:ear_care_app/core/models/clinical_models.dart';
import 'package:ear_care_app/core/services/session_scope.dart';
import 'package:ear_care_app/core/theme/app_theme.dart';
import 'package:ear_care_app/features/hearing/widgets/test_header_bar.dart';
import 'package:ear_care_app/features/hearing/widgets/test_progression_card.dart';

class OnlineScreeningScreen extends StatefulWidget {
  const OnlineScreeningScreen({super.key});

  @override
  State<OnlineScreeningScreen> createState() => _OnlineScreeningScreenState();
}

class _OnlineScreeningScreenState extends State<OnlineScreeningScreen> {
  static const List<double> _tiersDb = [20.0, 35.0, 55.0];

  EarSide _activeEar = EarSide.left;
  bool _earInitialized = false;
  int _freqIdx = 0;
  int _tierIdx = 0;
  bool _playing = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_earInitialized) return;
    _earInitialized = true;
    final session = SessionScope.of(context);
    if (session.leftHearing.screeningStatus != null &&
        session.rightHearing.screeningStatus == null) {
      _activeEar = EarSide.right;
    }
  }

  void _switchEar(EarSide ear) {
    StereoAudioEngine.instance.stop();
    setState(() {
      _activeEar = ear;
      _freqIdx = 0;
      _tierIdx = 0;
      _playing = false;
    });
  }

  @override
  void dispose() {
    StereoAudioEngine.instance.stop();
    super.dispose();
  }

  Future<void> _playScreeningTone() async {
    final session = SessionScope.of(context);
    final freq = AudiologyConstants.screeningFrequencies[_freqIdx];
    final db = _tiersDb[_tierIdx];
    setState(() => _playing = true);
    final wav = StereoAudioEngine.instance.buildPureToneWav(
      freqHz: freq.toDouble(),
      dbHl: db,
      ear: _activeEar,
      calibration: session.calibration,
      pulsed: true,
    );
    await StereoAudioEngine.instance.playWavBytes(wav);
    await Future.delayed(const Duration(milliseconds: 1100));
    if (mounted) setState(() => _playing = false);
  }

  void _recordAnswer(bool heard) {
    final session = SessionScope.of(context);
    final prof =
        _activeEar == EarSide.left ? session.leftHearing : session.rightHearing;
    final freq = AudiologyConstants.screeningFrequencies[_freqIdx];

    if (heard) {
      prof.ptaThresholds.putIfAbsent(freq, () => _tiersDb[_tierIdx]);
      _advanceFrequency(prof, session);
    } else if (_tierIdx < _tiersDb.length - 1) {
      setState(() => _tierIdx++);
      _playScreeningTone();
    } else {
      prof.ptaThresholds.putIfAbsent(freq, () => 65.0);
      _advanceFrequency(prof, session);
    }
  }

  void _advanceFrequency(EarHearingProfile prof, ClinicalSession session) {
    if (_freqIdx < AudiologyConstants.screeningFrequencies.length - 1) {
      setState(() {
        _freqIdx++;
        _tierIdx = 0;
      });
    } else {
      final pta4 = prof.pta4Average ?? 20.0;
      prof.screeningStatus = pta4 <= 22.0
          ? 'Pass (Normal)'
          : (pta4 <= 38.0 ? 'Monitor (Mild Shift)' : 'Refer (Elevated Threshold)');
      session.notifyHearingUpdated();
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = SessionScope.of(context);
    final prof =
        _activeEar == EarSide.left ? session.leftHearing : session.rightHearing;
    final freq = AudiologyConstants.screeningFrequencies[_freqIdx];
    final db = _tiersDb[_tierIdx];

    return Scaffold(
      appBar: AppBar(title: const Text('Online Hearing Screening')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  EarSelectorAndStopBar(
                    activeEar: _activeEar,
                    leftDone: session.leftHearing.screeningStatus != null,
                    rightDone: session.rightHearing.screeningStatus != null,
                    onEarChanged: _switchEar,
                  ),
                  const SizedBox(height: 14),
                  AnimatedEarWorkspace(
                    activeEar: _activeEar,
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          children: [
                            Text(
                              'Step ${_freqIdx + 1} of ${AudiologyConstants.screeningFrequencies.length}',
                              style: const TextStyle(
                                color: AppTheme.textMuted,
                                fontSize: 13,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '$freq Hz @ ${db.round()} dB HL',
                              style: const TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.navy,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                            const SizedBox(height: 16),
                            SizedBox(
                              width: double.infinity,
                              height: 48,
                              child: ElevatedButton.icon(
                                onPressed: _playing ? null : _playScreeningTone,
                                icon: const Icon(Icons.volume_up_rounded),
                                label: Text(_playing ? 'Playing...' : 'Play Screening Tone'),
                              ),
                            ),
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                Expanded(
                                  child: SizedBox(
                                    height: 50,
                                    child: ElevatedButton.icon(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: const Color(0xFF16A34A),
                                      ),
                                      onPressed: () => _recordAnswer(true),
                                      icon: const Icon(Icons.check_rounded),
                                      label: const Text('Yes, Heard'),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: SizedBox(
                                    height: 50,
                                    child: OutlinedButton.icon(
                                      onPressed: () => _recordAnswer(false),
                                      icon: const Icon(Icons.close_rounded),
                                      label: const Text('No, Louder'),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const Divider(height: 28),
                            SizedBox(
                              height: 40,
                              child: Center(
                                child: prof.screeningStatus != null
                                    ? ClinicalResultBadge(
                                        text: '${_activeEar.label}: ${prof.screeningStatus}',
                                        color: AppTheme.screeningColor(prof.screeningStatus),
                                        icon: Icons.verified_rounded,
                                      )
                                    : Text(
                                        'Complete all 4 speech frequencies to score ${_activeEar.label}.',
                                        style: const TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w600,
                                          color: AppTheme.textMuted,
                                        ),
                                      ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TestProgressionCard(
                    testType: HearingTestType.onlineScreening,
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
