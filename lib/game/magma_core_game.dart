import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';

import '../models/level.dart';
import 'components/background_component.dart';
import 'components/board_component.dart';
import 'components/hazard_component.dart';
import 'components/magma_component.dart';
import 'effects/effects.dart';
import 'systems/magma_rules.dart';
import 'systems/solver.dart';

class HudData {
  const HudData({
    required this.heat,
    required this.maxHeat,
    required this.crystals,
    required this.totalCrystals,
    required this.moves,
    this.trapped = false,
  });
  final int heat;
  final int maxHeat;
  final int crystals;
  final int totalCrystals;
  final int moves;

  /// No sequence of swipes can reach the core any more.
  final bool trapped;
}

/// Feedback the screen turns into sound and haptics.
enum GameCue { flow, crystal, melt, ice, bump, win, lose }

class MagmaCoreGame extends FlameGame {
  MagmaCoreGame({
    required this.level,
    required this.onEnd,
    this.onFeedback,
    this.reducedEffects = false,
  });

  final Level level;
  final void Function(MagmaState state) onEnd;
  final void Function(GameCue cue)? onFeedback;
  final bool reducedEffects;

  late MagmaState state = MagmaState.start(level);
  late final hud = ValueNotifier(_hudFor(state));

  /// Screen space the Flutter HUD covers, kept clear of the board.
  double topInset = 0;
  double bottomInset = 0;

  double tile = 32;
  Vector2 origin = Vector2.zero();

  late final BoardComponent board;
  late final MagmaComponent magma;
  final List<HazardComponent> hazards = [];
  Dir? _queued;
  bool _ending = false;
  double _shake = 0;
  final _rng = Random();

  Vector2 center(int cell) => Vector2(
    origin.x + (cell % level.width + 0.5) * tile,
    origin.y + (cell ~/ level.width + 0.5) * tile,
  );

  @override
  Color backgroundColor() => const Color(0xFF0E0605);

  @override
  Future<void> onLoad() async {
    add(BackgroundComponent(level.world)..priority = -10);
    add(board = BoardComponent());
    for (final h in level.hazards) {
      final c = HazardComponent(h)..priority = 3;
      hazards.add(c);
      add(c);
    }
    add(magma = MagmaComponent()..priority = 5);
    _layout();
    magma.place(center(state.pos));
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    if (isLoaded) _layout();
  }

  void _layout() {
    const margin = 12.0;
    final w = size.x - margin * 2;
    final h = size.y - topInset - bottomInset - margin * 2;
    tile = max(8, min(w / level.width, h / level.height));
    origin = Vector2(
      (size.x - tile * level.width) / 2,
      topInset + margin + (h - tile * level.height) / 2,
    );
    board.relayout();
    if (!magma.isMoving) magma.place(center(state.pos));
    for (final c in hazards) {
      c.snap(state.tick);
    }
  }

  HudData _hudFor(MagmaState s, {bool trapped = false}) => HudData(
    heat: max(0, s.heat),
    maxHeat: level.heat,
    crystals: s.crystalCount,
    totalCrystals: level.crystals.length,
    moves: s.moves,
    trapped: trapped,
  );

  bool get canPlay => state.status == Status.playing && !_ending;

  /// Swipe from the player. Buffers one swipe while the magma is moving.
  void swipe(Dir d) {
    if (!canPlay || paused) return;
    if (magma.isMoving || hazards.any((h) => h.isMoving)) {
      _queued = d;
      return;
    }
    final r = applyMove(level, state, d);
    if (!r.moved) {
      magma.bump(d);
      onFeedback?.call(GameCue.bump);
      return;
    }
    state = r.state;
    onFeedback?.call(GameCue.flow);
    magma.follow(
      [for (final c in r.path) center(c)],
      onStep: (i) {
        board.warm(r.path[i]);
        for (final e in r.events.where((e) => e.step == i)) {
          _event(e);
        }
      },
      onDone: () => _afterMove(r),
    );
  }

  /// Tap on the board: flow toward the tapped side of the magma.
  void tapAt(Vector2 p) {
    final d = p - center(state.pos);
    if (d.length < tile * 0.45) return;
    swipe(
      d.x.abs() > d.y.abs()
          ? (d.x > 0 ? Dir.right : Dir.left)
          : (d.y > 0 ? Dir.down : Dir.up),
    );
  }

