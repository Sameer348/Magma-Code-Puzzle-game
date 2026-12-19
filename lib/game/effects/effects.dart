import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/particles.dart';
import 'package:flutter/painting.dart' show TextPainter, TextSpan, TextStyle, FontWeight;

final _rng = Random();

/// Marker for one-shot visual effects, cleared on restart.
abstract class FxComponent extends PositionComponent {
  FxComponent({super.position, super.priority = 8});
}

/// Glowing sparks flying out of [at] and fading.
ParticleSystemComponent burst(
  Vector2 at,
  List<Color> colors,
  int count,
  double speed, {
  double gravity = 0,
}) {
  final paint = Paint();
  return ParticleSystemComponent(
    position: at,
    priority: 8,
    particle: Particle.generate(
      count: count,
      lifespan: 0.7,
      generator: (i) {
        final a = _rng.nextDouble() * pi * 2;
        final v = speed * (0.3 + _rng.nextDouble() * 0.7);
        final color = colors[i % colors.length];
        final r = speed * (0.015 + _rng.nextDouble() * 0.025);
        return AcceleratedParticle(
          speed: Vector2(cos(a), sin(a)) * v,
          acceleration: Vector2(0, gravity) - Vector2(cos(a), sin(a)) * v,
          child: ComputedParticle(
            renderer: (c, p) {
              paint.color = color.withValues(alpha: 1 - p.progress);
              c.drawCircle(Offset.zero, r * (1 - p.progress * 0.5), paint);
            },
          ),
        );
      },
    ),
  );
}

/// Soft white puffs rising and spreading (ice melting, cooling, vents).
ParticleSystemComponent steam(Vector2 at, int count, double size) {
  final paint = Paint();
  return ParticleSystemComponent(
    position: at,
    priority: 8,
    particle: Particle.generate(
      count: count,
      lifespan: 1.1,
      generator: (i) => AcceleratedParticle(
        position: Vector2((_rng.nextDouble() - 0.5) * size * 0.6, 0),
        speed: Vector2((_rng.nextDouble() - 0.5) * size, -size * (0.8 + _rng.nextDouble())),
        child: ComputedParticle(
          renderer: (c, p) {
            paint.color = const Color(0xFFE8F6FF).withValues(alpha: 0.45 * (1 - p.progress));
            c.drawCircle(Offset.zero, size * (0.12 + p.progress * 0.3), paint);
          },
        ),
      ),
    ),
  );
}

/// A small lava bubble that swells and pops on the magma.
ParticleSystemComponent bubble(Vector2 at, double tile) {
  final paint = Paint();
  final off = Vector2((_rng.nextDouble() - 0.5) * tile * 0.5, (_rng.nextDouble() - 0.5) * tile * 0.3);
  return ParticleSystemComponent(
    position: at + off,
    priority: 6,
    particle: AcceleratedParticle(
      lifespan: 0.6,
      speed: Vector2(0, -tile * 0.4),
      child: ComputedParticle(
        renderer: (c, p) {
          final r = tile * 0.08 * (0.4 + p.progress);
          paint
            ..style = PaintingStyle.stroke
            ..strokeWidth = max(1, tile * 0.025)
            ..color = const Color(0xFFFFE08A).withValues(alpha: 1 - p.progress);
          c.drawCircle(Offset.zero, r, paint);
        },
      ),
    ),
  );
}

/// Expanding glowing ring.
class Shockwave extends FxComponent {
  Shockwave(Vector2 at, this.color, this.maxRadius, this.duration) : super(position: at);
  final Color color;
  final double maxRadius;
  final double duration;
  double _t = 0;
  final _paint = Paint()..style = PaintingStyle.stroke;

  @override
  void update(double dt) {
    _t += dt;
    if (_t >= duration) removeFromParent();
  }

  @override
  void render(Canvas canvas) {
    final k = (_t / duration).clamp(0.0, 1.0);
    final e = 1 - pow(1 - k, 3).toDouble();
    _paint
      ..strokeWidth = maxRadius * 0.08 * (1 - k) + 1
      ..color = color.withValues(alpha: 1 - k);
    canvas.drawCircle(Offset.zero, maxRadius * e, _paint);
  }
}

/// Full-screen flash that fades out.
class ScreenFlash extends FxComponent {
  ScreenFlash(this.color) : super(priority: 20);
  final Color color;
  double _t = 0;

  @override
  void update(double dt) {
    _t += dt;
    if (_t > 0.5) removeFromParent();
  }

  @override
  void render(Canvas canvas) {
    final g = findGame()!;
    canvas.drawRect(
      Rect.fromLTWH(0, 0, g.size.x, g.size.y),
      Paint()..color = color.withValues(alpha: 0.35 * (1 - _t / 0.5).clamp(0, 1)),
    );
  }
}

/// "+1" that floats up and fades.
class FloatingText extends FxComponent {
  FloatingText(String text, Vector2 at, Color color, double size)
    : _tp = TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(color: color, fontSize: size, fontWeight: FontWeight.w900),
        ),
        textDirection: TextDirection.ltr,
      )..layout(),
      _rise = size * 2,
      super(position: at);
  final TextPainter _tp;
  final double _rise;
  double _t = 0;

  @override
  void update(double dt) {
    _t += dt;
    if (_t > 0.9) removeFromParent();
  }

  @override
  void render(Canvas canvas) {
    final k = _t / 0.9;
    canvas.saveLayer(null, Paint()..color = const Color(0xFFFFFFFF).withValues(alpha: (1 - k).clamp(0, 1)));
    _tp.paint(canvas, Offset(-_tp.width / 2, -_tp.height / 2 - _rise * k));
    canvas.restore();
  }
}
