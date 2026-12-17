import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:ear_care_app/core/audio/stereo_audio_engine.dart';
import 'package:ear_care_app/core/models/clinical_models.dart';
import 'package:ear_care_app/core/services/session_scope.dart';
import 'package:ear_care_app/core/theme/app_theme.dart';
import 'package:ear_care_app/features/hearing/widgets/test_header_bar.dart';

enum SpeechNoiseMode { din, sin }

class SpeechNoiseTestScreen extends StatefulWidget {
  final SpeechNoiseMode mode;

  const SpeechNoiseTestScreen({super.key, required this.mode});

  @override
  State<SpeechNoiseTestScreen> createState() => _SpeechNoiseTestScreenState();
}

class _SpeechNoiseTestScreenState extends State<SpeechNoiseTestScreen> {
  static const List<double> _sinSnrSteps = [25.0, 20.0, 15.0, 10.0, 5.0, 0.0];
  static const List<String> _bnDigits = ['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'];

  EarSide _activeEar = EarSide.left;
  String _lang = 'en'; // 'en' or 'bn'
  bool _loadingManifest = true;
  Map<String, dynamic>? _manifest;
  bool _playing = false;

  // DIN state (12 trials default, 1-up/1-down 2 dB SNR)
  final int _dinTotalTrials = 12;
  int _dinTrial = 0;
  double _dinSnrDb = 4.0;
  List<int> _currentTriplet = const [3, 7, 2];
  final List<int> _enteredDigits = [];
  final List<double> _dinSnrHistory = [];
  bool _dinCompleted = false;

  // SIN state (6 SNR steps: +25 down to 0 dB SNR)
  int _sinStepIdx = 0;
  List<String> _sinChipWords = const [];
  final Set<String> _sinSelectedWords = {};
  int _sinCorrectKeywords = 0;
  bool _sinCompleted = false;

  @override
  void initState() {
    super.initState();
    _initAudioManifest();
  }

  @override
  void dispose() {
    StereoAudioEngine.instance.stop();
    super.dispose();
  }

  Future<void> _initAudioManifest() async {
    final m = await StereoAudioEngine.instance.loadManifest();
    if (!mounted) return;
    setState(() {
      _manifest = m;
      _loadingManifest = false;
    });
    _prepareDinTrial(reset: true);
    _prepareSinSentence(reset: true);
  }

  void _prepareDinTrial({bool reset = false}) {
    final rng = math.Random();
    final d1 = rng.nextInt(10);
    int d2 = rng.nextInt(10);
    int d3 = rng.nextInt(10);
    if (d1 == d2 && d2 == d3) {
      d3 = (d3 + 1) % 10;
    }
    setState(() {
      if (reset) {
        _dinTrial = 0;
        _dinSnrDb = 4.0;
        _dinSnrHistory.clear();
        _dinCompleted = false;
      }
      _currentTriplet = [d1, d2, d3];
      _enteredDigits.clear();
    });
  }

  void _prepareSinSentence({bool reset = false}) {
    if (_manifest == null) return;
    if (reset) {
      _sinStepIdx = 0;
      _sinCorrectKeywords = 0;
      _sinCompleted = false;
    }
    final list = (_manifest!['languages'][_lang]['sin_sentences'] as List<dynamic>);
    // Left ear uses indices 0..5, Right ear uses indices 6..11
    final offset = _activeEar == EarSide.left ? 0 : 6;
    final item = list[(offset + _sinStepIdx) % list.length] as Map<String, dynamic>;
    final keywords = (item['keywords'] as List<dynamic>).map((e) => e.toString()).toList();
    final distractors = (item['distractors'] as List<dynamic>).map((e) => e.toString()).toList();
    final allWords = [...keywords, ...distractors]..shuffle(math.Random(_sinStepIdx + 42));

    setState(() {
      _sinChipWords = allWords;
      _sinSelectedWords.clear();
    });
  }

  Future<void> _playCurrentAudio() async {
    final session = SessionScope.of(context);
    setState(() => _playing = true);

    try {
      if (widget.mode == SpeechNoiseMode.din) {
        final wav = await StereoAudioEngine.instance.buildDinTripletWav(
          digits: _currentTriplet,
          languageCode: _lang,
          snrDb: _dinSnrDb,
          ear: _activeEar,
          calibration: session.calibration,
        );
        await StereoAudioEngine.instance.playWavBytes(wav);
      } else {
        final list = (_manifest!['languages'][_lang]['sin_sentences'] as List<dynamic>);
        final offset = _activeEar == EarSide.left ? 0 : 6;
        final item = list[(offset + _sinStepIdx) % list.length] as Map<String, dynamic>;
        final wav = await StereoAudioEngine.instance.buildSinSentenceWav(
          sentenceAssetPath: item['asset'] as String,
          snrDb: _sinSnrSteps[_sinStepIdx],
          ear: _activeEar,
          calibration: session.calibration,
        );
        await StereoAudioEngine.instance.playWavBytes(wav);
      }
      await Future.delayed(const Duration(milliseconds: 1400));
    } finally {
      if (mounted) setState(() => _playing = false);
    }
  }

