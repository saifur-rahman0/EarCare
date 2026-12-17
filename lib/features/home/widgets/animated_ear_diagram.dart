import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:ear_care_app/core/theme/app_theme.dart';

enum EarAnatomyZone {
  outerCanal,
  tympanicMembrane,
  ossicles,
  cochlea,
  auditoryNerve,
}

extension EarAnatomyZoneX on EarAnatomyZone {
  String get shortNumber {
    switch (this) {
      case EarAnatomyZone.outerCanal:
        return '1';
      case EarAnatomyZone.tympanicMembrane:
        return '2';
      case EarAnatomyZone.ossicles:
        return '3';
      case EarAnatomyZone.cochlea:
        return '4';
      case EarAnatomyZone.auditoryNerve:
        return '5';
    }
  }

  String get buttonLabel {
    switch (this) {
      case EarAnatomyZone.outerCanal:
        return '1. Ear Canal';
      case EarAnatomyZone.tympanicMembrane:
        return '2. Eardrum (TM)';
      case EarAnatomyZone.ossicles:
        return '3. Ossicles';
      case EarAnatomyZone.cochlea:
        return '4. Cochlea';
      case EarAnatomyZone.auditoryNerve:
        return '5. Auditory Nerve';
    }
  }

  String get title {
    switch (this) {
      case EarAnatomyZone.outerCanal:
        return '1. Outer Ear & Auditory Canal';
      case EarAnatomyZone.tympanicMembrane:
        return '2. Tympanic Membrane (Eardrum)';
      case EarAnatomyZone.ossicles:
        return '3. Middle Ear Ossicles (Malleus, Incus, Stapes)';
      case EarAnatomyZone.cochlea:
        return '4. Inner Ear Cochlea (20 Hz – 20,000 Hz)';
      case EarAnatomyZone.auditoryNerve:
        return '5. Vestibulocochlear Nerve (CN VIII)';
    }
  }

  String get acousticRole {
    switch (this) {
      case EarAnatomyZone.outerCanal:
        return 'The Pinna and S-curved ear canal funnel sound pressure waves and naturally resonate around 2,000–4,000 Hz (+10 to +15 dB boost for speech clarity).';
      case EarAnatomyZone.tympanicMembrane:
        return 'A thin (~0.1 mm), translucent pearly-gray cone that vibrates cleanly in phase with incoming air pressure waves.';
      case EarAnatomyZone.ossicles:
        return 'The three tiniest bones in the body act as a mechanical lever, matching air-to-fluid acoustic impedance (~25 dB mechanical amplification).';
      case EarAnatomyZone.cochlea:
        return 'Fluid-filled 2.5-turn spiral lined with ~3,500 inner hair cells mapped by pitch: high frequencies (20 kHz) resonate at the stiff base, low frequencies (20 Hz) at the apex.';
      case EarAnatomyZone.auditoryNerve:
        return 'Converts cochlear hair-cell motion into precise electrical action potentials sent to the brainstem and auditory cortex.';
    }
  }

