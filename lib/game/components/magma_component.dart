import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../../models/level.dart';
import '../magma_core_game.dart';

/// The glowing magma blob. Follows a path cell by cell, wobbling and
/// stretching as it flows.
class MagmaComponent extends PositionComponent with HasGameReference<MagmaCoreGame> {
  List<Vector2> _path = const [];
  int _seg = 0;
  double _segT = 0;
  void Function(int step)? _onStep;
  void Function()? _onDone;
  double _t = 0;
  double _cool = 0; // 0 = molten, 1 = solid rock
  bool _solidifying = false;
  Vector2 _vel = Vector2.zero();
  Vector2 _bump = Vector2.zero();
  final _body = Paint();
  final _glow = Paint();

  bool get isMoving => _seg < _path.length - 1;

  void place(Vector2 p) => position.setFrom(p);

  void reset(Vector2 p) {
    _path = const [];
    _seg = 0;
    _cool = 0;
    _solidifying = false;
    _bump = Vector2.zero();
    place(p);
  }

  void follow(List<Vector2> path, {required void Function(int) onStep, required void Function() onDone}) {
    _path = path;
    _seg = 0;
    _segT = 0;
    _onStep = onStep;
    _onDone = onDone;
    onStep(0);
    if (path.length == 1) {
      // Melted something without moving: finish next frame.
      _path = const [];
      onDone();
    }
  }

  /// Small nudge toward a blocked direction.
  void bump(Dir d) => _bump = Vector2(d.dx.toDouble(), d.dy.toDouble()) * game.tile * 0.12;

  void solidify() => _solidifying = true;

  @override
  void update(double dt) {
    _t += dt;
    if (_solidifying) _cool = min(1, _cool + dt * 1.5);
    _bump.scale(max(0, 1 - dt * 12));
    if (!isMoving) {
      _vel.scale(max(0, 1 - dt * 10));
      return;
    }
    // Accelerates a little over long slides, like a thick fluid.
    final speed = game.tile * (9 + min(_seg, 6) * 1.5);
    var move = speed * dt;
    while (move > 0 && isMoving) {
      final a = _path[_seg], b = _path[_seg + 1];
      final len = a.distanceTo(b);
      final left = len * (1 - _segT);
      if (move >= left) {
        move -= left;
        _seg++;
        _segT = 0;
        position.setFrom(b);
        _onStep?.call(_seg);
      } else {
        _segT += move / len;
        move = 0;
        position.setFrom(a + (b - a) * _segT);
      }
      _vel = (b - a).normalized();
    }
    if (!isMoving) {
      final done = _onDone;
      _onDone = null;
      done?.call();
    }
  }

  @override
  void render(Canvas canvas) {
    final s = game.tile;
    canvas.save();
    canvas.translate(_bump.x, _bump.y);
    final r = s * 0.36;
    final hot = 1 - _cool;
    _glow.shader = Gradient.radial(Offset.zero, s * 1.2, [
      Color.lerp(const Color(0x00FF6A1A), const Color(0x88FF6A1A), hot)!,
      const Color(0x00FF6A1A),
    ]);
    canvas.drawCircle(Offset.zero, s * 1.2, _glow);
    // Stretch along the flow direction.
    final moving = _vel.length;
    final ang = atan2(_vel.y, _vel.x);
    canvas.rotate(ang);
    canvas.scale(1 + 0.25 * moving, 1 - 0.15 * moving);
    canvas.rotate(-ang);
    final blob = Path();
    const n = 18;
    for (var k = 0; k <= n; k++) {
      final th = k / n * pi * 2;
      final rr = r * (1 + hot * (0.07 * sin(3 * th + _t * 4) + 0.05 * sin(5 * th - _t * 3)));
      final pt = Offset(cos(th) * rr, sin(th) * rr);
      k == 0 ? blob.moveTo(pt.dx, pt.dy) : blob.lineTo(pt.dx, pt.dy);
    }
    blob.close();
    _body.shader = Gradient.radial(Offset(-r * 0.25, -r * 0.25), r * 1.3, [
      Color.lerp(const Color(0xFF6B6461), const Color(0xFFFFF3B0), hot)!,
      Color.lerp(const Color(0xFF4A4240), const Color(0xFFFF8A1A), hot)!,
      Color.lerp(const Color(0xFF2B2624), const Color(0xFFD12A12), hot)!,
    ], const [0, 0.45, 1]);
    canvas.drawPath(blob, _body);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(-r * 0.3, -r * 0.35), width: r * 0.5, height: r * 0.3),
      Paint()..color = const Color(0xFFFFFFFF).withValues(alpha: 0.55 * hot),
    );
    canvas.restore();
  }
}
