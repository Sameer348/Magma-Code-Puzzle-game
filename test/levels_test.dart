import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:magma_core/game/systems/magma_rules.dart';
import 'package:magma_core/game/systems/solver.dart';
import 'package:magma_core/services/level_service.dart';

void main() {
  final worlds = [
    for (var w = 1; w <= 5; w++)
      LevelService.parseWorld(
        File('assets/levels/world$w.json').readAsStringSync(),
        w,
      ),
  ];
  final levels = [for (final w in worlds) ...w.levels];

  test('100 levels in 5 worlds of 20, all different', () {
    expect(levels.length, 100);
    expect(levels.map((l) => l.rows.join()).toSet().length, 100);
    expect(levels.map((l) => l.name).toSet().length, 100);
    expect(worlds.map((w) => w.name), [
      'Underground Beginning',
      'Crystal Caverns',
      'Frozen Depths',
      'Volcanic Tunnels',
      "Earth's Core",
    ]);
  });

  test('every level is solvable with all crystals inside its heat', () {
    for (final l in levels) {
      final r = solve(l);
      expect(r.allCrystals, isNotNull, reason: 'level ${l.number}');
      expect(r.allCrystals!.moves.length, l.parMoves, reason: 'par ${l.number}');
      expect(starsFor(l, r.allCrystals!.state), 3, reason: '${l.number}');
    }
  });

  test('mechanics are introduced world by world', () {
    bool has(int from, int to, String t) => levels
        .sublist(from - 1, to)
        .any((l) => l.rows.any((r) => r.contains(t)));
    expect(has(1, 5, 'R'), isFalse);
    expect(has(6, 20, 'R'), isTrue);
    expect(has(13, 20, 'C'), isTrue);
    expect(has(1, 20, 'G') || has(1, 40, 'I'), isFalse);
    expect(has(21, 40, 'G'), isTrue);
    expect(has(41, 60, 'I'), isTrue);
    expect(levels.sublist(0, 60).any((l) => l.hazards.isNotEmpty), isFalse);
    expect(levels.sublist(65, 100).any((l) => l.hazards.isNotEmpty), isTrue);
    expect(has(61, 100, '^') || has(61, 100, '>'), isTrue);
  });

  test('difficulty climbs from world to world', () {
    double avgPar(int w) =>
        worlds[w].levels.map((l) => l.parMoves).reduce((a, b) => a + b) / 20;
    for (var w = 1; w < 5; w++) {
      expect(avgPar(w), greaterThan(avgPar(w - 1)));
    }
  });

  test('tutorial hints on the first levels', () {
    expect(levels[0].hint, isNotNull);
    expect(levels[1].hint, isNotNull);
    expect(levels[2].hint, isNotNull);
  });
}
