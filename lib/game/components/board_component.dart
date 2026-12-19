import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flutter/painting.dart' show TextPainter, TextSpan, TextStyle, FontWeight;

import '../../models/level.dart';
import '../magma_core_game.dart';

/// Draws the cave: rock walls, floor, and every interactive tile.
/// Rocks, ice and crystals change only when the magma reaches them, so the
/// board keeps its own "shown" sets that the game updates step by step.
class BoardComponent extends Component with HasGameReference<MagmaCoreGame> {
  BoardComponent() : super(priority: 0);

  final Set<int> melted = {};
  final Set<int> taken = {};

  /// Lava warmth left on floor cells (0..1), fading over time.
  final Map<int, double> _warm = {};
  Picture? _static;
  double _t = 0;
  double _coreBoost = 0;
  TextPainter? _gateLabel;

  Level get l => game.level;
  double get s => game.tile;

  void reset() {
    melted.clear();
    taken.clear();
    _warm.clear();
    _coreBoost = 0;
  }

  void warm(int cell) => _warm[cell] = 1;
  void activateCore() => _coreBoost = 1;

  void relayout() {
    _static = _paintStatic();
    _gateLabel = l.gateCost > 0
        ? (TextPainter(
            text: TextSpan(
              text: '${l.gateCost}',
              style: TextStyle(color: const Color(0xFFFFE6B0), fontSize: s * 0.42, fontWeight: FontWeight.w900),
            ),
            textDirection: TextDirection.ltr,
          )..layout())
        : null;
  }

  Rect _cell(int i, [double inset = 0]) {
    final c = game.center(i);
    return Rect.fromCenter(center: Offset(c.x, c.y), width: s - inset * 2, height: s - inset * 2);
  }

  /// Walls and floors never change, so they are recorded once per layout.
  Picture _paintStatic() {
    final rec = PictureRecorder();
    final c = Canvas(rec);
    final board = Rect.fromLTWH(game.origin.x, game.origin.y, s * l.width, s * l.height);
    // Tunnel floor with a faint warm glow from below.
    c.drawRRect(
      RRect.fromRectAndRadius(board, Radius.circular(s * 0.3)),
      Paint()
        ..shader = Gradient.linear(board.topCenter, board.bottomCenter, const [Color(0xFF1E100C), Color(0xFF2A120A)]),
    );
    final grid = Paint()
      ..color = const Color(0x14FFB070)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final wallPaint = Paint();
    final speck = Paint()..color = const Color(0x33000000);
    for (var i = 0; i < l.width * l.height; i++) {
      final t = l.tile(i);
      if (t != T.wall) {
        c.drawRRect(RRect.fromRectAndRadius(_cell(i, s * 0.06), Radius.circular(s * 0.14)), grid);
        continue;
      }
      final r = _cell(i, -0.5);
      final x = i % l.width, y = i ~/ l.width;
      bool wallAt(int dx, int dy) {
        final nx = x + dx, ny = y + dy;
        return nx < 0 || ny < 0 || nx >= l.width || ny >= l.height || l.tile(ny * l.width + nx) == T.wall;
      }

      // Round only the corners that face open floor, so walls merge.
      final rad = Radius.circular(s * 0.28);
      final rr = RRect.fromRectAndCorners(
        r,
        topLeft: wallAt(-1, 0) || wallAt(0, -1) ? Radius.zero : rad,
        topRight: wallAt(1, 0) || wallAt(0, -1) ? Radius.zero : rad,
        bottomLeft: wallAt(-1, 0) || wallAt(0, 1) ? Radius.zero : rad,
        bottomRight: wallAt(1, 0) || wallAt(0, 1) ? Radius.zero : rad,
      );
      wallPaint.shader = Gradient.linear(
        r.topCenter,
        r.bottomCenter,
        wallAt(0, -1) ? const [Color(0xFF3A2620), Color(0xFF2B1B16)] : const [Color(0xFF5A3A2E), Color(0xFF2B1B16)],
      );
      c.drawRRect(rr, wallPaint);
      // Deterministic speckles so the rock has texture.
      final rnd = Random(i * 31 + 7);
      for (var k = 0; k < 3; k++) {
        c.drawCircle(
          Offset(r.left + s * (0.2 + rnd.nextDouble() * 0.6), r.top + s * (0.2 + rnd.nextDouble() * 0.6)),
          s * (0.03 + rnd.nextDouble() * 0.05),
          speck,
        );
      }
    }
    // Start vent: the crack the magma rises from.
    final sc = game.center(l.start);
    c.drawCircle(Offset(sc.x, sc.y), s * 0.32, Paint()..color = const Color(0xFF120806));
    c.drawCircle(
      Offset(sc.x, sc.y),
      s * 0.32,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.05
        ..color = const Color(0x88FF6A1A),
    );
    // Hazard patrol tracks.
    final track = Paint()
      ..color = const Color(0x553FA9F5)
      ..strokeWidth = s * 0.08
      ..strokeCap = StrokeCap.round;
    for (final h in l.hazards) {
      final a = game.center(h.cells.first), b = game.center(h.cells.last);
      c.drawLine(Offset(a.x, a.y), Offset(b.x, b.y), track);
    }
    return rec.endRecording();
  }

