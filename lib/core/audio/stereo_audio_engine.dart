import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart' show rootBundle;
import '../models/clinical_models.dart';
import 'audiology_constants.dart';

class StereoAudioEngine {
  StereoAudioEngine._();
  static final StereoAudioEngine instance = StereoAudioEngine._();

  AudioPlayer? _player;
  AudioPlayer get _audioPlayer => _player ??= AudioPlayer();
  Map<String, dynamic>? _manifestCache;
  final Map<String, Float32List> _wavFloatCache = {};

  Future<Map<String, dynamic>> loadManifest() async {
    if (_manifestCache != null) return _manifestCache!;
    final raw = await rootBundle.loadString('assets/audio/speech_manifest.json');
    _manifestCache = jsonDecode(raw) as Map<String, dynamic>;
    return _manifestCache!;
  }

  Future<void> stop() async {
    try {
      await _player?.stop();
    } catch (_) {}
  }

  Future<void> playWavBytes(Uint8List wavBytes) async {
    await stop();
    await _audioPlayer.play(BytesSource(wavBytes, mimeType: 'audio/wav'));
  }

  /// Generates a clinical pure tone or pulsed pure tone strictly routed to Left or Right channel.
  Uint8List buildPureToneWav({
    required double freqHz,
    required double dbHl,
    required EarSide ear,
    required CalibrationProfile calibration,
    bool pulsed = true,
    int durationMs = 1000,
  }) {
    const sr = AudiologyConstants.sampleRateHz;
    final dbfs = AudiologyConstants.dbHlToDbfs(dbHl, freqHz, calibration);
    final amp = AudiologyConstants.dbfsToLinear(dbfs);

    Float32List mono;
    if (pulsed) {
      // 3 clinical pulses: 250ms ON / 180ms OFF (distinguishes real tone from tinnitus)
      const pulseOnSamples = (sr * 250) ~/ 1000;
      const gapSamples = (sr * 180) ~/ 1000;
      const totalSamples = pulseOnSamples * 3 + gapSamples * 2;
      mono = Float32List(totalSamples);
      final fadeSamples = (sr * 20) ~/ 1000; // 20 ms raised-cosine ramp

      for (int p = 0; p < 3; p++) {
        final offset = p * (pulseOnSamples + gapSamples);
        for (int i = 0; i < pulseOnSamples; i++) {
          final env = _raisedCosineEnvelope(i, pulseOnSamples, fadeSamples);
          final phase = 2.0 * math.pi * freqHz * (i / sr);
          mono[offset + i] = (amp * env * math.sin(phase)).toDouble();
        }
      }
    } else {
      final totalSamples = (sr * durationMs) ~/ 1000;
      mono = Float32List(totalSamples);
      final fadeSamples = (sr * 20) ~/ 1000;
      for (int i = 0; i < totalSamples; i++) {
        final env = _raisedCosineEnvelope(i, totalSamples, fadeSamples);
        final phase = 2.0 * math.pi * freqHz * (i / sr);
        mono[i] = (amp * env * math.sin(phase)).toDouble();
      }
    }
    return _encodeStereoWav(mono, ear);
  }

  /// Generates a raw tone at an explicit digital dBFS level (for 1000 Hz calibration wizard).
  Uint8List buildRawDbfsToneWav({
    required double freqHz,
    required double dbfs,
    required EarSide ear,
    int durationMs = 750,
  }) {
    const sr = AudiologyConstants.sampleRateHz;
    final amp = AudiologyConstants.dbfsToLinear(
      dbfs.clamp(AudiologyConstants.minDbfs, AudiologyConstants.maxSafeDbfs),
    );
    final totalSamples = (sr * durationMs) ~/ 1000;
    final mono = Float32List(totalSamples);
    final fadeSamples = (sr * 20) ~/ 1000;
    for (int i = 0; i < totalSamples; i++) {
      final env = _raisedCosineEnvelope(i, totalSamples, fadeSamples);
      final phase = 2.0 * math.pi * freqHz * (i / sr);
      mono[i] = (amp * env * math.sin(phase)).toDouble();
    }
    return _encodeStereoWav(mono, ear);
  }

