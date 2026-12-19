import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../game/magma_core_game.dart';
import '../../models/level.dart';
import '../../widgets/common.dart';

/// Top bar: pause, level title, restart, heat bar and crystal counter.
class Hud extends StatelessWidget {
  const Hud({super.key, required this.game, required this.level, required this.onPause, required this.onRestart});
  final MagmaCoreGame game;
  final Level level;
  final VoidCallback onPause;
  final VoidCallback onRestart;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: ValueListenableBuilder<HudData>(
        valueListenable: game.hud,
        builder: (context, h, _) => Column(
          children: [
            Row(
              children: [
                RoundIconButton(icon: Icons.pause_rounded, tooltip: 'Pause', onPressed: onPause),
                Expanded(
                  child: Column(
                    children: [
                      Text(
                        'WORLD ${level.world}  ·  LEVEL ${level.indexInWorld}',
                        style: const TextStyle(fontSize: 12, letterSpacing: 2, fontWeight: FontWeight.w800, color: MagmaColors.magma),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        level.name,
                        style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                _Pulse(
                  active: h.trapped,
                  child: RoundIconButton(icon: Icons.refresh_rounded, tooltip: 'Restart level', onPressed: onRestart),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: _HeatBar(heat: h.heat, max: h.maxHeat)),
                const SizedBox(width: 10),
                _Chip(
                  icon: Icons.diamond_rounded,
                  color: MagmaColors.crystal,
                  text: '${h.crystals}/${h.totalCrystals}',
                  semantic: '${h.crystals} of ${h.totalCrystals} crystals',
                ),
                const SizedBox(width: 8),
                _Chip(
                  icon: Icons.swipe_rounded,
                  color: MagmaColors.textDim,
                  text: '${h.moves}',
                  semantic: '${h.moves} moves, par ${level.parMoves}',
                ),
              ],
            ),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: h.trapped
                  ? Container(
                      key: const ValueKey('trapped'),
                      margin: const EdgeInsets.only(top: 10),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xDD3A0E06),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: MagmaColors.lava),
                      ),
                      child: const Text(
                        'The magma is trapped. Tap restart to try again.',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    ),
  );
}

class _HeatBar extends StatelessWidget {
  const _HeatBar({required this.heat, required this.max});
  final int heat;
  final int max;

  @override
  Widget build(BuildContext context) {
    final k = max == 0 ? 0.0 : (heat / max).clamp(0.0, 1.0);
    final low = k <= 0.3;
    return Semantics(
      label: 'Heat $heat of $max',
      excludeSemantics: true,
      child: Container(
        height: 34,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: const Color(0xCC1C1110),
          borderRadius: BorderRadius.circular(17),
          border: Border.all(color: low ? MagmaColors.cold : const Color(0x55FF8A3D)),
        ),
        child: Stack(
          children: [
            LayoutBuilder(
              builder: (_, c) => AnimatedContainer(
                duration: const Duration(milliseconds: 350),
                curve: Curves.easeOutCubic,
                width: c.maxWidth * k,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(13),
                  gradient: LinearGradient(
                    colors: low ? const [Color(0xFF3FA9F5), Color(0xFFFF6A1A)] : const [Color(0xFFD12A12), Color(0xFFFF6A1A), Color(0xFFFFC24B)],
                  ),
                ),
              ),
            ),
            Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.local_fire_department_rounded, size: 16),
                  const SizedBox(width: 4),
                  Text('HEAT  $heat', style: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1, fontSize: 13)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.icon, required this.color, required this.text, required this.semantic});
  final IconData icon;
  final Color color;
  final String text;
  final String semantic;

  @override
  Widget build(BuildContext context) => Semantics(
    label: semantic,
    excludeSemantics: true,
    child: Container(
      height: 34,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: const Color(0xCC1C1110),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: const Color(0x55FF8A3D)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 5),
          Text(text, style: const TextStyle(fontWeight: FontWeight.w900)),
        ],
      ),
    ),
  );
}

/// Gently pulses its child to draw attention (the restart button when stuck).
class _Pulse extends StatefulWidget {
  const _Pulse({required this.active, required this.child});
  final bool active;
  final Widget child;

  @override
  State<_Pulse> createState() => _PulseState();
}

class _PulseState extends State<_Pulse> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));

  @override
  void didUpdateWidget(_Pulse old) {
    super.didUpdateWidget(old);
    widget.active ? _c.repeat(reverse: true) : _c.reset();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ScaleTransition(
    scale: Tween(begin: 1.0, end: 1.15).animate(CurvedAnimation(parent: _c, curve: Curves.easeInOut)),
    child: widget.child,
  );
}

/// Tutorial tip pinned to the bottom of the screen.
class HintCard extends StatelessWidget {
  const HintCard({super.key, required this.text, required this.onClose});
  final String text;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) => Positioned(
    left: 12,
    right: 12,
    bottom: 0,
    child: SafeArea(
      top: false,
      child: Constrained(
        child: Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.fromLTRB(14, 10, 4, 10),
          decoration: BoxDecoration(
            color: const Color(0xEE24130E),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: MagmaColors.gold.withValues(alpha: 0.6)),
            boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 14)],
          ),
          child: Row(
            children: [
              const Icon(Icons.lightbulb_rounded, color: MagmaColors.gold),
              const SizedBox(width: 10),
              Expanded(child: Text(text, style: const TextStyle(fontSize: 14, height: 1.35))),
              IconButton(
                tooltip: 'Hide tip',
                icon: const Icon(Icons.close_rounded, color: MagmaColors.textDim),
                onPressed: onClose,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