  void _event(MoveEvent e) {
    final at = center(e.cell);
    final fx = reducedEffects ? 0.4 : 1.0;
    switch (e.kind) {
      case EventKind.crystal:
        board.taken.add(e.cell);
        add(burst(at, const [Color(0xFF5CF2FF), Color(0xFFB46CFF), Color(0xFFFFFFFF)], (18 * fx).round(), tile * 3));
        add(FloatingText('+1', at, const Color(0xFF5CF2FF), tile * 0.5));
        hud.value = _hudFor(state.copyCrystals(board.taken.length));
        onFeedback?.call(GameCue.crystal);
      case EventKind.rockMelt:
        board.melted.add(e.cell);
        add(burst(at, const [Color(0xFFFF6A1A), Color(0xFF6B3A2A), Color(0xFFFFC24B)], (22 * fx).round(), tile * 2.5, gravity: tile * 6));
        _shake = reducedEffects ? 0 : tile * 0.12;
        onFeedback?.call(GameCue.melt);
      case EventKind.iceMelt:
        board.melted.add(e.cell);
        add(steam(at, (16 * fx).round(), tile));
        add(burst(at, const [Color(0xFF9FE3FF), Color(0xFFFFFFFF)], (10 * fx).round(), tile * 2));
        onFeedback?.call(GameCue.ice);
      case EventKind.vent:
        add(steam(at, (6 * fx).round(), tile * 0.6));
      case EventKind.cooling:
        add(burst(at, const [Color(0xFF9FE3FF)], (5 * fx).round(), tile));
      case EventKind.core:
      case EventKind.hazardHit:
        break;
    }
  }

  void _afterMove(MoveResult r) {
    for (final c in hazards) {
      c.moveTo(state.tick);
    }
    switch (state.status) {
      case Status.won:
        _ending = true;
        hud.value = _hudFor(state);
        final at = center(level.core);
        add(Shockwave(at, const Color(0xFFFFC24B), tile * 8, 1.1));
        add(Shockwave(at, const Color(0xFFFF6A1A), tile * 5, 0.8));
        add(burst(at, const [Color(0xFFFFC24B), Color(0xFFFF6A1A), Color(0xFFFFFFFF)], reducedEffects ? 20 : 70, tile * 6));
        if (!reducedEffects) add(ScreenFlash(const Color(0xFFFFC24B)));
        board.activateCore();
        onFeedback?.call(GameCue.win);
        _after(1.4, () => onEnd(state));
      case Status.frozen:
      case Status.quenched:
        _ending = true;
        hud.value = _hudFor(state);
        magma.solidify();
        add(steam(center(state.pos), reducedEffects ? 8 : 24, tile * 1.4));
        onFeedback?.call(GameCue.lose);
        _after(1.2, () => onEnd(state));
      case Status.playing:
        final rep = solve(level, state, 30000);
        hud.value = _hudFor(state, trapped: !rep.solvable && rep.exhausted);
    }
  }

  void _after(double seconds, VoidCallback f) => add(
    TimerComponent(period: seconds, removeOnFinish: true, onTick: f),
  );

  void restart() {
    children.whereType<TimerComponent>().toList().forEach(remove);
    children.whereType<FxComponent>().toList().forEach(remove);
    children.whereType<ParticleSystemComponent>().toList().forEach(remove);
    state = MagmaState.start(level);
    _queued = null;
    _ending = false;
    _shake = 0;
    board.reset();
    magma.reset(center(state.pos));
    for (final c in hazards) {
      c.snap(0);
    }
    hud.value = _hudFor(state);
  }

  @override
  void update(double dt) {
    super.update(dt);
    _shake = max(0, _shake - dt * tile * 0.8);
    // A swipe made mid-flow runs once the magma and drips have settled.
    final q = _queued;
    if (q != null && !magma.isMoving && !hazards.any((h) => h.isMoving)) {
      _queued = null;
      swipe(q);
    }
    // Lava bubbles rising from the magma now and then.
    if (!reducedEffects && canPlay && _rng.nextDouble() < dt * 2.5) {
      add(bubble(magma.position.clone(), tile));
    }
  }

  @override
  void render(Canvas canvas) {
    if (_shake > 0) {
      canvas.save();
      canvas.translate(
        (_rng.nextDouble() - 0.5) * _shake * 2,
        (_rng.nextDouble() - 0.5) * _shake * 2,
      );
      super.render(canvas);
      canvas.restore();
    } else {
      super.render(canvas);
    }
  }
}

extension on MagmaState {
  /// HUD helper: the crystal count shown while the magma is mid-flow.
  MagmaState copyCrystals(int n) => MagmaState(
    pos: pos,
    heat: heat,
    taken: (1 << n) - 1,
    tick: tick,
    moves: moves,
    status: status,
  );
}
