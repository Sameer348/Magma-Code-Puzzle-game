import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/level.dart';

class WorldData {
  const WorldData(this.number, this.name, this.levels);
  final int number;
  final String name;
  final List<Level> levels;

  int get firstLevel => (number - 1) * 20 + 1;
}

/// Loads the level files bundled in assets/levels.
class LevelService {
  LevelService._();
  static final LevelService instance = LevelService._();

  static const worldCount = 5;
  static const perWorld = 20;
  static const total = worldCount * perWorld;

  List<WorldData> worlds = const [];

  Future<void> load([AssetBundle? bundle]) async {
    final b = bundle ?? rootBundle;
    worlds = [
      for (var w = 1; w <= worldCount; w++)
        // Read once at start-up, so the bundle cache is not needed.
        parseWorld(await b.loadString('assets/levels/world$w.json', cache: false), w),
    ];
  }

  static WorldData parseWorld(String json, int expected) {
    final j = jsonDecode(json) as Map<String, dynamic>;
    final levels = [
      for (final l in j['levels'] as List)
        Level.fromJson(l as Map<String, dynamic>),
    ];
    final first = (expected - 1) * perWorld + 1;
    if (j['world'] != expected ||
        levels.length != perWorld ||
        [for (var k = 0; k < perWorld; k++) levels[k].number - first - k].any(
          (d) => d != 0,
        )) {
      throw FormatException('World file $expected is malformed');
    }
    return WorldData(expected, j['name'] as String, levels);
  }

  Level level(int n) => worlds[(n - 1) ~/ perWorld].levels[(n - 1) % perWorld];
}
