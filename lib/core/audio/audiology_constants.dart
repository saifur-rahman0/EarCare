import 'dart:math' as math;
import '../models/clinical_models.dart';

class AudiologyConstants {
  static const int sampleRateHz = 48000;
  static const double maxSafeDbfs = -3.0;
  static const double minDbfs = -96.0;
  static const double speechRefRms = 0.1; // Matches -20.0 dBFS in speech_manifest.json

  static const List<int> ptaFrequencies = [250, 500, 1000, 2000, 3000, 4000, 6000, 8000];
  static const List<int> screeningFrequencies = [500, 1000, 2000, 4000];
  static const List<int> ehfFrequencies = [9000, 10000, 11200, 12500, 14000, 16000];

  /// ASHA / ISO 8253-1 test order (index 4 repeats 1000 Hz for +/-5 dB reliability check)
  static const List<int> hughsonWestlakeOrder = [1000, 2000, 4000, 8000, 1000, 500, 250];

  /// ISO 389-8 / ANSI S3.6 & ISO 389-5 approximate RETSPL relative offset vs 1000 Hz anchor
  static const Map<int, double> _retsplOffsetVs1kHz = {
    125: 37.5,
    250: 18.5,
    500: 4.5,
    1000: 0.0,
    1500: 0.5,
    2000: 2.0,
    3000: 0.5,
    4000: 2.5,
    6000: 8.5,
    8000: 6.0,
    9000: 13.0,
    10000: 16.0,
    11200: 20.0,
    12500: 25.0,
    14000: 34.0,
    16000: 46.0,
  };

  /// Interpolated RETSPL offset in dB for arbitrary frequencies (20 Hz - 20 kHz)
  static double retsplOffsetDb(double freqHz) {
    final exact = _retsplOffsetVs1kHz[freqHz.round()];
    if (exact != null) return exact;

    final keys = _retsplOffsetVs1kHz.keys.toList()..sort();
    if (freqHz <= keys.first) return _retsplOffsetVs1kHz[keys.first]!;
    if (freqHz >= keys.last) return _retsplOffsetVs1kHz[keys.last]!;

    for (int i = 0; i < keys.length - 1; i++) {
      final f1 = keys[i].toDouble();
      final f2 = keys[i + 1].toDouble();
      if (freqHz >= f1 && freqHz <= f2) {
        final t = (math.log(freqHz) - math.log(f1)) / (math.log(f2) - math.log(f1));
        final v1 = _retsplOffsetVs1kHz[keys[i]]!;
        final v2 = _retsplOffsetVs1kHz[keys[i + 1]]!;
        return v1 + t * (v2 - v1);
      }
    }
    return 0.0;
  }

  /// Headphone class sensitivity trim (over-ear vs earbuds)
  static double headphoneSensitivityTrimDb(String headphoneType) {
    switch (headphoneType) {
      case 'Over-Ear Headphones':
        return 4.0;
      case 'Studio Monitor':
        return 6.0;
      case 'In-Ear Earbuds':
      default:
        return 0.0;
    }
  }

  /// Converts clinical dB HL to safe digital dBFS amplitude level
  static double dbHlToDbfs(double dbHl, double freqHz, CalibrationProfile cal) {
    final dbfs = cal.zeroDbHlDbfsOffset +
        headphoneSensitivityTrimDb(cal.headphoneType) +
        dbHl +
        retsplOffsetDb(freqHz);
    return dbfs.clamp(minDbfs, maxSafeDbfs);
  }

  /// Converts dBFS to linear float amplitude in [0.0, 1.0]
  static double dbfsToLinear(double dbfs) {
    return math.pow(10.0, dbfs / 20.0).toDouble().clamp(0.0, 0.98);
  }
}