  void _submitDinTriplet() {
    if (_enteredDigits.length != 3) return;
    final correct = _enteredDigits[0] == _currentTriplet[0] &&
        _enteredDigits[1] == _currentTriplet[1] &&
        _enteredDigits[2] == _currentTriplet[2];

    _dinSnrHistory.add(_dinSnrDb);

    // 1-up / 1-down 2 dB SNR staircase
    if (correct) {
      _dinSnrDb = (_dinSnrDb - 2.0).clamp(-16.0, 12.0);
    } else {
      _dinSnrDb = (_dinSnrDb + 2.0).clamp(-16.0, 12.0);
    }

    if (_dinTrial < _dinTotalTrials - 1) {
      setState(() => _dinTrial++);
      _prepareDinTrial(reset: false);
    } else {
      // Average SNR over trials 4..N (after initial descent)
      final tail = _dinSnrHistory.length > 3 ? _dinSnrHistory.sublist(3) : _dinSnrHistory;
      final srt = tail.reduce((a, b) => a + b) / tail.length;
      final session = SessionScope.of(context);
      final prof =
          _activeEar == EarSide.left ? session.leftHearing : session.rightHearing;
      prof.dinSrtDbSnr = srt;
      prof.dinLanguage = _lang;
      session.notifyHearingUpdated();
      setState(() => _dinCompleted = true);
    }
  }

  void _submitSinStep() {
    if (_manifest == null) return;
    final list = (_manifest!['languages'][_lang]['sin_sentences'] as List<dynamic>);
    final offset = _activeEar == EarSide.left ? 0 : 6;
    final item = list[(offset + _sinStepIdx) % list.length] as Map<String, dynamic>;
    final targetKeywords =
        (item['keywords'] as List<dynamic>).map((e) => e.toString()).toSet();

    int hits = 0;
    for (final w in _sinSelectedWords) {
      if (targetKeywords.contains(w)) hits++;
    }
    _sinCorrectKeywords += hits;

    if (_sinStepIdx < _sinSnrSteps.length - 1) {
      setState(() => _sinStepIdx++);
      _prepareSinSentence(reset: false);
    } else {
      // Tillman-Olsen QuickSIN SNR Loss = 25.5 - Total Correct Keywords (out of 30)
      final snrLoss = 25.5 - _sinCorrectKeywords;
      final session = SessionScope.of(context);
      final prof =
          _activeEar == EarSide.left ? session.leftHearing : session.rightHearing;
      prof.sinSnrLossDb = snrLoss;
      prof.sinLanguage = _lang;
      session.notifyHearingUpdated();
      setState(() => _sinCompleted = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = SessionScope.of(context);
    final prof =
        _activeEar == EarSide.left ? session.leftHearing : session.rightHearing;
    final earColor =
        _activeEar == EarSide.left ? AppTheme.leftEarBlue : AppTheme.rightEarRed;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.mode == SpeechNoiseMode.din
              ? 'Digits-in-Noise (DIN) Test'
              : 'Speech-in-Noise (SIN) Test',
        ),
      ),
      body: _loadingManifest
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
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
                          leftDone: widget.mode == SpeechNoiseMode.din
                              ? session.leftHearing.dinSrtDbSnr != null
                              : session.leftHearing.sinSnrLossDb != null,
                          rightDone: widget.mode == SpeechNoiseMode.din
                              ? session.rightHearing.dinSrtDbSnr != null
                              : session.rightHearing.sinSnrLossDb != null,
                          onEarChanged: (ear) {
                            setState(() => _activeEar = ear);
                            _prepareDinTrial(reset: true);
                            _prepareSinSentence(reset: true);
                          },
                        ),
                        const SizedBox(height: 10),

