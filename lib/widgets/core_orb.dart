import 'dart:math';

import 'package:flutter/material.dart';

import '../services/local_storage.dart';

/// The pulsing Earth-core emblem used on the splash and home screens.
class CoreOrb extends StatefulWidget {
  const CoreOrb({super.key, this.size = 160});
  final double size;

  @override
  State<CoreOrb> createState() => _CoreOrbState();
}

class _CoreOrbState extends State<CoreOrb> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(seconds: 6))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = LocalStorage.instance.reducedEffects || MediaQuery.of(context).disableAnimations;
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.square(widget.size),
          painter: _OrbPainter(still ? null : _c),
        ),
      ),
    );
  }
}

class _OrbPainter extends CustomPainter {
  _OrbPainter(this.anim) : super(repaint: anim);
  final Animation<double>? anim;

  @override
  void paint(Canvas canvas, Size size) {
    final t = (anim?.value ?? 0.2) * 2 * pi;
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    final pulse = 0.5 + 0.5 * sin(t * 3);
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = RadialGradient(
          colors: [const Color(0xFFFFC24B).withValues(alpha: 0.5 + 0.2 * pulse), const Color(0x00FF6A1A)],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
    final ray = Paint()
      ..color = const Color(0x88FFE6B0)
      ..strokeWidth = r * 0.03
      ..strokeCap = StrokeCap.round;
    for (var k = 0; k < 12; k++) {
      final a = k * pi / 6 + t;
      final d = Offset(cos(a), sin(a));
      canvas.drawLine(c + d * r * 0.5, c + d * r * (0.68 + 0.06 * sin(t * 2 + k)), ray);
    }
    // Earth crust ring.
    canvas.drawCircle(
      c,
      r * 0.46,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.07
        ..color = const Color(0xFF5A3A2E),
    );
    canvas.drawCircle(
      c,
      r * 0.4,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.3, -0.3),
          colors: [Color(0xFFFFFFFF), Color(0xFFFFC24B), Color(0xFFFF6A1A), Color(0xFFD12A12)],
          stops: [0, 0.25, 0.6, 1],
        ).createShader(Rect.fromCircle(center: c, radius: r * 0.4)),
    );
  }

  @override
  bool shouldRepaint(_OrbPainter old) => false;
}
