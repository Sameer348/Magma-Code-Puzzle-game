import 'package:flutter/material.dart';

import '../../app/routes.dart';
import '../../app/theme.dart';
import '../../services/audio_service.dart';
import '../../services/level_service.dart';
import '../../services/local_storage.dart';
import '../../widgets/common.dart';
import '../../widgets/core_orb.dart';
import '../home/home_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, this.initAudio = true, this.minDuration = const Duration(milliseconds: 1600)});
  final bool initAudio;
  final Duration minDuration;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      await Future.wait([
        LevelService.instance.load(),
        LocalStorage.instance.load(),
        Future<void>.delayed(widget.minDuration),
      ]);
      if (widget.initAudio) await AudioService.instance.init();
      if (!mounted) return;
      Navigator.of(context).pushReplacement(magmaRoute(const HomeScreen()));
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: MagmaBackdrop(
      child: Center(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 900),
          curve: Curves.easeOutCubic,
          builder: (_, v, child) => Opacity(
            opacity: v,
            child: Transform.scale(scale: 0.9 + 0.1 * v, child: child),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CoreOrb(size: 180),
              const SizedBox(height: 20),
              const GameTitle(),
              const SizedBox(height: 28),
              if (_error == null)
                const SizedBox(
                  width: 28,
                  height: 28,
                  child: CircularProgressIndicator(strokeWidth: 2.5, color: MagmaColors.magma),
                )
              else ...[
                const Text('The game data could not be loaded.', style: TextStyle(color: MagmaColors.textDim)),
                const SizedBox(height: 12),
                MagmaButton(label: 'TRY AGAIN', onPressed: _load, width: 200),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}

class GameTitle extends StatelessWidget {
  const GameTitle({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    label: "Magma Core. Shape the Earth's Core",
    excludeSemantics: true,
    child: Column(
      children: [
        ShaderMask(
          shaderCallback: (r) => const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFFE6B0), Color(0xFFFFB347), Color(0xFFFF6A1A)],
          ).createShader(r),
          child: const Text(
            'MAGMA CORE',
            style: TextStyle(fontSize: 44, fontWeight: FontWeight.w900, letterSpacing: 4, color: Colors.white, height: 1),
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          "SHAPE THE EARTH'S CORE",
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, letterSpacing: 4, color: MagmaColors.textDim),
        ),
      ],
    ),
  );
}
