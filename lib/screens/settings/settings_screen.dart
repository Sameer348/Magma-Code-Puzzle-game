import 'package:flutter/material.dart';

import '../../app/routes.dart';
import '../../app/theme.dart';
import '../../legal/legal_content.dart';
import '../../services/audio_service.dart';
import '../../services/local_storage.dart';
import '../../widgets/common.dart';
import '../legal/legal_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) => const MagmaPage(title: 'Settings', child: SettingsPanel());
}

/// Settings controls, also shown inside the pause menu's sound section.
class SettingsPanel extends StatelessWidget {
  const SettingsPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final s = LocalStorage.instance;
    void apply() {
      s.saveSettings();
      AudioService.instance.refresh();
    }

    return ListenableBuilder(
      listenable: s,
      builder: (context, _) => Constrained(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            _Section('AUDIO', [
              _SliderRow(
                icon: Icons.music_note_rounded,
                label: 'Music',
                value: s.musicVolume,
                enabled: !s.muted,
                onChanged: (v) {
                  s.musicVolume = v;
                  apply();
                },
              ),
              _SliderRow(
                icon: Icons.graphic_eq_rounded,
                label: 'Sound effects',
                value: s.sfxVolume,
                enabled: !s.muted,
                onChanged: (v) {
                  s.sfxVolume = v;
                  apply();
                },
                onChangeEnd: (_) => AudioService.instance.play(Sfx.crystal),
              ),
              _SwitchRow(
                icon: Icons.volume_off_rounded,
                label: 'Mute all audio',
                value: s.muted,
                onChanged: (v) {
                  s.muted = v;
                  apply();
                },
              ),
            ]),
            _Section('GAMEPLAY', [
              _SwitchRow(
                icon: Icons.vibration_rounded,
                label: 'Vibration',
                value: s.haptics,
                onChanged: (v) {
                  s.haptics = v;
                  apply();
                },
              ),
              _SwitchRow(
                icon: Icons.lightbulb_outline_rounded,
                label: 'Tutorial tips',
                value: s.hints,
                onChanged: (v) {
                  s.hints = v;
                  apply();
                },
              ),
              _SwitchRow(
                icon: Icons.blur_off_rounded,
                label: 'Reduce effects',
                subtitle: 'Fewer particles, no screen shake. Saves battery.',
                value: s.reducedEffects,
                onChanged: (v) {
                  s.reducedEffects = v;
                  apply();
                },
              ),
            ]),
            _Section('DATA', [
              ListTile(
                leading: const Icon(Icons.restart_alt_rounded, color: MagmaColors.lava),
                title: const Text('Reset progress'),
                subtitle: const Text('Locks all levels again and clears stars.'),
                onTap: () => _confirmReset(context),
              ),
              ListTile(
                leading: const Icon(Icons.privacy_tip_outlined, color: MagmaColors.textDim),
                title: const Text('Privacy Policy'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () {
                  tapFeedback();
                  Navigator.of(context).push(magmaRoute(const LegalScreen(doc: privacyPolicy)));
                },
              ),
              ListTile(
                leading: const Icon(Icons.description_outlined, color: MagmaColors.textDim),
                title: const Text('Terms of Service'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () {
                  tapFeedback();
                  Navigator.of(context).push(magmaRoute(const LegalScreen(doc: termsOfService)));
                },
              ),
              const ListTile(
                leading: Icon(Icons.shield_outlined, color: MagmaColors.textDim),
                title: Text('Your data'),
                subtitle: Text(
                  'Magma Core works fully offline. Progress and settings stay on this device. No account, no ads, no tracking, no data collected.',
                ),
              ),
            ]),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmReset(BuildContext context) async {
    tapFeedback();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Reset all progress?'),
        content: const Text('Every level, star and crystal will be cleared. This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Reset', style: TextStyle(color: MagmaColors.lava)),
          ),
        ],
      ),
    );
    if (ok == true) {
      await LocalStorage.instance.resetProgress();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Progress reset.')));
      }
    }
  }
}

class _Section extends StatelessWidget {
  const _Section(this.title, this.children);
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
          child: Text(title, style: const TextStyle(fontSize: 12, letterSpacing: 2, fontWeight: FontWeight.w800, color: MagmaColors.magma)),
        ),
        Material(
          color: const Color(0xCC1C1110),
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: Color(0x33FF8A3D)),
          ),
          child: Column(children: children),
        ),
      ],
    ),
  );
}

class _SliderRow extends StatelessWidget {
  const _SliderRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.enabled,
    required this.onChanged,
    this.onChangeEnd,
  });
  final IconData icon;
  final String label;
  final double value;
  final bool enabled;
  final ValueChanged<double> onChanged;
  final ValueChanged<double>? onChangeEnd;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
    child: Row(
      children: [
        Icon(icon, color: MagmaColors.textDim),
        const SizedBox(width: 12),
        SizedBox(width: 110, child: Text(label)),
        Expanded(
          child: Slider(
            value: value,
            label: '${(value * 100).round()}%',
            semanticFormatterCallback: (v) => '$label ${(v * 100).round()} percent',
            onChanged: enabled ? onChanged : null,
            onChangeEnd: onChangeEnd,
          ),
        ),
      ],
    ),
  );
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({required this.icon, required this.label, required this.value, required this.onChanged, this.subtitle});
  final IconData icon;
  final String label;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => SwitchListTile(
    secondary: Icon(icon, color: MagmaColors.textDim),
    title: Text(label),
    subtitle: subtitle == null ? null : Text(subtitle!, style: const TextStyle(color: MagmaColors.textDim)),
    value: value,
    onChanged: (v) {
      tapFeedback();
      onChanged(v);
    },
  );
}