  @override
  void update(double dt) {
    _t += dt;
    _coreBoost = max(0, _coreBoost - dt * 0.5);
    _warm.updateAll((_, v) => max(0, v - dt * 0.35));
    _warm.removeWhere((_, v) => v <= 0);
  }

  @override
  void render(Canvas canvas) {
    final pic = _static;
    if (pic != null) canvas.drawPicture(pic);
    final p = Paint();
    // Warm lava trail.
    _warm.forEach((cell, v) {
      final r = _cell(cell, s * 0.04);
      p.shader = Gradient.radial(r.center, s * 0.7, [
        const Color(0xFFFF6A1A).withValues(alpha: 0.55 * v),
        const Color(0xFFE8361E).withValues(alpha: 0),
      ]);
      canvas.drawRRect(RRect.fromRectAndRadius(r, Radius.circular(s * 0.2)), p);
    });
    p.shader = null;
    final gateOpen = taken.length >= l.gateCost;
    for (var i = 0; i < l.width * l.height; i++) {
      switch (l.tile(i)) {
        case T.rock:
          melted.contains(i) ? _scorch(canvas, i) : _rock(canvas, i);
        case T.ice:
          melted.contains(i) ? _puddle(canvas, i) : _ice(canvas, i);
        case T.cooling:
          _cooling(canvas, i);
        case T.gate:
          _gate(canvas, i, gateOpen);
        case T.crystal:
          if (!taken.contains(i)) _crystal(canvas, i);
        case T.core:
          _core(canvas, i);
        case final t:
          final v = T.vent(t);
          if (v != null) _vent(canvas, i, v);
      }
    }
  }

  void _rock(Canvas c, int i) {
    final r = _cell(i, s * 0.06);
    c.drawRRect(
      RRect.fromRectAndRadius(r, Radius.circular(s * 0.22)),
      Paint()..shader = Gradient.linear(r.topLeft, r.bottomRight, const [Color(0xFF7A4A36), Color(0xFF3B2219)]),
    );
    final glow = 0.55 + 0.35 * sin(_t * 3 + i);
    final crack = Paint()
      ..color = const Color(0xFFFF7A2E).withValues(alpha: glow)
      ..strokeWidth = max(1.2, s * 0.05)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final o = r.topLeft;
    c.drawPath(
      Path()
        ..moveTo(o.dx + s * 0.25, o.dy + s * 0.15)
        ..lineTo(o.dx + s * 0.45, o.dy + s * 0.42)
        ..lineTo(o.dx + s * 0.32, o.dy + s * 0.62)
        ..moveTo(o.dx + s * 0.45, o.dy + s * 0.42)
        ..lineTo(o.dx + s * 0.72, o.dy + s * 0.5)
        ..lineTo(o.dx + s * 0.62, o.dy + s * 0.78),
      crack,
    );
  }

