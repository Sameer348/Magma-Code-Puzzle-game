import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app/theme.dart';
import '../services/audio_service.dart';
import '../services/local_storage.dart';

void tapFeedback() {
  AudioService.instance.play(Sfx.click);
  if (LocalStorage.instance.haptics) HapticFeedback.selectionClick();
}

/// Animated menu backdrop: dark cave gradient, lava glow and rising embers.
class MagmaBackdrop extends StatefulWidget {
  const MagmaBackdrop({super.key, this.tint = MagmaColors.magma, required this.child});
  final Color tint;
  final Widget child;

  @override
  State<MagmaBackdrop> createState() => _MagmaBackdropState();
}

class _MagmaBackdropState extends State<MagmaBackdrop> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(seconds: 20))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = LocalStorage.instance.reducedEffects || MediaQuery.of(context).disableAnimations;
    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(
          child: CustomPaint(
            painter: _BackdropPainter(still ? null : _c, widget.tint),
          ),
        ),
        widget.child,
      ],
    );
  }
}

class _BackdropPainter extends CustomPainter {
  _BackdropPainter(this.anim, this.tint) : super(repaint: anim);
  final Animation<double>? anim;
  final Color tint;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0E0605), Color(0xFF1E0B06), Color(0xFF3A1206)],
        ).createShader(rect),
    );
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(0, 1.1),
          radius: 0.9,
          colors: [tint.withValues(alpha: 0.45), tint.withValues(alpha: 0)],
        ).createShader(rect),
    );
    final t = (anim?.value ?? 0.3) * 20;
    final rng = Random(11);
    final p = Paint();
    for (var i = 0; i < 40; i++) {
      final speed = 0.3 + rng.nextDouble();
      final x = rng.nextDouble();
      final y = (rng.nextDouble() - t * 0.02 * speed) % 1.0;
      final a = 0.25 + 0.3 * sin(t * 2 + i);
      p.color = const Color(0xFFFF9A3D).withValues(alpha: a.clamp(0, 1));
      canvas.drawCircle(Offset(x * size.width + sin(t + i) * 8, y * size.height), 1 + speed * 1.4, p);
    }
  }

  @override
  bool shouldRepaint(_BackdropPainter old) => old.tint != tint;
}

/// Glowing pill button with a press-down scale.
class MagmaButton extends StatefulWidget {
  const MagmaButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.primary = false,
    this.width = 260,
  });
  final String label;
  final IconData? icon;
  final VoidCallback onPressed;
  final bool primary;
  final double width;

  @override
  State<MagmaButton> createState() => _MagmaButtonState();
}

class _MagmaButtonState extends State<MagmaButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final grad = widget.primary
        ? const [Color(0xFFFFB347), Color(0xFFFF6A1A), Color(0xFFD12A12)]
        : const [Color(0xFF4A2A20), Color(0xFF2E1A14)];
    return Semantics(
      button: true,
      label: widget.label,
      excludeSemantics: true,
      child: GestureDetector(
        onTapDown: (_) => setState(() => _down = true),
        onTapCancel: () => setState(() => _down = false),
        onTapUp: (_) => setState(() => _down = false),
        onTap: () {
          tapFeedback();
          widget.onPressed();
        },
        child: AnimatedScale(
          scale: _down ? 0.96 : 1,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOut,
          child: Container(
            width: widget.width,
            height: 56,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: grad),
              border: Border.all(color: widget.primary ? const Color(0xFFFFD58A) : const Color(0x55FF8A3D), width: 1.2),
              boxShadow: [
                BoxShadow(
                  color: (widget.primary ? MagmaColors.magma : Colors.black).withValues(alpha: 0.45),
                  blurRadius: widget.primary ? 22 : 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (widget.icon != null) ...[
                  Icon(widget.icon, color: MagmaColors.text, size: 22),
                  const SizedBox(width: 10),
                ],
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      widget.label,
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, letterSpacing: 1.2, color: MagmaColors.text),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Round icon button used in the HUD and top bars. 48x48 tap target.
class RoundIconButton extends StatelessWidget {
  const RoundIconButton({super.key, required this.icon, required this.tooltip, required this.onPressed});
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    child: Material(
      color: const Color(0xCC2A1812),
      shape: const CircleBorder(side: BorderSide(color: Color(0x55FF8A3D))),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () {
          tapFeedback();
          onPressed();
        },
        child: SizedBox(width: 48, height: 48, child: Icon(icon, color: MagmaColors.text, size: 24)),
      ),
    ),
  );
}

class StarRow extends StatelessWidget {
  const StarRow({super.key, required this.stars, this.size = 14});
  final int stars;
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$stars of 3 stars',
    excludeSemantics: true,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 3; i++)
          Icon(
            i < stars ? Icons.star_rounded : Icons.star_outline_rounded,
            size: size,
            color: i < stars ? MagmaColors.gold : const Color(0x66FFE6B0),
          ),
      ],
    ),
  );
}

/// Screen with backdrop, a back button and a title.
class MagmaPage extends StatelessWidget {
  const MagmaPage({super.key, required this.title, required this.child, this.tint = MagmaColors.magma});
  final String title;
  final Widget child;
  final Color tint;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: MagmaBackdrop(
      tint: tint,
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
              child: Row(
                children: [
                  RoundIconButton(icon: Icons.arrow_back_rounded, tooltip: 'Back', onPressed: () => Navigator.of(context).pop()),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, letterSpacing: 0.5),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(child: child),
          ],
        ),
      ),
    ),
  );
}

/// Centered content column capped at tablet-friendly width.
class Constrained extends StatelessWidget {
  const Constrained({super.key, required this.child, this.maxWidth = 560});
  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(constraints: BoxConstraints(maxWidth: maxWidth), child: child),
  );
}
