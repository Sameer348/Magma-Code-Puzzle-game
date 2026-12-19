// Breadth-first solver over every swipe sequence. Proves levels are
// solvable, sets par, and tells the player when the magma is trapped.
import 'dart:collection';

import '../../models/level.dart';
import 'magma_rules.dart';

class Solution {
  const Solution(this.moves, this.state);
  final List<Dir> moves;
  final MagmaState state;
}

class SolveReport {
  const SolveReport({this.fastest, this.allCrystals, this.exhausted = true});

  /// Fewest swipes to reach the core.
  final Solution? fastest;

  /// Fewest swipes to reach the core holding every crystal.
  final Solution? allCrystals;

  /// False when the search hit [maxStates] before finishing.
  final bool exhausted;

  bool get solvable => fastest != null;
}

SolveReport solve(Level l, [MagmaState? from, int maxStates = 400000]) {
  final start = from ?? MagmaState.start(l);
  if (start.status == Status.won) {
    return SolveReport(
      fastest: Solution(const [], start),
      allCrystals: Solution(const [], start),
    );
  }
  if (start.status != Status.playing) return const SolveReport();
  final cycle = l.hazardCycle;
  (int, int, int, int, int) key(MagmaState s) =>
      (s.pos, s.heat, s.tick % cycle, s.melted, s.taken);
  final seen = {key(start)};
  final parent = <MagmaState, (MagmaState, Dir)>{};
  final queue = Queue<MagmaState>()..add(start);
  Solution? fastest, all;

  List<Dir> trace(MagmaState s) {
    final out = <Dir>[];
    for (var c = s; parent.containsKey(c);) {
      final (prev, d) = parent[c]!;
      out.add(d);
      c = prev;
    }
    return out.reversed.toList();
  }

  while (queue.isNotEmpty) {
    if (seen.length > maxStates) {
      return SolveReport(fastest: fastest, allCrystals: all, exhausted: false);
    }
    final s = queue.removeFirst();
    for (final d in Dir.values) {
      final r = applyMove(l, s, d);
      if (!r.moved) continue;
      final n = r.state;
      if (n.status == Status.won) {
        parent[n] = (s, d);
        fastest ??= Solution(trace(n), n);
        if (n.crystalCount == l.crystals.length) {
          all = Solution(trace(n), n);
          return SolveReport(fastest: fastest, allCrystals: all);
        }
        continue;
      }
      if (n.status != Status.playing) continue;
      if (!seen.add(key(n))) continue;
      parent[n] = (s, d);
      queue.add(n);
    }
  }
  return SolveReport(fastest: fastest, allCrystals: all);
}
