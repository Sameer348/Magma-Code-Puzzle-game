import 'package:flutter/material.dart';

import '../../app/routes.dart';
import '../../app/theme.dart';
import '../../game/systems/magma_rules.dart';
import '../../models/level.dart';
import '../../services/audio_service.dart';
import '../../services/local_storage.dart';
import '../../widgets/common.dart';
import '../credits/credits_screen.dart';
import '../levels/levels_screen.dart';

void _toLevels(BuildContext context, int world) => Navigator.of(context).pushAndRemoveUntil(
  magmaRoute(LevelsScreen(world: world)),
  (r) => r.isFirst,
);

void _toMenu(BuildContext context) => Navigator.of(context).popUntil((r) => r.isFirst);

/// Dimmed backdrop with a card that scales in.
class _Panel extends StatelessWidget {
  const _Panel({required this.children, this.accent = MagmaColors.magma});
  final List<Widget> children;
  final Color accent;

  @override
  Widget build(BuildContext context) => Positioned.fill(
    child: ColoredBox(
      color: const Color(0xB30A0403),
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.9, end: 1),
              duration: const Duration(milliseconds: 280),
              curve: Curves.easeOutBack,
              builder: (_, v, child) => Transform.scale(scale: v, child: child),
              child: Container(
                constraints: const BoxConstraints(maxWidth: 380),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: [BoxShadow(color: accent.withValues(alpha: 0.3), blurRadius: 30)],
                ),
                child: Material(
                  color: const Color(0xF21C1110),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(28),
                    side: BorderSide(color: accent.withValues(alpha: 0.7), width: 1.4),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(22, 24, 22, 22),
                    child: Column(mainAxisSize: MainAxisSize.min, children: children),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

Widget _title(String t, Color c) => Semantics(
  header: true,
  child: Text(t, textAlign: TextAlign.center, style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, letterSpacing: 2, color: c)),
);

class PauseOverlay extends StatelessWidget {
  const PauseOverlay({super.key, required this.onResume, required this.onRestart, required this.level});
  final VoidCallback onResume;
  final VoidCallback onRestart;
  final Level level;

  @override
  Widget build(BuildContext context) {
    final s = LocalStorage.instance;
    return _Panel(
      children: [
        _title('PAUSED', MagmaColors.text),
        const SizedBox(height: 4),
        Text('${level.name} · Level ${level.indexInWorld}', style: const TextStyle(color: MagmaColors.textDim)),
        const SizedBox(height: 20),
        MagmaButton(label: 'RESUME', icon: Icons.play_arrow_rounded, primary: true, onPressed: onResume),
        const SizedBox(height: 12),
        MagmaButton(label: 'RESTART', icon: Icons.refresh_rounded, onPressed: onRestart),
        const SizedBox(height: 12),
        MagmaButton(label: 'LEVELS', icon: Icons.grid_view_rounded, onPressed: () => _toLevels(context, level.world)),
        const SizedBox(height: 12),
        MagmaButton(label: 'MAIN MENU', icon: Icons.home_rounded, onPressed: () => _toMenu(context)),
        const SizedBox(height: 10),
        ListenableBuilder(
          listenable: s,
          builder: (_, _) => SwitchListTile(
            contentPadding: EdgeInsets.zero,
            secondary: Icon(s.muted ? Icons.volume_off_rounded : Icons.volume_up_rounded, color: MagmaColors.textDim),
            title: const Text('Mute all audio'),
            value: s.muted,
            onChanged: (v) {
              s.muted = v;
              s.saveSettings();
              AudioService.instance.refresh();
            },
          ),
        ),
      ],
    );
  }
}

class CompleteOverlay extends StatelessWidget {
  const CompleteOverlay({
    super.key,
    required this.level,
    required this.state,
    required this.newBest,
    required this.onNext,
    required this.onReplay,
  });
  final Level level;
  final MagmaState state;
  final bool newBest;
  final VoidCallback? onNext;
  final VoidCallback onReplay;

  @override
  Widget build(BuildContext context) {
    final stars = starsFor(level, state);
    final last = onNext == null;
    final worldDone = level.indexInWorld == 20 && !last;
    Widget stat(String k, String v) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Text(k, style: const TextStyle(color: MagmaColors.textDim)),
          const Spacer(),
          Text(v, style: const TextStyle(fontWeight: FontWeight.w800)),
        ],
      ),
    );
    return _Panel(
      accent: MagmaColors.gold,
      children: [
        _title(last ? "EARTH'S CORE\nREACHED!" : 'CORE ACTIVATED!', MagmaColors.gold),
        const SizedBox(height: 14),
        Semantics(
          label: '$stars of 3 stars',
          excludeSemantics: true,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < 3; i++)
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration: Duration(milliseconds: 380 + i * 180),
                  curve: Interval(i * 0.3, 1, curve: Curves.elasticOut),
                  builder: (_, v, _) => Transform.scale(
                    scale: v,
                    child: Icon(
                      i < stars ? Icons.star_rounded : Icons.star_outline_rounded,
                      size: i == 1 ? 64 : 50,
                      color: i < stars ? MagmaColors.gold : const Color(0x55FFE6B0),
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (newBest)
          Container(
            margin: const EdgeInsets.only(top: 6),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: MagmaColors.magma, borderRadius: BorderRadius.circular(10)),
            child: const Text('NEW BEST', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.5, fontSize: 12)),
          ),
        const SizedBox(height: 14),
        stat('Crystals', '${state.crystalCount} / ${level.crystals.length}'),
        stat('Moves', '${state.moves}  (par ${level.parMoves})'),
        stat('Heat left', '${state.heat}'),
        stat('Score', '${scoreFor(level, state)}'),
        if (worldDone || last) ...[
          const SizedBox(height: 10),
          Text(
            last
                ? 'You guided the magma all the way to the heart of the planet. Thank you for playing!'
                : 'World ${level.world} complete! World ${level.world + 1} is now unlocked.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: MagmaColors.gold, fontWeight: FontWeight.w700),
          ),
        ],
        const SizedBox(height: 18),
        if (last)
          MagmaButton(
            label: 'CREDITS',
            icon: Icons.celebration_rounded,
            primary: true,
            onPressed: () => Navigator.of(context).pushAndRemoveUntil(magmaRoute(const CreditsScreen()), (r) => r.isFirst),
          )
        else
          MagmaButton(label: 'NEXT LEVEL', icon: Icons.arrow_forward_rounded, primary: true, onPressed: onNext!),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: MagmaButton(label: 'REPLAY', onPressed: onReplay, width: double.infinity)),
            const SizedBox(width: 10),
            Expanded(child: MagmaButton(label: 'LEVELS', onPressed: () => _toLevels(context, level.world), width: double.infinity)),
          ],
        ),
      ],
    );
  }
}

