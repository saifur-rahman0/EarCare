import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';

enum EarAnatomyZone {
  outerCanal,
  tympanicMembrane,
  ossicles,
  cochlea,
  auditoryNerve,
}

extension EarAnatomyZoneX on EarAnatomyZone {
  String get title {
    switch (this) {
      case EarAnatomyZone.outerCanal:
        return '1. External Canal';
      case EarAnatomyZone.tympanicMembrane:
        return '2. Tympanic Membrane';
      case EarAnatomyZone.ossicles:
        return '3. Ossicular Chain';
      case EarAnatomyZone.cochlea:
        return '4. Cochlea (20 Hz–20 kHz)';
      case EarAnatomyZone.auditoryNerve:
        return '5. Auditory Nerve';
    }
  }

  String get acousticRole {
    switch (this) {
      case EarAnatomyZone.outerCanal:
        return 'Funnels airborne pressure waves and naturally amplifies speech-critical 2,000–4,000 Hz frequencies by ~10–15 dB.';
      case EarAnatomyZone.tympanicMembrane:
        return 'Conical pearly-gray membrane (~55 mm²) that converts air pressure ripples into mechanical vibrations.';
      case EarAnatomyZone.ossicles:
        return 'Malleus, Incus & Stapes act as a mechanical impedance transformer, boosting middle-ear pressure ~25 dB into cochlear fluid.';
      case EarAnatomyZone.cochlea:
        return 'Fluid-filled spiral with ~3,500 inner hair cells mapped tonotopically: high pitch (20 kHz) at the stiff base, low pitch (20 Hz) at the apex.';
      case EarAnatomyZone.auditoryNerve:
        return 'Vestibulocochlear nerve (CN VIII) encodes frequency, timing, and intensity (dB) into neural spikes for the auditory cortex.';
    }
  }

  String get clinicalLink {
    switch (this) {
      case EarAnatomyZone.outerCanal:
        return 'Linked Pathology: Cerumen Impaction blocks canal resonance, causing 15–40 dB conductive loss.';
      case EarAnatomyZone.tympanicMembrane:
        return 'Linked Pathologies: Acute Otitis Media (bulging erythema), Chronic Otitis Media (perforation), & Myringosclerosis (plaques).';
      case EarAnatomyZone.ossicles:
        return 'Linked Impact: Middle-ear fluid or chronic infection dampens ossicular motion, lowering PTA4 thresholds.';
      case EarAnatomyZone.cochlea:
        return 'Linked Tests: Extended High-Frequency (9–16 kHz) & PTA detect early outer/inner hair-cell damage.';
      case EarAnatomyZone.auditoryNerve:
        return 'Linked Tests: Digits-in-Noise (DIN) & Speech-in-Noise (SIN) evaluate neural clarity & hidden hearing loss.';
    }
  }
}

class AnimatedEarDiagram extends StatefulWidget {
  final EarAnatomyZone selectedZone;
  final ValueChanged<EarAnatomyZone> onZoneSelected;
  final double previewFrequencyHz;
  final double previewLevelDb;

  const AnimatedEarDiagram({
    super.key,
    required this.selectedZone,
    required this.onZoneSelected,
    this.previewFrequencyHz = 1000,
    this.previewLevelDb = 45,
  });

  @override
  State<AnimatedEarDiagram> createState() => _AnimatedEarDiagramState();
}

