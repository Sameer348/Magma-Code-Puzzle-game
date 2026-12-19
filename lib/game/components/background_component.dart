import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../magma_core_game.dart';

/// Layered cavern backdrop: tinted gradient, three parallax rock layers
/// that drift with the magma, and rising embers. Tint changes per world.
class BackgroundComponent extends Component with HasGameReference<MagmaCoreGame> {
  BackgroundComponent(this.world);
  final int world;

  static const _tints = [
    [Color(0xFF1A0A07), Color(0xFF3A1408)],
    [Color(0xFF140A1E), Color(0xFF2E1238)],
    [Color(0xFF07121C), Color(0xFF14283A)],
    [Color(0xFF1E0604), Color(0xFF4A0E06)],
    [Color(0xFF1E1004), Color(0xFF5A2A06)],
  ];
  static const _rockShades = [Color(0xFF120806), Color(0xFF1A0D0A), Color(0xFF24130E)];

  final List<Path> _layers = [];
  final List<_Ember> _embers = [];
  final _rng = Random(3);
  Vector2 _size = Vector2.zero();
  final _paint = Paint();

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    _size = size.clone();
    _layers
      ..clear()
      ..addAll([for (var k = 0; k < 3; k++) _ridge(k)]);
    if (_embers.isEmpty) {
      for (var i = 0; i < (game.reducedEffects ? 12 : 36); i++) {
        _embers.add(_Ember(_rng.nextDouble(), _rng.nextDouble(), 0.3 + _rng.nextDouble(), _rng.nextDouble() * 6));
      }
    }
  }

  /// Jagged rock silhouette rising from the bottom (and hanging from the top).
  Path _ridge(int k) {
    final r = Random(world * 10 + k);
    final w = _size.x * 1.3, h = _size.y;
    final base = h * (0.72 + k * 0.08);
    final p = Path()..moveTo(-w * 0.15, h);
    for (var x = -w * 0.15; x <= w; x += w / 14) {
      p.lineTo(x, base - r.nextDouble() * h * (0.18 - k * 0.04));
    }
    p
      ..lineTo(w, h)
      ..close();
    final top = Path()..moveTo(-w * 0.15, 0);
    for (var x = -w * 0.15; x <= w; x += w / 18) {
      top.lineTo(x, h * (0.04 + k * 0.02) + r.nextDouble() * h * 0.08 * (3 - k) / 3);
    }
    top
      ..lineTo(w, 0)
      ..close();
    return p..addPath(top, Offset.zero);
  }

  @override
  void update(double dt) {
    for (final e in _embers) {
      e.y -= dt * 0.03 * e.speed;
      e.phase += dt;
      if (e.y < -0.02) {
        e.y = 1.02;
        e.x = _rng.nextDouble();
      }
    }
  }

  @override
  void render(Canvas canvas) {
    final rect = Rect.fromLTWH(0, 0, _size.x, _size.y);
    final tint = _tints[(world - 1).clamp(0, 4)];
    _paint.shader = Gradient.linear(rect.topCenter, rect.bottomCenter, tint);
    canvas.drawRect(rect, _paint);
    _paint.shader = Gradient.radial(
      Offset(_size.x / 2, _size.y * 1.05),
      _size.y * 0.6,
      const [Color(0x66FF4A12), Color(0x00FF4A12)],
    );
    canvas.drawRect(rect, _paint);
    _paint.shader = null;
    // Parallax: deeper layers follow the magma less.
    final mx = game.isLoaded ? (game.magma.position.x / max(1, _size.x) - 0.5) : 0.0;
    for (var k = 0; k < _layers.length; k++) {
      canvas.save();
      canvas.translate(-_size.x * 0.12 - mx * (k + 1) * 10, 0);
      _paint.color = _rockShades[k];
      canvas.drawPath(_layers[k], _paint);
      canvas.restore();
    }
    for (final e in _embers) {
      final a = (0.35 + 0.35 * sin(e.phase * 3)) * e.speed.clamp(0, 1);
      _paint.color = const Color(0xFFFF9A3D).withValues(alpha: a);
      canvas.drawCircle(Offset(e.x * _size.x + sin(e.phase) * 6, e.y * _size.y), 1.2 + e.speed * 1.2, _paint);
    }
  }
}

class _Ember {
  _Ember(this.x, this.y, this.speed, this.phase);
  double x, y, speed, phase;
}