  /// Generates a 2AFC pitch pair (Tone 1 -> 800ms silent gap -> Tone 2) strictly in one ear.
  Uint8List buildPitchPairWav({
    required double freq1Hz,
    required double freq2Hz,
    required double dbHl,
    required EarSide ear,
    required CalibrationProfile calibration,
    int toneMs = 650,
    int gapMs = 800,
  }) {
    const sr = AudiologyConstants.sampleRateHz;
    final toneSamples = (sr * toneMs) ~/ 1000;
    final gapSamples = (sr * gapMs) ~/ 1000;
    const fadeSamples = (sr * 25) ~/ 1000;

    final amp1 = AudiologyConstants.dbfsToLinear(
      AudiologyConstants.dbHlToDbfs(dbHl, freq1Hz, calibration),
    );
    final amp2 = AudiologyConstants.dbfsToLinear(
      AudiologyConstants.dbHlToDbfs(dbHl, freq2Hz, calibration),
    );

    final mono = Float32List(toneSamples * 2 + gapSamples);
    for (int i = 0; i < toneSamples; i++) {
      final env = _raisedCosineEnvelope(i, toneSamples, fadeSamples);
      mono[i] = amp1 * env * math.sin(2.0 * math.pi * freq1Hz * (i / sr));
    }
    final secondOffset = toneSamples + gapSamples;
    for (int i = 0; i < toneSamples; i++) {
      final env = _raisedCosineEnvelope(i, toneSamples, fadeSamples);
      mono[secondOffset + i] = amp2 * env * math.sin(2.0 * math.pi * freq2Hz * (i / sr));
    }
    return _encodeStereoWav(mono, ear);
  }

  /// Generates a phase-continuous logarithmic frequency sweep from startHz to endHz.
  /// Uses a gentle capped contour (no +46 dB high-frequency clipping boost) so drivers
  /// do not emit sub-harmonic buzz near 14-20 kHz.
  Uint8List buildLogSweepWav({
    double startHz = 20.0,
    double endHz = 20000.0,
    double durationSec = 16.0,
    double baseDbfs = -32.0,
    required EarSide ear,
    required CalibrationProfile calibration,
  }) {
    const sr = AudiologyConstants.sampleRateHz;
    final totalSamples = (sr * durationSec).round();
    final mono = Float32List(totalSamples);
    final fadeSamples = (sr * 60) ~/ 1000;

    final ratio = endHz / startHz;
    final lnRatio = math.log(ratio);
    final trim = AudiologyConstants.headphoneSensitivityTrimDb(calibration.headphoneType);

    for (int i = 0; i < totalSamples; i++) {
      final frac = (i / sr) / durationSec;
      final instFreq = startHz * math.pow(ratio, frac);
      // Continuous phase integral of 2*pi * f(t)
      final phase = 2.0 * math.pi * startHz * durationSec / lnRatio * (math.pow(ratio, frac) - 1.0);

      // Gentle low-frequency ear compensation only; cap high-freq boost at +6 dB to prevent driver buzz
      final retspl = AudiologyConstants.retsplOffsetDb(instFreq.toDouble()).clamp(-6.0, 10.0);
      final dbfs = (baseDbfs + trim + retspl).clamp(
        AudiologyConstants.minDbfs,
        -12.0, // Strict distortion-free headroom ceiling for sweeps
      );
      final amp = AudiologyConstants.dbfsToLinear(dbfs);
      final env = _raisedCosineEnvelope(i, totalSamples, fadeSamples);
      mono[i] = amp * env * math.sin(phase);
    }
    return _encodeStereoWav(mono, ear);
  }

