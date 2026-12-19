import 'package:flutter/material.dart';

import '../../app/routes.dart';
import '../../app/theme.dart';
import '../../services/level_service.dart';
import '../../services/local_storage.dart';
import '../../widgets/common.dart';
import '../../widgets/core_orb.dart';
import '../credits/credits_screen.dart';
import '../gameplay/gameplay_screen.dart';
import '../settings/settings_screen.dart';
import '../splash/splash_screen.dart';
import '../worlds/worlds_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = LocalStorage.instance;
    return Scaffold(
      body: MagmaBackdrop(
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, c) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: c.maxHeight),
                child: Constrained(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const SizedBox(height: 16),
                      CoreOrb(size: c.maxHeight < 640 ? 120 : 170),
                      const SizedBox(height: 12),
                      const GameTitle(),
                      const SizedBox(height: 18),
                      ListenableBuilder(
                        listenable: store,
                        builder: (_, _) => _Stats(store),
                      ),
                      const SizedBox(height: 28),
                      ListenableBuilder(
                        listenable: store,
                        builder: (context, _) => MagmaButton(
                          label: store.completedCount == 0 ? 'PLAY' : 'CONTINUE  ·  ${store.nextLevel}',
                          icon: Icons.play_arrow_rounded,
                          primary: true,
                          onPressed: () => Navigator.of(context).push(magmaRoute(GameplayScreen(levelNumber: store.nextLevel))),
                        ),
                      ),
                      const SizedBox(height: 14),
                      MagmaButton(
                        label: 'WORLDS',
                        icon: Icons.public_rounded,
                        onPressed: () => Navigator.of(context).push(magmaRoute(const WorldsScreen())),
                      ),
                      const SizedBox(height: 14),
                      MagmaButton(
                        label: 'SETTINGS',
                        icon: Icons.tune_rounded,
                        onPressed: () => Navigator.of(context).push(magmaRoute(const SettingsScreen())),
                      ),
                      const SizedBox(height: 14),
                      MagmaButton(
                        label: 'CREDITS',
                        icon: Icons.info_outline_rounded,
                        onPressed: () => Navigator.of(context).push(magmaRoute(const CreditsScreen())),
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Stats extends StatelessWidget {
  const _Stats(this.store);
  final LocalStorage store;

  @override
  Widget build(BuildContext context) {
    Widget chip(IconData i, Color c, String v, String label) => Semantics(
      label: '$v $label',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0x88201008),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0x33FF8A3D)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(i, size: 16, color: c),
            const SizedBox(width: 6),
            Text(v, style: const TextStyle(fontWeight: FontWeight.w800)),
          ],
        ),
      ),
    );
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      alignment: WrapAlignment.center,
      children: [
        chip(Icons.star_rounded, MagmaColors.gold, '${store.totalStars}', 'stars'),
        chip(Icons.diamond_rounded, MagmaColors.crystal, '${store.totalCrystals}', 'crystals'),
        chip(Icons.flag_rounded, MagmaColors.magma, '${store.completedCount}/${LevelService.total}', 'levels'),
      ],
    );
  }
}
