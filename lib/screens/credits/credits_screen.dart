import 'package:flutter/material.dart';

import '../../app/routes.dart';
import '../../app/theme.dart';
import '../../legal/legal_content.dart';
import '../../widgets/common.dart';
import '../../widgets/core_orb.dart';
import '../legal/legal_screen.dart';

class CreditsScreen extends StatelessWidget {
  const CreditsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    Widget block(String title, String body) => Padding(
      padding: const EdgeInsets.only(bottom: 22),
      child: Column(
        children: [
          Text(title, style: const TextStyle(fontSize: 12, letterSpacing: 2, fontWeight: FontWeight.w800, color: MagmaColors.magma)),
          const SizedBox(height: 6),
          Text(body, textAlign: TextAlign.center, style: const TextStyle(fontSize: 15, height: 1.45)),
        ],
      ),
    );
    return MagmaPage(
      title: 'Credits',
      child: Constrained(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
          children: [
            const Center(child: CoreOrb(size: 110)),
            const SizedBox(height: 12),
            const Text(
              "MAGMA CORE\nShape the Earth's Core",
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, height: 1.3),
            ),
            const SizedBox(height: 24),
            block('GAME DESIGN & DEVELOPMENT', 'The Magma Core team'),
            block('ART', 'Every tile, effect and background is drawn in code,\noriginal to this game.'),
            block('MUSIC & SOUND', 'All music and sound effects were synthesised\nfrom scratch for this game.'),
            block('BUILT WITH', 'Flutter · Flame engine · audioplayers · shared_preferences'),
            block('PRIVACY', 'No ads, no accounts, no tracking.\nYour progress never leaves your device.'),
            Center(
              child: MagmaButton(
                label: 'LICENSES',
                width: 280,
                onPressed: () => showLicensePage(context: context, applicationName: 'Magma Core'),
              ),
            ),
            const SizedBox(height: 12),
            Center(
              child: MagmaButton(
                label: 'PRIVACY POLICY',
                width: 280,
                onPressed: () => Navigator.of(context).push(magmaRoute(const LegalScreen(doc: privacyPolicy))),
              ),
            ),
            const SizedBox(height: 12),
            Center(
              child: MagmaButton(
                label: 'TERMS OF SERVICE',
                width: 280,
                onPressed: () => Navigator.of(context).push(magmaRoute(const LegalScreen(doc: termsOfService))),
              ),
            ),
            const SizedBox(height: 16),
            const Text('Thank you for playing!', textAlign: TextAlign.center, style: TextStyle(color: MagmaColors.textDim)),
          ],
        ),
      ),
    );
  }
}