  /// Builds a calibrated Digits-in-Noise (DIN) triplet + LTASS noise mix at exact SNR (dB).
  Future<Uint8List> buildDinTripletWav({
    required List<int> digits,
    required String languageCode, // 'en' or 'bn'
    required double snrDb,
    required EarSide ear,
    required CalibrationProfile calibration,
  }) async {
    final manifest = await loadManifest();
    final digitMap = manifest['languages'][languageCode]['digits'] as Map<String, dynamic>;
    final noiseAsset = manifest['noise']['ltass'] as String;

    const sr = AudiologyConstants.sampleRateHz;
    const gapSamples = (sr * 200) ~/ 1000;
    const leadPad = (sr * 380) ~/ 1000;
    const tailPad = (sr * 350) ~/ 1000;

    final digitClips = <Float32List>[];
    for (final d in digits) {
      final assetPath = digitMap['$d']['asset'] as String;
      digitClips.add(await _loadMonoWavFloat(assetPath));
    }

    int totalLen = leadPad + tailPad;
    for (int i = 0; i < digitClips.length; i++) {
      totalLen += digitClips[i].length;
      if (i < digitClips.length - 1) totalLen += gapSamples;
    }

    final speechTrack = Float32List(totalLen);
    int cursor = leadPad;
    for (int i = 0; i < digitClips.length; i++) {
      speechTrack.setRange(cursor, cursor + digitClips[i].length, digitClips[i]);
      cursor += digitClips[i].length + gapSamples;
    }

    final noiseLoop = await _loadMonoWavFloat(noiseAsset);
    return _mixSpeechWithNoise(
      speechTrack: speechTrack,
      noiseLoop: noiseLoop,
      snrDb: snrDb,
      ear: ear,
      calibration: calibration,
    );
  }

  /// Builds a calibrated Speech-in-Noise (SIN) sentence + 4-Talker Babble mix at exact SNR (dB).
  Future<Uint8List> buildSinSentenceWav({
    required String sentenceAssetPath,
    required double snrDb,
    required EarSide ear,
    required CalibrationProfile calibration,
  }) async {
    final manifest = await loadManifest();
    final babbleAsset = manifest['noise']['babble_4talker'] as String;

    const sr = AudiologyConstants.sampleRateHz;
    const leadPad = (sr * 450) ~/ 1000;
    const tailPad = (sr * 400) ~/ 1000;

    final sentence = await _loadMonoWavFloat(sentenceAssetPath);
    final speechTrack = Float32List(leadPad + sentence.length + tailPad);
    speechTrack.setRange(leadPad, leadPad + sentence.length, sentence);

    final noiseLoop = await _loadMonoWavFloat(babbleAsset);
    return _mixSpeechWithNoise(
      speechTrack: speechTrack,
      noiseLoop: noiseLoop,
      snrDb: snrDb,
      ear: ear,
      calibration: calibration,
    );
  }

  Uint8List _mixSpeechWithNoise({
    required Float32List speechTrack,
    required Float32List noiseLoop,
    required double snrDb,
    required EarSide ear,
    required CalibrationProfile calibration,
  }) {
    const sr = AudiologyConstants.sampleRateHz;
    final len = speechTrack.length;
    final out = Float32List(len);
    final fadeSamples = (sr * 35) ~/ 1000;

    // Comfortable 65 dB HL/SPL noise floor scaled to user's anchor calibration
    final noiseTargetDbfs = AudiologyConstants.dbHlToDbfs(55.0, 1000.0, calibration).clamp(-42.0, -14.0);
    final noiseGain = AudiologyConstants.dbfsToLinear(noiseTargetDbfs) / AudiologyConstants.speechRefRms;
    final speechGain = noiseGain * math.pow(10.0, snrDb / 20.0).toDouble();

    final randOffset = math.Random().nextInt(noiseLoop.length);
    for (int i = 0; i < len; i++) {
      final n = noiseLoop[(randOffset + i) % noiseLoop.length] * noiseGain;
      final s = speechTrack[i] * speechGain;
      final env = _raisedCosineEnvelope(i, len, fadeSamples);
      out[i] = ((s + n) * env).clamp(-0.96, 0.96).toDouble();
    }
    return _encodeStereoWav(out, ear);
  }