  void _scorch(Canvas c, int i) {
    final r = _cell(i, s * 0.15);
    c.drawOval(r, Paint()..color = const Color(0x55000000));
  }

  void _ice(Canvas c, int i) {
    final r = _cell(i, s * 0.06);
    final rr = RRect.fromRectAndRadius(r, Radius.circular(s * 0.16));
    c.drawRRect(
      rr,
      Paint()..shader = Gradient.linear(r.topLeft, r.bottomRight, const [Color(0xEEDDF6FF), Color(0xCC5FB8E8)]),
    );
    final hi = Paint()
      ..color = const Color(0xCCFFFFFF)
      ..strokeWidth = max(1, s * 0.05)
      ..strokeCap = StrokeCap.round;
    c.drawLine(Offset(r.left + s * 0.2, r.top + s * 0.5), Offset(r.left + s * 0.5, r.top + s * 0.2), hi);
    c.drawLine(Offset(r.left + s * 0.35, r.top + s * 0.65), Offset(r.left + s * 0.65, r.top + s * 0.35), hi..color = const Color(0x66FFFFFF));
    c.drawRRect(
      rr,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = const Color(0xFFFFFFFF),
    );
  }

  void _puddle(Canvas c, int i) {
    final r = _cell(i, s * 0.18);
    c.drawOval(r, Paint()..color = const Color(0x445FB8E8));
  }

  void _cooling(Canvas c, int i) {
    final r = _cell(i, s * 0.06);
    final a = 0.35 + 0.15 * sin(_t * 2 + i * 0.7);
    c.drawRRect(
      RRect.fromRectAndRadius(r, Radius.circular(s * 0.18)),
      Paint()..color = const Color(0xFF3FA9F5).withValues(alpha: a),
    );
    // Snowflake: three crossing strokes.
    final f = Paint()
      ..color = const Color(0xCCE8F6FF)
      ..strokeWidth = max(1, s * 0.04)
      ..strokeCap = StrokeCap.round;
    final cc = r.center;
    for (var k = 0; k < 3; k++) {
      final ang = k * pi / 3 + _t * 0.3;
      final d = Offset(cos(ang), sin(ang)) * (s * 0.24);
      c.drawLine(cc - d, cc + d, f);
    }
  }

