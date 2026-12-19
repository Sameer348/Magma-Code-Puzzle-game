// Pure Dart game rules. One swipe = the magma slides until something stops
// it. Shared by the game, the solver, the level generator and the tests.
import '../../models/level.dart';

enum Status { playing, won, frozen, quenched }

/// Snapshot of a run. Immutable, so the solver can hash it.
class MagmaState {
  const MagmaState({
    required this.pos,
    required this.heat,
    this.melted = 0,
    this.taken = 0,
    this.tick = 0,
    this.moves = 0,
    this.status = Status.playing,
  });

  factory MagmaState.start(Level l) => MagmaState(pos: l.start, heat: l.heat);

  final int pos;
  final int heat;

  /// Bit i set = level.meltables[i] (rock or ice) is melted.
  final int melted;

  /// Bit i set = level.crystals[i] collected.
  final int taken;
  final int tick;
  final int moves;
  final Status status;

  int get crystalCount => _bits(taken);

  bool isMelted(Level l, int cell) {
    final i = l.meltables.indexOf(cell);
    return i >= 0 && melted & (1 << i) != 0;
  }

  bool isTaken(Level l, int cell) {
    final i = l.crystals.indexOf(cell);
    return i >= 0 && taken & (1 << i) != 0;
  }

  bool gateOpen(Level l) => crystalCount >= l.gateCost;
}

int _bits(int v) {
  var n = 0;
  for (; v != 0; v &= v - 1) {
    n++;
  }
  return n;
}

enum EventKind { crystal, rockMelt, iceMelt, vent, cooling, core, hazardHit }

/// Something that happened at [cell] when the magma head reached [step]
/// (an index into [MoveResult.path]), so the renderer can time effects.
class MoveEvent {
  const MoveEvent(this.kind, this.cell, this.step);
  final EventKind kind;
  final int cell;
  final int step;
}

class MoveResult {
  const MoveResult(this.state, this.path, this.events);
  final MagmaState state;

  /// Cells the head visits, starting with the cell it left.
  final List<int> path;
  final List<MoveEvent> events;

  /// False when the swipe did nothing (no turn and no heat used).
  bool get moved => path.length > 1 || events.isNotEmpty;
}

/// Applies one swipe. Returns the same state (and `moved == false`) when the
/// magma cannot go that way.
MoveResult applyMove(Level l, MagmaState s, Dir dir) {
  if (s.status != Status.playing) return MoveResult(s, [s.pos], const []);
  final w = l.width;
  final hazardsNow = {for (final h in l.hazards) h.at(s.tick)};
  final path = [s.pos];
  final events = <MoveEvent>[];
  final seen = <int>{};
  var p = s.pos, d = dir, melted = s.melted, taken = s.taken, cost = 1;
  var status = Status.playing;

  while (true) {
    final x = p % w + d.dx, y = p ~/ w + d.dy;
    if (x < 0 || y < 0 || x >= w || y >= l.height) break;
    final n = y * w + x;
    final t = l.tile(n);
    if (t == T.wall) break;
    if (t == T.gate && _bits(taken) < l.gateCost) break;
    final mi = l.meltables.indexOf(n);
    final solid = mi >= 0 && melted & (1 << mi) == 0;
    if (solid && t == T.rock) {
      // Magma pushes against the rock and melts it, staying where it is.
      melted |= 1 << mi;
      events.add(MoveEvent(EventKind.rockMelt, n, path.length - 1));
      break;
    }
    if (hazardsNow.contains(n)) {
      path.add(n);
      events.add(MoveEvent(EventKind.hazardHit, n, path.length - 1));
      status = Status.quenched;
      break;
    }
    if (solid && t == T.ice) {
      // Ice melts on contact; the magma flows into the meltwater and stops.
      melted |= 1 << mi;
      path.add(n);
      events.add(MoveEvent(EventKind.iceMelt, n, path.length - 1));
      break;
    }
    p = n;
    path.add(p);
    final ci = l.crystals.indexOf(p);
    if (ci >= 0 && taken & (1 << ci) == 0) {
      taken |= 1 << ci;
      events.add(MoveEvent(EventKind.crystal, p, path.length - 1));
    }
    if (t == T.cooling) {
      cost++;
      events.add(MoveEvent(EventKind.cooling, p, path.length - 1));
    }
    if (t == T.core) {
      events.add(MoveEvent(EventKind.core, p, path.length - 1));
      status = Status.won;
      break;
    }
    final v = T.vent(t);
    if (v != null) {
      d = v;
      events.add(MoveEvent(EventKind.vent, p, path.length - 1));
      // Vents pointing at each other would loop forever: stop instead.
      if (!seen.add(p * 4 + d.index)) break;
    }
  }

  if (path.length == 1 && events.isEmpty) {
    return MoveResult(s, path, events);
  }
  final pos = path.last;
  final heat = s.heat - cost;
  if (status == Status.won && heat < 0) status = Status.frozen;
  if (status == Status.playing) {
    if (heat <= 0) {
      status = Status.frozen;
    } else if (l.hazards.any((h) => h.at(s.tick + 1) == pos)) {
      status = Status.quenched;
      events.add(MoveEvent(EventKind.hazardHit, pos, path.length - 1));
    }
  }
  return MoveResult(
    MagmaState(
      pos: pos,
      heat: heat,
      melted: melted,
      taken: taken,
      tick: s.tick + 1,
      moves: s.moves + 1,
      status: status,
    ),
    path,
    events,
  );
}

/// Score for a finished level: completion, crystals and leftover heat.
int scoreFor(Level l, MagmaState s) =>
    s.status == Status.won ? 500 + 100 * s.crystalCount + 20 * s.heat : 0;

/// 1 star for reaching the core, +1 for every crystal, +1 for par moves.
int starsFor(Level l, MagmaState s) {
  if (s.status != Status.won) return 0;
  var stars = 1;
  if (s.crystalCount == l.crystals.length) stars++;
  if (l.parMoves == 0 || s.moves <= l.parMoves) stars++;
  return stars;
}