                        // Language Switcher
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 12,
                              runSpacing: 8,
                              children: [
                                const Text(
                                  'Speech Language (48 kHz Calibrated):',
                                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                                ),
                                SegmentedButton<String>(
                                  segments: const [
                                    ButtonSegment(value: 'en', label: Text('English')),
                                    ButtonSegment(value: 'bn', label: Text('বাংলা (Bengali)')),
                                  ],
                                  selected: {_lang},
                                  onSelectionChanged: (s) {
                                    setState(() => _lang = s.first);
                                    _prepareDinTrial(reset: true);
                                    _prepareSinSentence(reset: true);
                                  },
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),

                        if (widget.mode == SpeechNoiseMode.din)
                          _buildDinCard(prof, earColor)
                        else
                          _buildSinCard(prof, earColor),
                      ],
                    ),
                  ),
                ),
              ),
            ),
    );
  }

  Widget _buildDinCard(EarHearingProfile prof, Color earColor) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Triplet ${_dinTrial + 1} / $_dinTotalTrials',
                  style: const TextStyle(fontWeight: FontWeight.w700, color: AppTheme.navy),
                ),
                Chip(
                  label: Text(
                    'Current SNR: ${_dinSnrDb >= 0 ? "+" : ""}${_dinSnrDb.toStringAsFixed(0)} dB',
                    style: TextStyle(fontWeight: FontWeight.w700, color: earColor),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'Listen to the 3 spoken digits embedded in Speech-Shaped LTASS Noise, then tap the digits below.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: AppTheme.textMuted),
            ),
            const SizedBox(height: 14),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: earColor),
              onPressed: _playing || _dinCompleted ? null : _playCurrentAudio,
              icon: const Icon(Icons.volume_up_rounded),
              label: Text(_playing ? 'Playing Triplet...' : 'Play Digit Triplet'),
            ),
            const SizedBox(height: 16),

            // Entered Triplet Display
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(3, (i) {
                final val = i < _enteredDigits.length
                    ? (_lang == 'bn'
                        ? _bnDigits[_enteredDigits[i]]
                        : '${_enteredDigits[i]}')
                    : '_';
                return Container(
                  width: 52,
                  height: 54,
                  margin: const EdgeInsets.symmetric(horizontal: 6),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: earColor, width: 1.5),
                  ),
                  child: Text(
                    val,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.navy,
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 14),

            // 0-9 Keypad
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                ...List.generate(10, (d) {
                  final label = _lang == 'bn' ? _bnDigits[d] : '$d';
                  return SizedBox(
                    width: 58,
                    height: 46,
                    child: OutlinedButton(
                      onPressed: _dinCompleted || _enteredDigits.length >= 3
                          ? null
                          : () => setState(() => _enteredDigits.add(d)),
                      child: Text(label, style: const TextStyle(fontSize: 17)),
                    ),
                  );
                }),
                SizedBox(
                  height: 46,
                  child: TextButton.icon(
                    onPressed: _enteredDigits.isEmpty
                        ? null
                        : () => setState(() => _enteredDigits.removeLast()),
                    icon: const Icon(Icons.backspace_outlined, size: 18),
                    label: const Text('Clear'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: (!_dinCompleted && _enteredDigits.length == 3)
                    ? _submitDinTriplet
                    : null,
                child: const Text('Submit Triplet'),
              ),
            ),

            if (_dinCompleted || prof.dinSrtDbSnr != null) ...[
              const Divider(height: 28),
              Text(
                '${_activeEar.label} DIN Result: ${prof.dinClassification}',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: earColor,
                ),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => _prepareDinTrial(reset: true),
                child: const Text('Restart DIN Test for this Ear'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSinCard(EarHearingProfile prof, Color earColor) {
    final snr = _sinSnrSteps[_sinStepIdx];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Sentence ${_sinStepIdx + 1} / ${_sinSnrSteps.length}',
                  style: const TextStyle(fontWeight: FontWeight.w700, color: AppTheme.navy),
                ),
                Chip(
                  label: Text(
                    '4-Talker Babble • +${snr.round()} dB SNR',
                    style: TextStyle(fontWeight: FontWeight.w700, color: earColor),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'Play the sentence in background babble noise, then tap all keywords you heard.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: AppTheme.textMuted),
            ),
            const SizedBox(height: 14),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: earColor),
              onPressed: _playing || _sinCompleted ? null : _playCurrentAudio,
              icon: const Icon(Icons.record_voice_over_rounded),
              label: Text(_playing ? 'Playing Sentence...' : 'Play Sentence in Babble'),
            ),
            const SizedBox(height: 16),

            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: _sinChipWords.map((word) {
                final selected = _sinSelectedWords.contains(word);
                return FilterChip(
                  label: Text(word),
                  selected: selected,
                  selectedColor: earColor.withValues(alpha: 0.16),
                  onSelected: _sinCompleted
                      ? null
                      : (v) => setState(() {
                            if (v) {
                              _sinSelectedWords.add(word);
                            } else {
                              _sinSelectedWords.remove(word);
                            }
                          }),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _sinCompleted ? null : _submitSinStep,
                child: Text(
                  _sinStepIdx == _sinSnrSteps.length - 1
                      ? 'Finish SIN Test & Calculate SNR Loss'
                      : 'Submit & Next SNR Level',
                ),
              ),
            ),

            if (_sinCompleted || prof.sinSnrLossDb != null) ...[
              const Divider(height: 28),
              Text(
                '${_activeEar.label} SIN Result: ${prof.sinClassification}',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: earColor,
                ),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => _prepareSinSentence(reset: true),
                child: const Text('Restart SIN Test for this Ear'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
