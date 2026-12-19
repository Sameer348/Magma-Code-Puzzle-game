import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../../models/level.dart';
import '../magma_core_game.dart';

/// A cold drip patrolling its track one cell per swipe.
class HazardComponent extends PositionComponent with HasGameReference<MagmaCoreGame> {
  HazardComponent(this.hazard);
  final Hazard hazard;
  Vector2 _from = Vector2.zero();
  Vector2 _to = Vector2.zero();
  double _k = 1;
  double _t = 0;

  bool get isMoving => _k < 1;

  void snap(int tick) {
    _to = game.center(hazard.at(tick));
    _from = _to.clone();
    _k = 1;
    position.setFrom(_to);
  }

  void moveTo(int tick) {
    _from = position.clone();
    _to = game.center(hazard.at(tick));
    _k = 0;
  }

  @override
  void update(double dt) {
    _t += dt;
    if (_k < 1) {
      _k = min(1, _k + dt / 0.2);
      final e = 1 - pow(1 - _k, 3).toDouble();
      position.setFrom(_from + (_to - _from) * e);
    }
  }

  @override
  void render(Canvas canvas) {
    final s = game.tile;
    final bob = sin(_t * 4) * s * 0.03;
    canvas.drawCircle(
      Offset(0, bob),
      s * 0.6,
      Paint()..shader = Gradient.radial(Offset(0, bob), s * 0.6, const [Color(0x663FA9F5), Color(0x003FA9F5)]),
    );
    // Teardrop pointing up.
    final r = s * 0.24;
    final drop = Path()
      ..moveTo(0, bob - r * 1.7)
      ..quadraticBezierTo(r * 1.1, bob - r * 0.2, r, bob + r * 0.2)
      ..arcToPoint(Offset(-r, bob + r * 0.2), radius: Radius.circular(r), clockwise: true)
      ..quadraticBezierTo(-r * 1.1, bob - r * 0.2, 0, bob - r * 1.7)
      ..close();
    canvas.drawPath(
      drop,
      Paint()..shader = Gradient.linear(Offset(0, bob - r * 1.7), Offset(0, bob + r * 1.2), const [Color(0xFFFFFFFF), Color(0xFF9FE3FF), Color(0xFF3FA9F5)], const [0, 0.35, 1]),
    );
    canvas.drawCircle(Offset(-r * 0.35, bob - r * 0.1), r * 0.18, Paint()..color = const Color(0xCCFFFFFF));
  }
}