  void _gate(Canvas c, int i, bool open) {
    final r = _cell(i, s * 0.04);
    if (open) {
      c.drawRRect(
        RRect.fromRectAndRadius(r, Radius.circular(s * 0.12)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * 0.06
          ..color = const Color(0x99FFC24B),
      );
      return;
    }
    c.drawRRect(
      RRect.fromRectAndRadius(r, Radius.circular(s * 0.12)),
      Paint()..shader = Gradient.linear(r.topCenter, r.bottomCenter, const [Color(0xFF8A2A14), Color(0xFF3A120A)]),
    );
    final bar = Paint()
      ..color = const Color(0xFFFF8A3D).withValues(alpha: 0.75 + 0.25 * sin(_t * 4))
      ..strokeWidth = s * 0.07
      ..strokeCap = StrokeCap.round;
    for (var k = 1; k <= 3; k++) {
      final x = r.left + r.width * k / 4;
      c.drawLine(Offset(x, r.top + s * 0.12), Offset(x, r.bottom - s * 0.12), bar);
    }
    final label = _gateLabel;
    if (label != null) {
      c.drawCircle(r.center, s * 0.26, Paint()..color = const Color(0xEE1A0A06));
      label.paint(c, r.center - Offset(label.width / 2, label.height / 2));
    }
  }

  void _crystal(Canvas c, int i) {
    final cc = _cell(i).center + Offset(0, sin(_t * 2.5 + i) * s * 0.05);
    final w = s * 0.24 * (0.85 + 0.15 * cos(_t * 1.7 + i)), h = s * 0.34;
    c.drawCircle(
      cc,
      s * 0.42,
      Paint()
        ..shader = Gradient.radial(cc, s * 0.42, const [Color(0x665CF2FF), Color(0x005CF2FF)]),
    );
    final gem = Path()
      ..moveTo(cc.dx, cc.dy - h)
      ..lineTo(cc.dx + w, cc.dy)
      ..lineTo(cc.dx, cc.dy + h)
      ..lineTo(cc.dx - w, cc.dy)
      ..close();
    c.drawPath(
      gem,
      Paint()..shader = Gradient.linear(Offset(cc.dx, cc.dy - h), Offset(cc.dx, cc.dy + h), const [Color(0xFFE6FFFF), Color(0xFF5CF2FF), Color(0xFFB46CFF)], const [0, 0.45, 1]),
    );
    c.drawLine(
      Offset(cc.dx - w, cc.dy),
      Offset(cc.dx + w, cc.dy),
      Paint()
        ..color = const Color(0x88FFFFFF)
        ..strokeWidth = 1,
    );
  }

  void _core(Canvas c, int i) {
    final cc = _cell(i).center;
    final pulse = 0.5 + 0.5 * sin(_t * 3);
    final boost = _coreBoost;
    c.drawCircle(
      cc,
      s * (0.9 + boost * 1.5),
      Paint()
        ..shader = Gradient.radial(cc, s * (0.9 + boost * 1.5), [
          const Color(0xFFFFC24B).withValues(alpha: 0.35 + 0.15 * pulse + boost * 0.4),
          const Color(0x00FF6A1A),
        ]),
    );
    // Rotating rays.
    final ray = Paint()
      ..color = const Color(0x66FFE6B0)
      ..strokeWidth = max(1, s * 0.04)
      ..strokeCap = StrokeCap.round;
    for (var k = 0; k < 8; k++) {
      final a = k * pi / 4 + _t * 0.8;
      c.drawLine(cc + Offset(cos(a), sin(a)) * s * 0.3, cc + Offset(cos(a), sin(a)) * s * (0.46 + 0.04 * pulse), ray);
    }
    c.drawCircle(
      cc,
      s * 0.26,
      Paint()..shader = Gradient.radial(cc - Offset(s * 0.06, s * 0.06), s * 0.3, const [Color(0xFFFFFFFF), Color(0xFFFFC24B), Color(0xFFFF6A1A)], const [0, 0.4, 1]),
    );
    c.drawCircle(
      cc,
      s * (0.34 + 0.05 * pulse),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = max(1, s * 0.04)
        ..color = const Color(0xCCFFC24B),
    );
  }

  void _vent(Canvas c, int i, Dir d) {
    final r = _cell(i, s * 0.06);
    c.drawRRect(RRect.fromRectAndRadius(r, Radius.circular(s * 0.18)), Paint()..color = const Color(0xFF3A1A10));
    final chevron = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = max(1.5, s * 0.07)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final dir = Offset(d.dx.toDouble(), d.dy.toDouble());
    final side = Offset(-dir.dy, dir.dx);
    for (var k = 0; k < 2; k++) {
      final phase = (_t * 1.5 + k * 0.5) % 1.0;
      final tip = r.center + dir * (s * (-0.2 + phase * 0.4));
      chevron.color = const Color(0xFFFFB347).withValues(alpha: sin(phase * pi));
      c.drawPath(
        Path()
          ..moveTo((tip - dir * s * 0.14 + side * s * 0.16).dx, (tip - dir * s * 0.14 + side * s * 0.16).dy)
          ..lineTo(tip.dx, tip.dy)
          ..lineTo((tip - dir * s * 0.14 - side * s * 0.16).dx, (tip - dir * s * 0.14 - side * s * 0.16).dy),
        chevron,
      );
    }
  }
}
