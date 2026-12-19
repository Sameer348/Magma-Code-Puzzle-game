import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../legal/legal_content.dart';
import '../../widgets/common.dart';

class LegalScreen extends StatelessWidget {
  const LegalScreen({super.key, required this.doc});
  final LegalDoc doc;

  @override
  Widget build(BuildContext context) => MagmaPage(
    title: doc.title,
    child: Constrained(
      maxWidth: 680,
      child: SelectionArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
          children: [
            Text('Effective date: $legalEffectiveDate', style: const TextStyle(color: MagmaColors.textDim)),
            const SizedBox(height: 14),
            Text(doc.intro, style: const TextStyle(fontSize: 15, height: 1.5)),
            for (final s in doc.sections) ...[
              const SizedBox(height: 22),
              Semantics(
                header: true,
                child: Text(s.heading, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: MagmaColors.gold)),
              ),
              for (final p in s.paragraphs) ...[
                const SizedBox(height: 8),
                Text(p, style: const TextStyle(fontSize: 15, height: 1.5)),
              ],
            ],
          ],
        ),
      ),
    ),
  );
}
