import 'package:flutter/material.dart';

import '../../app/routes.dart';
import '../../app/theme.dart';
import '../../services/level_service.dart';
import '../../services/local_storage.dart';
import '../../widgets/common.dart';
import '../gameplay/gameplay_screen.dart';

class LevelsScreen extends StatelessWidget {
  const LevelsScreen({super.key, required this.world});
  final int world;

  @override
  Widget build(BuildContext context) {
    final store = LocalStorage.instance;
    final data = LevelService.instance.worlds[world - 1];
    final accent = MagmaColors.worlds[world - 1];
    return MagmaPage(
      title: data.name,
      tint: accent,
      child: ListenableBuilder(
        listenable: store,
        builder: (context, _) => Constrained(
          child: GridView.builder(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 96,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 0.9,
            ),
            itemCount: LevelService.perWorld,
            itemBuilder: (context, i) {
              final n = data.firstLevel + i;
              return _LevelTile(
                number: n,
                accent: accent,
                unlocked: store.isUnlocked(n),
                stars: store.record(n)?.stars ?? 0,
              );
            },
          ),
        ),
      ),
    );
  }
}

class _LevelTile extends StatelessWidget {
  const _LevelTile({required this.number, required this.accent, required this.unlocked, required this.stars});
  final int number;
  final Color accent;
  final bool unlocked;
  final int stars;

  @override
  Widget build(BuildContext context) {
    final n = (number - 1) % LevelService.perWorld + 1;
    final done = stars > 0;
    return Semantics(
      button: true,
      enabled: unlocked,
      label: 'Level $n${unlocked ? (done ? ', $stars stars' : '') : ', locked'}',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: () {
          tapFeedback();
          if (unlocked) {
            Navigator.of(context).push(magmaRoute(GameplayScreen(levelNumber: number)));
          } else {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(const SnackBar(content: Text('Complete the previous level first.')));
          }
        },
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: unlocked
                ? LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: done ? [accent.withValues(alpha: 0.75), accent.withValues(alpha: 0.3)] : const [Color(0xFF4A2A20), Color(0xFF2A1812)],
                  )
                : null,
            color: unlocked ? null : const Color(0x661C1110),
            border: Border.all(color: unlocked ? accent.withValues(alpha: 0.7) : const Color(0x22FFFFFF), width: 1.2),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              unlocked
                  ? Text('$n', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900))
                  : const Icon(Icons.lock_rounded, color: Color(0x66FFFFFF)),
              const SizedBox(height: 4),
              if (unlocked) StarRow(stars: stars),
            ],
          ),
        ),
      ),
    );
  }
}