class _AnimatedEarDiagramState extends State<AnimatedEarDiagram>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0B1D3A), Color(0xFF10375C), Color(0xFF0D5C63)],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppTheme.navy.withValues(alpha: 0.14),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 6,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.waves_rounded, color: Color(0xFF5EEAD4), size: 16),
                      SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'Interactive Auditory Physiology',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  '${widget.previewFrequencyHz.round()} Hz • ${widget.previewLevelDb.round()} dB HL',
                  style: const TextStyle(
                    color: Color(0xFF99F6E4),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 225,
            width: double.infinity,
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                return CustomPaint(
                  painter: _EarCrossSectionPainter(
                    phase: _controller.value * 2 * math.pi,
                    selectedZone: widget.selectedZone,
                    freqHz: widget.previewFrequencyHz,
                    levelDb: widget.previewLevelDb,
                  ),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      return Stack(
                        children: [
                          _hotspot(
                            left: constraints.maxWidth * 0.21,
                            top: constraints.maxHeight * 0.48,
                            zone: EarAnatomyZone.outerCanal,
                            number: '1',
                          ),
                          _hotspot(
                            left: constraints.maxWidth * 0.41,
                            top: constraints.maxHeight * 0.46,
                            zone: EarAnatomyZone.tympanicMembrane,
                            number: '2',
                          ),
                          _hotspot(
                            left: constraints.maxWidth * 0.51,
                            top: constraints.maxHeight * 0.34,
                            zone: EarAnatomyZone.ossicles,
                            number: '3',
                          ),
                          _hotspot(
                            left: constraints.maxWidth * 0.67,
                            top: constraints.maxHeight * 0.49,
                            zone: EarAnatomyZone.cochlea,
                            number: '4',
                          ),
                          _hotspot(
                            left: constraints.maxWidth * 0.84,
                            top: constraints.maxHeight * 0.42,
                            zone: EarAnatomyZone.auditoryNerve,
                            number: '5',
                          ),
                        ],
                      );
                    },
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: EarAnatomyZone.values.map((zone) {
                final active = zone == widget.selectedZone;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(zone.title),
                    selected: active,
                    onSelected: (_) => widget.onZoneSelected(zone),
                    selectedColor: const Color(0xFF14B8A6),
                    backgroundColor: Colors.white.withValues(alpha: 0.10),
                    side: BorderSide(
                      color: active ? const Color(0xFF5EEAD4) : Colors.white24,
                    ),
                    labelStyle: TextStyle(
                      color: active ? const Color(0xFF06282C) : Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.selectedZone.title,
                  style: const TextStyle(
                    color: Color(0xFF5EEAD4),
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  widget.selectedZone.acousticRole,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  widget.selectedZone.clinicalLink,
                  style: const TextStyle(
                    color: Color(0xFFFDE68A),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _hotspot({
    required double left,
    required double top,
    required EarAnatomyZone zone,
    required String number,
  }) {
    final active = zone == widget.selectedZone;
    return Positioned(
      left: left - 14,
      top: top - 14,
      child: GestureDetector(
        onTap: () => widget.onZoneSelected(zone),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: active
                ? const Color(0xFF5EEAD4)
                : const Color(0xFF0F172A).withValues(alpha: 0.78),
            border: Border.all(
              color: active ? Colors.white : const Color(0xFF5EEAD4),
              width: active ? 2.2 : 1.4,
            ),
            boxShadow: active
                ? [
                    BoxShadow(
                      color: const Color(0xFF5EEAD4).withValues(alpha: 0.6),
                      blurRadius: 10,
                    ),
                  ]
                : null,
          ),
          alignment: Alignment.center,
          child: Text(
            number,
            style: TextStyle(
              color: active ? const Color(0xFF0B1D3A) : Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
    );
  }
}

class _EarCrossSectionPainter extends CustomPainter {
  final double phase;
  final EarAnatomyZone selectedZone;
  final double freqHz;
  final double levelDb;

  _EarCrossSectionPainter({
    required this.phase,
    required this.selectedZone,
    required this.freqHz,
    required this.levelDb,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final amplitudeScale = (levelDb / 80.0).clamp(0.2, 1.0);
    final speedFactor = (math.log(freqHz.clamp(125, 16000) / 125) / math.log(128)) * 1.8 + 0.8;
    final fastPhase = phase * speedFactor;

    // 1. Incoming airborne acoustic wave fronts
    for (int i = 0; i < 4; i++) {
      final t = ((phase / (2 * math.pi)) + i * 0.25) % 1.0;
      final x = w * (0.04 + t * 0.14);
      final alpha = (1.0 - t) * 0.75 * amplitudeScale;
      final wavePaint = Paint()
        ..color = const Color(0xFF5EEAD4).withValues(alpha: alpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2;
      final rect = Rect.fromCenter(
        center: Offset(x, h * 0.52),
        width: 18 + t * 14,
        height: 44 + t * 28,
      );
      canvas.drawArc(rect, -0.75, 1.5, false, wavePaint);
    }

    // 2. Pinna & External Auditory Canal
    final canalColor = selectedZone == EarAnatomyZone.outerCanal
        ? const Color(0xFF5EEAD4)
        : const Color(0xFFFCA5A5).withValues(alpha: 0.75);
    final canalPaint = Paint()
      ..color = canalColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = selectedZone == EarAnatomyZone.outerCanal ? 3.2 : 2.2
      ..strokeCap = StrokeCap.round;

    final outerEar = Path()
      ..moveTo(w * 0.14, h * 0.22)
      ..cubicTo(w * 0.06, h * 0.28, w * 0.07, h * 0.68, w * 0.15, h * 0.77)
      ..quadraticBezierTo(w * 0.20, h * 0.79, w * 0.21, h * 0.65);
    canvas.drawPath(outerEar, canalPaint);

    final canalWall = Path()
      ..moveTo(w * 0.18, h * 0.43)
      ..quadraticBezierTo(w * 0.30, h * 0.41, w * 0.41, h * 0.44)
      ..moveTo(w * 0.18, h * 0.61)
      ..quadraticBezierTo(w * 0.30, h * 0.63, w * 0.40, h * 0.60);
    canvas.drawPath(canalWall, canalPaint);

    // Traveling sound wave inside canal
    final canalWavePath = Path();
    for (double x = w * 0.16; x <= w * 0.40; x += 2.5) {
      final normX = (x - w * 0.16) / (w * 0.24);
      final yOff = math.sin(normX * 4 * math.pi - fastPhase) * 6.5 * amplitudeScale;
      if (x == w * 0.16) {
        canalWavePath.moveTo(x, h * 0.52 + yOff);
      } else {
        canalWavePath.lineTo(x, h * 0.52 + yOff);
      }
    }
    canvas.drawPath(
      canalWavePath,
      Paint()
        ..color = const Color(0xFF99F6E4).withValues(alpha: 0.7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );

    // 3. Middle Ear Cavity Boundary
    final cavityPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.12)
      ..style = PaintingStyle.fill;
    final cavityPath = Path()
      ..moveTo(w * 0.41, h * 0.35)
      ..quadraticBezierTo(w * 0.52, h * 0.24, w * 0.62, h * 0.36)
      ..lineTo(w * 0.62, h * 0.66)
      ..quadraticBezierTo(w * 0.52, h * 0.76, w * 0.41, h * 0.65)
      ..close();
    canvas.drawPath(cavityPath, cavityPaint);

    // Eustachian tube hint
    canvas.drawLine(
      Offset(w * 0.50, h * 0.70),
      Offset(w * 0.44, h * 0.88),
      Paint()
        ..color = Colors.white24
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round,
    );

    // 4. Tympanic Membrane (vibrates with sound wave!)
    final tmVib = math.sin(fastPhase) * 4.2 * amplitudeScale;
    final tmHighlight = selectedZone == EarAnatomyZone.tympanicMembrane;
    final tmPaint = Paint()
      ..color = tmHighlight ? const Color(0xFF5EEAD4) : const Color(0xFFE2E8F0)
      ..style = PaintingStyle.stroke
      ..strokeWidth = tmHighlight ? 4.2 : 3.2
      ..strokeCap = StrokeCap.round;

    final tmPath = Path()
      ..moveTo(w * 0.415, h * 0.40)
      ..quadraticBezierTo(w * 0.435 + tmVib, h * 0.52, w * 0.40, h * 0.63);
    canvas.drawPath(tmPath, tmPaint);

    // 5. Middle Ear Ossicles (Malleus, Incus, Stapes)
    final ossHighlight = selectedZone == EarAnatomyZone.ossicles;
    final ossPaint = Paint()
      ..color = ossHighlight ? const Color(0xFF5EEAD4) : const Color(0xFFFDE68A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = ossHighlight ? 3.8 : 2.8
      ..strokeCap = StrokeCap.round;

    final malleusBase = Offset(w * 0.422 + tmVib * 0.8, h * 0.51);
    final malleusHead = Offset(w * 0.46 + tmVib * 0.4, h * 0.38);
    final incusTip = Offset(w * 0.52 + tmVib * 0.3, h * 0.41);
    final stapesFoot = Offset(w * 0.59 + tmVib * 0.45, h * 0.48);

    canvas.drawLine(malleusBase, malleusHead, ossPaint);
    canvas.drawLine(malleusHead, incusTip, ossPaint);
    canvas.drawLine(incusTip, stapesFoot, ossPaint);
    canvas.drawOval(
      Rect.fromCenter(center: stapesFoot, width: 6, height: 16),
      Paint()
        ..color = ossHighlight ? const Color(0xFF5EEAD4) : const Color(0xFFFDE68A)
        ..style = PaintingStyle.fill,
    );

    // 6. Semicircular Canals (Vestibular)
    final vestPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.28)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawArc(
      Rect.fromCenter(center: Offset(w * 0.65, h * 0.32), width: 32, height: 34),
      math.pi * 0.8,
      math.pi * 1.4,
      false,
      vestPaint,
    );
    canvas.drawArc(
      Rect.fromCenter(center: Offset(w * 0.68, h * 0.29), width: 22, height: 24),
      math.pi * 0.9,
      math.pi * 1.3,
      false,
      vestPaint,
    );

    // 7. Cochlea Spiral with Tonotopic Resonance Pulse
    final cochleaCenter = Offset(w * 0.69, h * 0.54);
    final cochleaHighlight = selectedZone == EarAnatomyZone.cochlea;
    final cochleaPath = Path();
    const turns = 2.35;
    const steps = 110;
    for (int i = 0; i <= steps; i++) {
      final t = i / steps;
      final angle = t * turns * 2 * math.pi + math.pi * 0.9;
      final radius = 42.0 * (1.0 - t * 0.82);
      final px = cochleaCenter.dx + radius * math.cos(angle);
      final py = cochleaCenter.dy + radius * math.sin(angle);
      if (i == 0) {
        cochleaPath.moveTo(px, py);
      } else {
        cochleaPath.lineTo(px, py);
      }
    }
    canvas.drawPath(
      cochleaPath,
      Paint()
        ..color = cochleaHighlight
            ? const Color(0xFF5EEAD4)
            : const Color(0xFF38BDF8).withValues(alpha: 0.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = cochleaHighlight ? 6.0 : 4.5
        ..strokeCap = StrokeCap.round,
    );

    // Tonotopic highlighted cochlear spot based on selected frequency (high freq = base t~0.1, low freq = apex t~0.85)
    final logRatio = (math.log(freqHz.clamp(20, 20000) / 20.0) / math.log(1000.0)).clamp(0.0, 1.0);
    final tonotopicT = (1.0 - logRatio) * 0.85 + 0.08;
    final tAngle = tonotopicT * turns * 2 * math.pi + math.pi * 0.9;
    final tRadius = 42.0 * (1.0 - tonotopicT * 0.82);
    final glowPos = Offset(
      cochleaCenter.dx + tRadius * math.cos(tAngle),
      cochleaCenter.dy + tRadius * math.sin(tAngle),
    );
    final pulseRadius = 5.5 + math.sin(fastPhase).abs() * 4.5;
    canvas.drawCircle(
      glowPos,
      pulseRadius,
      Paint()..color = const Color(0xFFFDE047).withValues(alpha: 0.75),
    );
    canvas.drawCircle(
      glowPos,
      3.2,
      Paint()..color = Colors.white,
    );

    // 8. Auditory Nerve (CN VIII) with traveling neural spike dots
    final nerveHighlight = selectedZone == EarAnatomyZone.auditoryNerve;
    final nervePaint = Paint()
      ..color = nerveHighlight
          ? const Color(0xFF5EEAD4)
          : const Color(0xFFFDE047).withValues(alpha: 0.65)
      ..style = PaintingStyle.stroke
      ..strokeWidth = nerveHighlight ? 4.0 : 2.8
      ..strokeCap = StrokeCap.round;

    final nerveTop = Path()
      ..moveTo(w * 0.74, h * 0.49)
      ..quadraticBezierTo(w * 0.84, h * 0.43, w * 0.94, h * 0.41);
    final nerveBottom = Path()
      ..moveTo(w * 0.75, h * 0.56)
      ..quadraticBezierTo(w * 0.84, h * 0.52, w * 0.94, h * 0.50);
    canvas.drawPath(nerveTop, nervePaint);
    canvas.drawPath(nerveBottom, nervePaint);

    // Animated neural impulses moving toward auditory cortex
    for (int i = 0; i < 3; i++) {
      final nt = ((phase / (2 * math.pi)) * 1.4 + i * 0.33) % 1.0;
      final nx = w * (0.75 + nt * 0.18);
      final ny = h * (0.50 - nt * 0.06);
      canvas.drawCircle(
        Offset(nx, ny),
        3.2 * amplitudeScale + 1.5,
        Paint()..color = Colors.white.withValues(alpha: 1.0 - nt * 0.4),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _EarCrossSectionPainter oldDelegate) {
    return oldDelegate.phase != phase ||
        oldDelegate.selectedZone != selectedZone ||
        oldDelegate.freqHz != freqHz ||
        oldDelegate.levelDb != levelDb;
  }
}