  String get clinicalLink {
    switch (this) {
      case EarAnatomyZone.outerCanal:
        return 'Clinical Link: Cerumen Impaction (earwax blockage) dampens canal acoustics and typically causes a 15–40 dB conductive loss.';
      case EarAnatomyZone.tympanicMembrane:
        return 'Clinical Link: Acute Otitis Media (bulging redness), Chronic Otitis Media (perforation), & Myringosclerosis (calcified plaques) all appear directly on the eardrum.';
      case EarAnatomyZone.ossicles:
        return 'Clinical Link: Fluid behind the eardrum or chronic middle-ear disease stiffens ossicular motion, lowering PTA4 thresholds.';
      case EarAnatomyZone.cochlea:
        return 'Clinical Link: Extended High-Frequency (9–16 kHz) & Pure Tone Audiometry detect early hair-cell stress before speech frequencies drop.';
      case EarAnatomyZone.auditoryNerve:
        return 'Clinical Link: Digits-in-Noise (DIN) & Speech-in-Noise (SIN) assess neural speech decoding in background noise.';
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
          colors: [Color(0xFF08162E), Color(0xFF0E2C4C), Color(0xFF0B4F56)],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppTheme.navy.withValues(alpha: 0.16),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header strip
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
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Outer / Middle / Inner Ear Region Legend Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.22),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Row(
              children: [
                Expanded(
                  flex: 42,
                  child: Text(
                    'OUTER EAR',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Color(0xFFFCA5A5),
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
                SizedBox(
                  height: 12,
                  child: VerticalDivider(color: Colors.white24, width: 1),
                ),
                Expanded(
                  flex: 24,
                  child: Text(
                    'MIDDLE EAR',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Color(0xFFFDE68A),
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
                SizedBox(
                  height: 12,
                  child: VerticalDivider(color: Colors.white24, width: 1),
                ),
                Expanded(
                  flex: 34,
                  child: Text(
                    'INNER EAR',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Color(0xFF7DD3FC),
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),

          // Realistic Animated Ear Cross-Section Canvas
          SizedBox(
            height: 265,
            width: double.infinity,
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                return CustomPaint(
                  painter: _RealisticEarPainter(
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
                            left: constraints.maxWidth * 0.28,
                            top: constraints.maxHeight * 0.41,
                            zone: EarAnatomyZone.outerCanal,
                          ),
                          _hotspot(
                            left: constraints.maxWidth * 0.425,
                            top: constraints.maxHeight * 0.67,
                            zone: EarAnatomyZone.tympanicMembrane,
                          ),
                          _hotspot(
                            left: constraints.maxWidth * 0.515,
                            top: constraints.maxHeight * 0.27,
                            zone: EarAnatomyZone.ossicles,
                          ),
                          _hotspot(
                            left: constraints.maxWidth * 0.72,
                            top: constraints.maxHeight * 0.70,
                            zone: EarAnatomyZone.cochlea,
                          ),
                          _hotspot(
                            left: constraints.maxWidth * 0.87,
                            top: constraints.maxHeight * 0.36,
                            zone: EarAnatomyZone.auditoryNerve,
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

          // Fixed High-Contrast Zone Selector Buttons (Visible on both dark & light themes!)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: EarAnatomyZone.values.map((zone) {
              final active = zone == widget.selectedZone;
              return Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => widget.onZoneSelected(zone),
                  borderRadius: BorderRadius.circular(12),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                    decoration: BoxDecoration(
                      color: active
                          ? const Color(0xFF14B8A6)
                          : const Color(0xFF0B223D),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: active
                            ? const Color(0xFF99F6E4)
                            : const Color(0xFF335C81),
                        width: active ? 1.5 : 1.0,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (active) ...[
                          const Icon(
                            Icons.check_rounded,
                            size: 14,
                            color: Color(0xFF042F2E),
                          ),
                          const SizedBox(width: 5),
                        ],
                        Text(
                          zone.buttonLabel,
                          style: TextStyle(
                            color: active
                                ? const Color(0xFF042F2E)
                                : const Color(0xFFE2E8F0),
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),

          // Detailed Clinical Info Box
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.selectedZone.title,
                  style: const TextStyle(
                    color: Color(0xFF5EEAD4),
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  widget.selectedZone.acousticRole,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    height: 1.42,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  widget.selectedZone.clinicalLink,
                  style: const TextStyle(
                    color: Color(0xFFFDE68A),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    height: 1.38,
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
  }) {
    final active = zone == widget.selectedZone;
    return Positioned(
      left: left - 13,
      top: top - 13,
      child: GestureDetector(
        onTap: () => widget.onZoneSelected(zone),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: active
                ? const Color(0xFF5EEAD4)
                : const Color(0xFF07162A).withValues(alpha: 0.88),
            border: Border.all(
              color: active ? Colors.white : const Color(0xFF5EEAD4),
              width: active ? 2.2 : 1.4,
            ),
            boxShadow: active
                ? [
                    BoxShadow(
                      color: const Color(0xFF5EEAD4).withValues(alpha: 0.65),
                      blurRadius: 10,
                    ),
                  ]
                : null,
          ),
          alignment: Alignment.center,
          child: Text(
            zone.shortNumber,
            style: TextStyle(
              color: active ? const Color(0xFF0B1D3A) : Colors.white,
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
    );
  }
}

class _RealisticEarPainter extends CustomPainter {
  final double phase;
  final EarAnatomyZone selectedZone;
  final double freqHz;
  final double levelDb;

  _RealisticEarPainter({
    required this.phase,
    required this.selectedZone,
    required this.freqHz,
    required this.levelDb,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final ampScale = (levelDb / 80.0).clamp(0.22, 1.0);
    final speedFactor =
        (math.log(freqHz.clamp(125, 16000) / 125) / math.log(128)) * 1.8 + 0.85;
    final fastPhase = phase * speedFactor;

    // Subtle vertical anatomical zone dividers
    final divPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.08)
      ..strokeWidth = 1.0;
    canvas.drawLine(Offset(w * 0.42, 4), Offset(w * 0.42, h - 6), divPaint);
    canvas.drawLine(Offset(w * 0.64, 4), Offset(w * 0.64, h - 6), divPaint);

    // 1. Incoming Sound Wavefronts (Left of Pinna)
    for (int i = 0; i < 4; i++) {
      final t = ((phase / (2 * math.pi)) + i * 0.25) % 1.0;
      final x = w * (0.02 + t * 0.11);
      final alpha = (1.0 - t) * 0.8 * ampScale;
      final rect = Rect.fromCenter(
        center: Offset(x, h * 0.50),
        width: 14 + t * 14,
        height: 40 + t * 34,
      );
      canvas.drawArc(
        rect,
        -0.75,
        1.5,
        false,
        Paint()
          ..color = const Color(0xFF5EEAD4).withValues(alpha: alpha)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2,
      );
    }

    // 2. Surrounding Temporal Bone / Cranial Tissue Silhouette
    final tissuePath = Path()
      ..moveTo(w * 0.22, h * 0.14)
      ..lineTo(w * 0.94, h * 0.14)
      ..lineTo(w * 0.94, h * 0.88)
      ..lineTo(w * 0.54, h * 0.88)
      ..quadraticBezierTo(w * 0.46, h * 0.72, w * 0.36, h * 0.67)
      ..lineTo(w * 0.22, h * 0.64)
      ..close();
    canvas.drawPath(
      tissuePath,
      Paint()
        ..color = const Color(0xFF1E3A5F).withValues(alpha: 0.45)
        ..style = PaintingStyle.fill,
    );

    // 3. Realistic Pinna (Auricle: Helix, Antihelix, Concha, Tragus, Earlobe)
    final outerActive = selectedZone == EarAnatomyZone.outerCanal;
    final pinnaFill = Path()
      ..moveTo(w * 0.17, h * 0.16)
      ..cubicTo(w * 0.06, h * 0.18, w * 0.05, h * 0.54, w * 0.11, h * 0.72)
      ..cubicTo(w * 0.12, h * 0.84, w * 0.19, h * 0.86, w * 0.21, h * 0.75)
      ..cubicTo(w * 0.22, h * 0.67, w * 0.21, h * 0.60, w * 0.24, h * 0.58)
      ..lineTo(w * 0.24, h * 0.42)
      ..cubicTo(w * 0.22, h * 0.26, w * 0.22, h * 0.16, w * 0.17, h * 0.16)
      ..close();
    canvas.drawPath(
      pinnaFill,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFE69F93), Color(0xFFB96B62)],
        ).createShader(Rect.fromLTWH(w * 0.05, h * 0.16, w * 0.20, h * 0.70))
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      pinnaFill,
      Paint()
        ..color = outerActive ? const Color(0xFF5EEAD4) : const Color(0xFFFCA5A5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = outerActive ? 2.6 : 1.5,
    );

    // Antihelix & Concha bowl folds inside Pinna
    final antihelix = Path()
      ..moveTo(w * 0.16, h * 0.24)
      ..quadraticBezierTo(w * 0.10, h * 0.38, w * 0.13, h * 0.61)
      ..quadraticBezierTo(w * 0.16, h * 0.69, w * 0.18, h * 0.63);
    canvas.drawPath(
      antihelix,
      Paint()
        ..color = const Color(0xFF7F3F38).withValues(alpha: 0.7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round,
    );
    // Tragus bump
    canvas.drawArc(
      Rect.fromCenter(center: Offset(w * 0.20, h * 0.54), width: 11, height: 18),
      -math.pi * 0.45,
      math.pi * 0.9,
      false,
      Paint()
        ..color = const Color(0xFFFECACA)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round,
    );

    // 4. S-Curved External Auditory Canal (Shaded Lumen + Walls)
    final canalLumen = Path()
      ..moveTo(w * 0.19, h * 0.44)
      ..cubicTo(w * 0.27, h * 0.41, w * 0.35, h * 0.44, w * 0.425, h * 0.43)
      ..lineTo(w * 0.405, h * 0.62)
      ..cubicTo(w * 0.33, h * 0.62, w * 0.26, h * 0.59, w * 0.19, h * 0.59)
      ..close();
    canvas.drawPath(
      canalLumen,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF3E1F27), Color(0xFF5A2D36)],
        ).createShader(Rect.fromLTWH(w * 0.19, h * 0.41, w * 0.24, h * 0.22)),
    );
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.19, h * 0.44)
        ..cubicTo(w * 0.27, h * 0.41, w * 0.35, h * 0.44, w * 0.425, h * 0.43)
        ..moveTo(w * 0.19, h * 0.59)
        ..cubicTo(w * 0.26, h * 0.59, w * 0.33, h * 0.62, w * 0.405, h * 0.62),
      Paint()
        ..color = outerActive ? const Color(0xFF5EEAD4) : const Color(0xFFFCA5A5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = outerActive ? 2.8 : 1.8,
    );

    // Animated pressure wave traveling down canal lumen
    final wavePath = Path();
    for (double x = w * 0.19; x <= w * 0.40; x += 2.0) {
      final norm = (x - w * 0.19) / (w * 0.21);
      final yOff = math.sin(norm * 4.5 * math.pi - fastPhase) * 6.0 * ampScale;
      final baseY = h * 0.515;
      if (x == w * 0.19) {
        wavePath.moveTo(x, baseY + yOff);
      } else {
        wavePath.lineTo(x, baseY + yOff);
      }
    }
    canvas.drawPath(
      wavePath,
      Paint()
        ..color = const Color(0xFF5EEAD4).withValues(alpha: 0.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    // 5. Middle Ear Cavity (Tympanic Cavity) & Eustachian Tube
    final cavityPath = Path()
      ..moveTo(w * 0.425, h * 0.42)
      ..quadraticBezierTo(w * 0.45, h * 0.24, w * 0.54, h * 0.24)
      ..quadraticBezierTo(w * 0.63, h * 0.26, w * 0.64, h * 0.46)
      ..lineTo(w * 0.64, h * 0.65)
      ..quadraticBezierTo(w * 0.58, h * 0.72, w * 0.52, h * 0.72)
      ..lineTo(w * 0.44, h * 0.90) // Eustachian tube floor
      ..lineTo(w * 0.40, h * 0.88)
      ..lineTo(w * 0.46, h * 0.69)
      ..quadraticBezierTo(w * 0.42, h * 0.67, w * 0.405, h * 0.62)
      ..close();
    canvas.drawPath(
      cavityPath,
      Paint()
        ..color = const Color(0xFF132944)
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      cavityPath,
      Paint()
        ..color = const Color(0xFF475569).withValues(alpha: 0.7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );

    // 6. Realistic Tilted Conical Tympanic Membrane (Vibrating!)
    final tmVib = math.sin(fastPhase) * 3.8 * ampScale;
    final tmActive = selectedZone == EarAnatomyZone.tympanicMembrane;
    final tmCenter = Offset(w * 0.418 + tmVib * 0.55, h * 0.525);

    // Conical fill (pearly gray-teal glow)
    final tmShape = Path()
      ..moveTo(w * 0.425, h * 0.42)
      ..quadraticBezierTo(w * 0.445 + tmVib, h * 0.52, w * 0.405, h * 0.625)
      ..quadraticBezierTo(w * 0.398, h * 0.52, w * 0.425, h * 0.42);
    canvas.drawPath(
      tmShape,
      Paint()
        ..color = (tmActive ? const Color(0xFF5EEAD4) : const Color(0xFFCBD5E1))
            .withValues(alpha: 0.45),
    );
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.425, h * 0.42)
        ..quadraticBezierTo(w * 0.445 + tmVib, h * 0.52, w * 0.405, h * 0.625),
      Paint()
        ..color = tmActive ? const Color(0xFF5EEAD4) : const Color(0xFFE2E8F0)
        ..style = PaintingStyle.stroke
        ..strokeWidth = tmActive ? 4.2 : 3.2
        ..strokeCap = StrokeCap.round,
    );

    // 7. Sculpted Middle Ear Ossicles (Malleus -> Incus -> Stapes Stirrup)
    final ossActive = selectedZone == EarAnatomyZone.ossicles;
    final boneFill = Paint()
      ..shader = LinearGradient(
        colors: ossActive
            ? const [Color(0xFF99F6E4), Color(0xFF14B8A6)]
            : const [Color(0xFFFEF3C7), Color(0xFFF59E0B)],
      ).createShader(Rect.fromLTWH(w * 0.42, h * 0.30, w * 0.22, h * 0.26));
    final boneStroke = Paint()
      ..color = ossActive ? Colors.white : const Color(0xFFFEF08A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    // Malleus (manubrium attached to TM + rounded head)
    final malleusPath = Path()
      ..moveTo(tmCenter.dx, tmCenter.dy)
      ..lineTo(w * 0.455 + tmVib * 0.35, h * 0.39)
      ..addOval(
        Rect.fromCenter(
          center: Offset(w * 0.462 + tmVib * 0.35, h * 0.365),
          width: 11,
          height: 14,
        ),
      );
    canvas.drawPath(
      malleusPath,
      Paint()
        ..color = ossActive ? const Color(0xFF5EEAD4) : const Color(0xFFFDE68A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.2
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.462 + tmVib * 0.35, h * 0.365),
        width: 12,
        height: 15,
      ),
      boneFill,
    );

    // Incus (body + long crus descending toward stapes)
    final incusPath = Path()
      ..moveTo(w * 0.468 + tmVib * 0.35, h * 0.35)
      ..quadraticBezierTo(w * 0.525, h * 0.32, w * 0.538 + tmVib * 0.3, h * 0.39)
      ..lineTo(w * 0.545 + tmVib * 0.35, h * 0.48)
      ..lineTo(w * 0.522 + tmVib * 0.35, h * 0.48)
      ..lineTo(w * 0.512 + tmVib * 0.3, h * 0.41)
      ..quadraticBezierTo(w * 0.488, h * 0.41, w * 0.468 + tmVib * 0.35, h * 0.38)
      ..close();
    canvas.drawPath(incusPath, boneFill);
    canvas.drawPath(incusPath, boneStroke);

    // Stapes (distinctive stirrup crura + oval window footplate)
    final stapesHead = Offset(w * 0.548 + tmVib * 0.38, h * 0.47);
    final footTop = Offset(w * 0.625 + tmVib * 0.45, h * 0.44);
    final footBot = Offset(w * 0.625 + tmVib * 0.45, h * 0.50);
    final stapesArch = Path()
      ..moveTo(stapesHead.dx, stapesHead.dy)
      ..quadraticBezierTo(w * 0.585, h * 0.425, footTop.dx, footTop.dy)
      ..moveTo(stapesHead.dx, stapesHead.dy)
      ..quadraticBezierTo(w * 0.585, h * 0.515, footBot.dx, footBot.dy);
    canvas.drawPath(
      stapesArch,
      Paint()
        ..color = ossActive ? const Color(0xFF5EEAD4) : const Color(0xFFFDE68A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round,
    );
    // Oval Window footplate
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.629 + tmVib * 0.45, h * 0.47),
        width: 7,
        height: 18,
      ),
      boneFill,
    );

    // 8. Inner Ear: Three Semicircular Canals + Vestibule
    final innerColor = selectedZone == EarAnatomyZone.cochlea
        ? const Color(0xFF5EEAD4)
        : const Color(0xFF38BDF8);
    final canalArcPaint = Paint()
      ..color = innerColor.withValues(alpha: 0.72)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5.0
      ..strokeCap = StrokeCap.round;

    // Vestibule sac
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.665, h * 0.47), width: 32, height: 34),
      Paint()..color = const Color(0xFF0C4A6E),
    );
    // Superior semicircular canal
    canvas.drawArc(
      Rect.fromCenter(center: Offset(w * 0.665, h * 0.30), width: 30, height: 42),
      math.pi * 0.85,
      math.pi * 1.35,
      false,
      canalArcPaint,
    );
    // Posterior semicircular canal
    canvas.drawArc(
      Rect.fromCenter(center: Offset(w * 0.71, h * 0.34), width: 28, height: 34),
      -math.pi * 0.55,
      math.pi * 1.25,
      false,
      canalArcPaint,
    );
    // Horizontal semicircular canal
    canvas.drawArc(
      Rect.fromCenter(center: Offset(w * 0.69, h * 0.41), width: 32, height: 18),
      -math.pi * 0.6,
      math.pi * 1.2,
      false,
      canalArcPaint,
    );

    // 9. Realistic 2.5-Turn Snail-Shaped Cochlea + Tonotopic Traveling Resonance
    final cochleaCenter = Offset(w * 0.735, h * 0.585);
    const turns = 2.45;
    const steps = 130;
    final cochleaOuter = Path();
    for (int i = 0; i <= steps; i++) {
      final t = i / steps;
      final angle = t * turns * 2 * math.pi + math.pi * 1.05;
      final r = 42.0 * (1.0 - t * 0.83);
      final px = cochleaCenter.dx + r * math.cos(angle);
      final py = cochleaCenter.dy + r * math.sin(angle);
      if (i == 0) {
        cochleaOuter.moveTo(px, py);
      } else {
        cochleaOuter.lineTo(px, py);
      }
    }
    // Outer bony wall
    canvas.drawPath(
      cochleaOuter,
      Paint()
        ..color = const Color(0xFF075985)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10.5
        ..strokeCap = StrokeCap.round,
    );
    // Fluid lumen inside cochlea
    canvas.drawPath(
      cochleaOuter,
      Paint()
        ..color = innerColor.withValues(alpha: 0.9)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5.5
        ..strokeCap = StrokeCap.round,
    );

    // Tonotopic glowing wave inside Cochlea (20 kHz = Base t~0.08, 20 Hz = Apex t~0.88)
    final logRatio =
        (math.log(freqHz.clamp(20, 20000) / 20.0) / math.log(1000.0)).clamp(0.0, 1.0);
    final tonotopicT = (1.0 - logRatio) * 0.78 + 0.08;
    final tAngle = tonotopicT * turns * 2 * math.pi + math.pi * 1.05;
    final tRadius = 42.0 * (1.0 - tonotopicT * 0.83);
    final glowPos = Offset(
      cochleaCenter.dx + tRadius * math.cos(tAngle),
      cochleaCenter.dy + tRadius * math.sin(tAngle),
    );
    canvas.drawCircle(
      glowPos,
      6.0 + math.sin(fastPhase).abs() * 4.5,
      Paint()..color = const Color(0xFFFDE047).withValues(alpha: 0.78),
    );
    canvas.drawCircle(glowPos, 3.2, Paint()..color = Colors.white);

    // 10. Branching Auditory Nerve (CN VIII: Vestibular + Cochlear Bundles)
    final nerveActive = selectedZone == EarAnatomyZone.auditoryNerve;
    final nerveColor = nerveActive ? const Color(0xFF5EEAD4) : const Color(0xFFFACC15);
    final nervePaint = Paint()
      ..color = nerveColor.withValues(alpha: nerveActive ? 0.95 : 0.72)
      ..style = PaintingStyle.stroke
      ..strokeWidth = nerveActive ? 4.2 : 3.0
      ..strokeCap = StrokeCap.round;

    final vestibularBranch = Path()
      ..moveTo(w * 0.70, h * 0.43)
      ..quadraticBezierTo(w * 0.82, h * 0.39, w * 0.94, h * 0.39);
    final cochlearBranch = Path()
      ..moveTo(w * 0.75, h * 0.56)
      ..quadraticBezierTo(w * 0.83, h * 0.48, w * 0.94, h * 0.45);
    final lowerBranch = Path()
      ..moveTo(w * 0.76, h * 0.61)
      ..quadraticBezierTo(w * 0.84, h * 0.54, w * 0.94, h * 0.51);
    canvas.drawPath(vestibularBranch, nervePaint);
    canvas.drawPath(cochlearBranch, nervePaint);
    canvas.drawPath(lowerBranch, nervePaint);

    // Neural impulse dots traveling along CN VIII
    for (int i = 0; i < 4; i++) {
      final nt = ((phase / (2 * math.pi)) * 1.4 + i * 0.25) % 1.0;
      final nx = w * (0.76 + nt * 0.17);
      final ny = h * (0.55 - nt * 0.10);
      canvas.drawCircle(
        Offset(nx, ny),
        2.6 + ampScale * 1.8,
        Paint()..color = Colors.white.withValues(alpha: 1.0 - nt * 0.35),
      );
    }

    // 11. Subtle Anatomical Callout Labels for Immediate Clarity
    _drawLabel(canvas, 'Pinna', Offset(w * 0.05, h * 0.86));
    _drawLabel(canvas, 'Canal', Offset(w * 0.27, h * 0.64));
    _drawLabel(canvas, 'Eardrum', Offset(w * 0.37, h * 0.28));
    _drawLabel(canvas, 'Ossicles', Offset(w * 0.47, h * 0.16));
    _drawLabel(canvas, '20kHz→20Hz', Offset(w * 0.68, h * 0.84));
    _drawLabel(canvas, 'CN VIII', Offset(w * 0.84, h * 0.56));
  }

  void _drawLabel(Canvas canvas, String text, Offset pos) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.78),
          fontSize: 10,
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, pos);
  }

  @override
  bool shouldRepaint(covariant _RealisticEarPainter oldDelegate) {
    return oldDelegate.phase != phase ||
        oldDelegate.selectedZone != selectedZone ||
        oldDelegate.freqHz != freqHz ||
        oldDelegate.levelDb != levelDb;
  }
}