class FailedOverlay extends StatelessWidget {
  const FailedOverlay({super.key, required this.level, required this.state, required this.onRetry});
  final Level level;
  final MagmaState state;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final quenched = state.status == Status.quenched;
    return _Panel(
      accent: MagmaColors.cold,
      children: [
        Icon(quenched ? Icons.water_drop_rounded : Icons.ac_unit_rounded, size: 52, color: MagmaColors.ice),
        const SizedBox(height: 8),
        _title(quenched ? 'QUENCHED' : 'SOLIDIFIED', MagmaColors.ice),
        const SizedBox(height: 10),
        Text(
          quenched
              ? 'A cold drip hit the magma and turned it to stone.'
              : 'The magma ran out of heat and hardened into rock.',
          textAlign: TextAlign.center,
          style: const TextStyle(height: 1.4),
        ),
        const SizedBox(height: 8),
        Text(
          quenched
              ? 'Tip: drips move one step every swipe. Wait for a gap.'
              : 'Tip: fewer swipes and avoiding blue cooling zones saves heat.',
          textAlign: TextAlign.center,
          style: const TextStyle(color: MagmaColors.textDim, fontSize: 13),
        ),
        const SizedBox(height: 20),
        MagmaButton(label: 'TRY AGAIN', icon: Icons.refresh_rounded, primary: true, onPressed: onRetry),
        const SizedBox(height: 12),
        MagmaButton(label: 'LEVELS', icon: Icons.grid_view_rounded, onPressed: () => _toLevels(context, level.world)),
      ],
    );
  }
}
