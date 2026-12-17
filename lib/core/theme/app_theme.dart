import 'package:flutter/material.dart';

class AppTheme {
  static const Color navy = Color(0xFF0B1D3A);
  static const Color teal = Color(0xFF0D7377);
  static const Color aqua = Color(0xFF14A098);
  static const Color bg = Color(0xFFF4F8FB);
  static const Color cardBorder = Color(0xFFE2E8F0);
  static const Color rightEarRed = Color(0xFFE63946);
  static const Color leftEarBlue = Color(0xFF2563EB);
  static const Color textDark = Color(0xFF0F172A);
  static const Color textMuted = Color(0xFF475569);

  static Color urgencyColor(String urgency) {
    switch (urgency.toLowerCase()) {
      case 'urgent':
        return const Color(0xFFDC2626);
      case 'specialist ent':
        return const Color(0xFFEA580C);
      case 'routine':
        return const Color(0xFFD97706);
      case 'observation':
        return const Color(0xFF0284C7);
      case 'healthy':
      default:
        return const Color(0xFF16A34A);
    }
  }

  static const Color resultNormal = Color(0xFF16A34A);
  static const Color resultMild = Color(0xFFD97706);
  static const Color resultModerate = Color(0xFFEA580C);
  static const Color resultSevere = Color(0xFFDC2626);
  static const Color resultMuted = Color(0xFF64748B);

  static Color hearingDbColor(double? dbHl) {
    if (dbHl == null) return resultMuted;
    if (dbHl <= 20.0) return resultNormal;
    if (dbHl <= 34.0) return resultMild;
    if (dbHl <= 49.0) return resultModerate;
    return resultSevere;
  }

  static Color screeningColor(String? status) {
    if (status == null) return resultMuted;
    final lower = status.toLowerCase();
    if (lower.contains('pass') || lower.contains('normal')) return resultNormal;
    if (lower.contains('monitor') || lower.contains('mild')) return resultMild;
    return resultSevere;
  }

  static Color dinColor(double? srtDb) {
    if (srtDb == null) return resultMuted;
    if (srtDb <= -5.5) return resultNormal;
    if (srtDb <= -3.0) return resultMild;
    return resultSevere;
  }

  static Color sinColor(double? lossDb) {
    if (lossDb == null) return resultMuted;
    if (lossDb <= 3.0) return resultNormal;
    if (lossDb <= 7.0) return resultMild;
    if (lossDb <= 15.0) return resultModerate;
    return resultSevere;
  }

  static Color maxFreqColor(double? maxHz) {
    if (maxHz == null) return resultMuted;
    if (maxHz >= 14000) return resultNormal;
    if (maxHz >= 11000) return resultMild;
    if (maxHz >= 8000) return resultModerate;
    return resultSevere;
  }

  static Color jndColor(double? jndHz) {
    if (jndHz == null) return resultMuted;
    if (jndHz <= 5.0) return resultNormal;
    if (jndHz <= 15.0) return resultMild;
    return resultModerate;
  }

  static Color otoscopicClassColor(String? predictedClass) {
    if (predictedClass == null || predictedClass == 'Pending') return resultMuted;
    switch (predictedClass) {
      case 'Normal':
        return resultNormal;
      case 'Cerumen Impaction':
        return resultMild;
      case 'Myringosclerosis':
        return resultModerate;
      case 'Acute Otitis Media':
      case 'Chronic Otitis Media':
        return resultSevere;
      default:
        return resultMuted;
    }
  }

  static ThemeData buildTheme() {
    final scheme = ColorScheme.fromSeed(
      seedColor: teal,
      primary: teal,
      secondary: aqua,
      surface: Colors.white,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: bg,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: navy,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: navy,
          fontSize: 19,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
        ),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: cardBorder, width: 1),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: teal,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 15),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: navy,
          side: const BorderSide(color: cardBorder, width: 1.5),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
