import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../game/magma_core_game.dart';
import '../../game/systems/magma_rules.dart';
import '../../models/level.dart';
import '../../services/audio_service.dart';
import '../../services/level_service.dart';
import '../../services/local_storage.dart';
import 'hud.dart';
import 'overlays.dart';

enum Phase { playing, paused, won, lost }

class GameplayScreen extends StatefulWidget {
  const GameplayScreen({super.key, required this.levelNumber});
  final int levelNumber;

  @override
  State<GameplayScreen> createState() => _GameplayScreenState();
}

class _GameplayScreenState extends State<GameplayScreen> {
  late Level level;
  late MagmaCoreGame game;
  Phase phase = Phase.playing;
  MagmaState? result;
  bool newBest = false;
  bool hintOpen = true;
  Offset _drag = Offset.zero;
  bool _swiped = false;
  final _focus = FocusNode();
  late final AppLifecycleListener _life;
  LocalStorage get store => LocalStorage.instance;

  @override
  void initState() {
    super.initState();
    _start(widget.levelNumber);
    AudioService.instance.setInGame(true);
    // Leaving the app mid-level pauses it, so nothing happens unseen.
    _life = AppLifecycleListener(onHide: () {
      if (phase == Phase.playing) _pause(sound: false);
    });
  }

  @override
  void dispose() {
    _life.dispose();
    _focus.dispose();
    game.hud.dispose();
    AudioService.instance.setInGame(false);
    super.dispose();
  }

  void _start(int n) {
    level = LevelService.instance.level(n);
    game = MagmaCoreGame(
      level: level,
      onEnd: _onEnd,
      onFeedback: _cue,
      reducedEffects: store.reducedEffects || WidgetsBinding.instance.platformDispatcher.accessibilityFeatures.disableAnimations,
    );
    phase = Phase.playing;
    result = null;
    newBest = false;
    hintOpen = true;
  }

  void _cue(GameCue c) {
    final audio = AudioService.instance;
    final h = store.haptics;
    switch (c) {
      case GameCue.flow:
        audio.play(Sfx.flow);
      case GameCue.crystal:
        audio.play(Sfx.crystal);
        if (h) HapticFeedback.lightImpact();
      case GameCue.melt:
        audio.play(Sfx.melt);
        if (h) HapticFeedback.mediumImpact();
      case GameCue.ice:
        audio.play(Sfx.ice);
        if (h) HapticFeedback.lightImpact();
      case GameCue.bump:
        if (h) HapticFeedback.selectionClick();
      case GameCue.win:
        audio.play(Sfx.complete);
        if (h) HapticFeedback.heavyImpact();
      case GameCue.lose:
        audio.play(Sfx.fail);
        if (h) HapticFeedback.heavyImpact();
    }
  }

  Future<void> _onEnd(MagmaState s) async {
    if (!mounted) return;
    if (s.status == Status.won) {
      final best = await store.recordWin(level.number, starsFor(level, s), scoreFor(level, s), s.crystalCount);
      if (!mounted) return;
      setState(() {
        result = s;
        newBest = best;
        phase = Phase.won;
      });
    } else {
      setState(() {
        result = s;
        phase = Phase.lost;
      });
    }
  }

  void _pause({bool sound = true}) {
    if (phase != Phase.playing) return;
    if (sound) AudioService.instance.play(Sfx.pause);
    game.pauseEngine();
    setState(() => phase = Phase.paused);
  }

  void _resume() {
    AudioService.instance.play(Sfx.resume);
    game.resumeEngine();
    setState(() => phase = Phase.playing);
    _focus.requestFocus();
  }

  void _restart() {
    game.resumeEngine();
    game.restart();
    setState(() {
      phase = Phase.playing;
      result = null;
    });
    _focus.requestFocus();
  }

  void _goTo(int n) {
    final oldHud = game.hud;
    setState(() => _start(n));
    // The old HUD is still listened to until this frame rebuilds.
    WidgetsBinding.instance.addPostFrameCallback((_) => oldHud.dispose());
    _focus.requestFocus();
  }

  void _swipe(Dir d) {
    if (phase != Phase.playing) return;
    if (hintOpen && level.number > 3) setState(() => hintOpen = false);
    game.swipe(d);
  }

  KeyEventResult _onKey(FocusNode _, KeyEvent e) {
    if (e is! KeyDownEvent) return KeyEventResult.ignored;
    final d = switch (e.logicalKey) {
      LogicalKeyboardKey.arrowUp || LogicalKeyboardKey.keyW => Dir.up,
      LogicalKeyboardKey.arrowDown || LogicalKeyboardKey.keyS => Dir.down,
      LogicalKeyboardKey.arrowLeft || LogicalKeyboardKey.keyA => Dir.left,
      LogicalKeyboardKey.arrowRight || LogicalKeyboardKey.keyD => Dir.right,
      _ => null,
    };
    if (d != null) {
      _swipe(d);
      return KeyEventResult.handled;
    }
    if (e.logicalKey == LogicalKeyboardKey.escape || e.logicalKey == LogicalKeyboardKey.keyP) {
      phase == Phase.paused ? _resume() : _pause();
      return KeyEventResult.handled;
    }
    if (e.logicalKey == LogicalKeyboardKey.keyR) {
      _restart();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    final showHint = level.hint != null && store.hints && hintOpen;
    game
      ..topInset = pad.top + 116
      ..bottomInset = pad.bottom + (showHint ? 110 : 20);
    return PopScope(
      canPop: phase != Phase.playing,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _pause();
      },
      child: Scaffold(
        body: Focus(
          focusNode: _focus,
          autofocus: true,
          onKeyEvent: _onKey,
          child: Stack(
            children: [
              Positioned.fill(
                child: Semantics(
                  label: 'Game board. Swipe up, down, left or right to move the magma. '
                      'Heat ${level.heat}. Crystals ${level.crystals.length}.',
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onPanStart: (_) {
                      _drag = Offset.zero;
                      _swiped = false;
                    },
                    onPanUpdate: (d) {
                      if (_swiped) return;
                      _drag += d.delta;
                      if (_drag.distance < 22) return;
                      _swiped = true;
                      _swipe(_drag.dx.abs() > _drag.dy.abs()
                          ? (_drag.dx > 0 ? Dir.right : Dir.left)
                          : (_drag.dy > 0 ? Dir.down : Dir.up));
                    },
                    onTapUp: (d) {
                      if (phase == Phase.playing) game.tapAt(Vector2(d.localPosition.dx, d.localPosition.dy));
                    },
                    child: GameWidget(key: ValueKey(level.number), game: game),
                  ),
                ),
              ),
              Hud(
                game: game,
                level: level,
                onPause: _pause,
                onRestart: _restart,
              ),
              if (showHint)
                HintCard(
                  text: level.hint!,
                  onClose: () => setState(() => hintOpen = false),
                ),
              if (phase == Phase.paused)
                PauseOverlay(
                  onResume: _resume,
                  onRestart: _restart,
                  level: level,
                ),
              if (phase == Phase.won)
                CompleteOverlay(
                  level: level,
                  state: result!,
                  newBest: newBest,
                  onNext: level.number < LevelService.total ? () => _goTo(level.number + 1) : null,
                  onReplay: _restart,
                ),
              if (phase == Phase.lost)
                FailedOverlay(level: level, state: result!, onRetry: _restart),
            ],
          ),
        ),
      ),
    );
  }
}
