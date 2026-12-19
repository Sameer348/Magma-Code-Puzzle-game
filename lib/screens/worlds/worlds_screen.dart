import 'package:flutter/material.dart';

import '../../app/routes.dart';
import '../../app/theme.dart';
import '../../services/level_service.dart';
import '../../services/local_storage.dart';
import '../../widgets/common.dart';
import '../levels/levels_screen.dart';

const worldBlurbs = [
  'Learn to guide the magma through its first tunnels.',
  'Energy crystals power the ancient lava gates.',
  'Melt through ice deep below the frozen crust.',
  'Pressure vents and cold drips guard the tunnels.',
  'Every trick at once. The heart of the planet waits.',
];

const worldIcons = [
  Icons.terrain_rounded,
  Icons.diamond_rounded,
  Icons.ac_unit_rounded,
  Icons.volcano_rounded,
  Icons.brightness_7_rounded,
];

class WorldsScreen extends StatelessWidget {
  const WorldsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = LocalStorage.instance;
    return MagmaPage(
      title: 'Worlds',
      child: ListenableBuilder(
        listenable: store,
        builder: (context, _) => Constrained(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              for (final w in LevelService.instance.worlds)
                _WorldCard(world: w, unlocked: store.isWorldUnlocked(w.number)),
            ],
          ),
        ),
      ),
    );
  }
}

class _WorldCard extends StatelessWidget {
  const _WorldCard({required this.world, required this.unlocked});
  final WorldData world;
  final bool unlocked;

  @override
  Widget build(BuildContext context) {
    final store = LocalStorage.instance;
    final accent = MagmaColors.worlds[world.number - 1];
    final done = store.worldCompleted(world.number);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Semantics(
        button: true,
        enabled: unlocked,
        label: 'World ${world.number}, ${world.name}. ${unlocked ? '$done of 20 levels complete' : 'Locked. Finish the previous world to unlock.'}',
        excludeSemantics: true,
        child: GestureDetector(
          onTap: () {
            tapFeedback();
            if (unlocked) {
              Navigator.of(context).push(magmaRoute(LevelsScreen(world: world.number)));
            } else {
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(const SnackBar(content: Text('Finish the previous world to unlock this one.')));
            }
          },
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 200),
            opacity: unlocked ? 1 : 0.55,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [accent.withValues(alpha: 0.35), const Color(0xEE1C1110)],
                ),
                border: Border.all(color: accent.withValues(alpha: 0.6)),
                boxShadow: [BoxShadow(color: accent.withValues(alpha: 0.18), blurRadius: 18)],
              ),
              child: Row(
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(colors: [accent, accent.withValues(alpha: 0.2)]),
                    ),
                    child: Icon(unlocked ? worldIcons[world.number - 1] : Icons.lock_rounded, size: 32, color: Colors.white),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('WORLD ${world.number}', style: TextStyle(fontSize: 12, letterSpacing: 2, fontWeight: FontWeight.w800, color: accent)),
                        const SizedBox(height: 2),
                        Text(world.name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
                        const SizedBox(height: 4),
                        Text(worldBlurbs[world.number - 1], style: const TextStyle(fontSize: 13, color: MagmaColors.textDim)),
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: done / LevelService.perWorld,
                            minHeight: 6,
                            color: accent,
                            backgroundColor: const Color(0x33FFFFFF),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Text('$done/20', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                            const Spacer(),
                            const Icon(Icons.star_rounded, size: 14, color: MagmaColors.gold),
                            Text(' ${store.worldStars(world.number)}/60', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