  Future<Float32List> _loadMonoWavFloat(String assetPath) async {
    final cached = _wavFloatCache[assetPath];
    if (cached != null) return cached;

    final data = await rootBundle.load(assetPath);
    final bytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    final parsed = _decodePcm16MonoWav(bytes);
    _wavFloatCache[assetPath] = parsed;
    return parsed;
  }

  Float32List _decodePcm16MonoWav(Uint8List bytes) {
    final bd = ByteData.sublistView(bytes);
    int offset = 12; // Skip RIFF header
    while (offset + 8 <= bytes.length) {
      final chunkId = String.fromCharCodes(bytes.sublist(offset, offset + 4));
      final chunkSize = bd.getUint32(offset + 4, Endian.little);
      if (chunkId == 'data') {
        final dataStart = offset + 8;
        final sampleCount = chunkSize ~/ 2;
        final out = Float32List(sampleCount);
        for (int i = 0; i < sampleCount; i++) {
          final sample = bd.getInt16(dataStart + i * 2, Endian.little);
          out[i] = sample / 32768.0;
        }
        return out;
      }
      offset += 8 + chunkSize + (chunkSize.isOdd ? 1 : 0);
    }
    throw FormatException('Invalid WAV file: data chunk not found.');
  }

  double _raisedCosineEnvelope(int idx, int total, int fade) {
    if (fade <= 0) return 1.0;
    if (idx < fade) {
      return 0.5 * (1.0 - math.cos(math.pi * idx / fade));
    }
    final fromEnd = total - 1 - idx;
    if (fromEnd < fade) {
      return 0.5 * (1.0 - math.cos(math.pi * fromEnd / fade));
    }
    return 1.0;
  }

  Uint8List _encodeStereoWav(Float32List mono, EarSide ear) {
    const sr = AudiologyConstants.sampleRateHz;
    const channels = 2;
    const bitsPerSample = 16;
    final byteRate = sr * channels * (bitsPerSample ~/ 8);
    const blockAlign = channels * (bitsPerSample ~/ 8);
    final dataBytes = mono.length * blockAlign;
    final totalSize = 44 + dataBytes;

    final out = Uint8List(totalSize);
    final bd = ByteData.view(out.buffer);

    // RIFF header
    out.setRange(0, 4, 'RIFF'.codeUnits);
    bd.setUint32(4, totalSize - 8, Endian.little);
    out.setRange(8, 12, 'WAVE'.codeUnits);

    // fmt chunk
    out.setRange(12, 16, 'fmt '.codeUnits);
    bd.setUint32(16, 16, Endian.little); // PCM subchunk size
    bd.setUint16(20, 1, Endian.little); // AudioFormat = 1 (PCM)
    bd.setUint16(22, channels, Endian.little);
    bd.setUint32(24, sr, Endian.little);
    bd.setUint32(28, byteRate, Endian.little);
    bd.setUint16(32, blockAlign, Endian.little);
    bd.setUint16(34, bitsPerSample, Endian.little);

    // data chunk
    out.setRange(36, 40, 'data'.codeUnits);
    bd.setUint32(40, dataBytes, Endian.little);

    final isLeft = ear == EarSide.left;
    int pos = 44;
    for (int i = 0; i < mono.length; i++) {
      final intVal = (mono[i].clamp(-1.0, 1.0) * 32767.0).round().clamp(-32768, 32767);
      if (isLeft) {
        bd.setInt16(pos, intVal, Endian.little);
        bd.setInt16(pos + 2, 0, Endian.little);
      } else {
        bd.setInt16(pos, 0, Endian.little);
        bd.setInt16(pos + 2, intVal, Endian.little);
      }
      pos += 4;
    }
    return out;
  }
}
