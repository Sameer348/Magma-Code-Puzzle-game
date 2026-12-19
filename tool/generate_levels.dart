// Builds the 100 levels in assets/levels/world{1..5}.json. Every level is
// searched by the solver: it must be solvable with all crystals inside its
// heat budget, and the mechanic a level focuses on must be needed.
// Run from the project root:  dart run tool/generate_levels.dart
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:magma_core/game/systems/magma_rules.dart';
import 'package:magma_core/game/systems/solver.dart';
import 'package:magma_core/models/level.dart';

const worldNames = [
  'Underground Beginning',
  'Crystal Caverns',
  'Frozen Depths',
  'Volcanic Tunnels',
  "Earth's Core",
];

const _adj = [
  ['Ember', 'Smoulder', 'Cinder', 'Ashen', 'Warm', 'Dusky', 'Hollow', 'Quiet'],
  ['Prism', 'Glimmer', 'Shard', 'Geode', 'Quartz', 'Amethyst', 'Facet', 'Gleam'],
  ['Frost', 'Glacier', 'Rime', 'Hoar', 'Icicle', 'Boreal', 'Chill', 'Sleet'],
  ['Basalt', 'Caldera', 'Sulphur', 'Fissure', 'Pyre', 'Scoria', 'Vent', 'Obsidian'],
  ['Mantle', 'Molten', 'Iron', 'Nickel', 'Abyssal', 'Solar', 'Primal', 'Radiant'],
];
const _noun = [
  'Pass', 'Hollow', 'Run', 'Drift', 'Seam', 'Burrow', 'Gallery', 'Channel',
  'Crossing', 'Shaft', 'Rift', 'Maze', 'Chamber', 'Spiral', 'Vault', 'Bend',
];

const hints = {
  1: 'Swipe to send the magma flowing. It slides until something stops it.',
  2: 'Reach the glowing Core to finish. Every swipe uses a little heat.',
  3: 'Collect energy crystals on the way. All crystals earn an extra star.',
  6: 'Cracked rock blocks the way. Flow into it and the magma melts it open.',
  13: 'Blue cooling zones drain extra heat. Watch the heat bar at the top.',
  21: 'Lava gates open once you carry enough crystals. The number shows how many.',
  41: 'Ice melts on contact. The magma flows into the meltwater and stops there.',
  61: 'Pressure vents push the magma the way their arrow points.',
  66: 'Cold drips move each time you swipe. Time your flow to slip past them.',
  81: "The Earth's Core. Every trick you have learned is needed here.",
};

class Spec {
  Spec(this.n);
  final int n;
  int get w => (n - 1) ~/ 20 + 1;
  int get i => (n - 1) % 20 + 1;

  (int, int) get size => n <= 5
      ? (6, 7)
      : const [(7, 9), (7, 10), (8, 10), (8, 11), (9, 12)][w - 1];

  int get minMoves {
    if (n <= 5) return 2 + n ~/ 2;
    return 2 + w + i ~/ 5;
  }

  int get maxMoves => minMoves + 3;
  int get slack => n <= 10 ? 4 : max(1, 4 - w + (i < 10 ? 1 : 0));
  int get crystals => n <= 2 ? 0 : (n <= 5 ? 1 : 2 + (i % 3 == 0 ? 1 : 0));
  int get rocks => switch (w) {
    1 => i >= 6 ? 1 + i ~/ 8 : 0,
    2 => i % 2,
    3 => i % 3 == 0 ? 1 : 0,
    4 => i % 4 == 0 ? 1 : 0,
    _ => 1 + i % 2,
  };
  int get ice => switch (w) {
    3 => 1 + i ~/ 7,
    4 => i % 3 == 0 ? 1 : 0,
    5 => i % 2,
    _ => 0,
  };
  int get cooling => switch (w) {
    1 => i >= 13 ? 2 + i ~/ 8 : 0,
    2 => i % 3 == 0 ? 2 : 0,
    3 => 2 + i ~/ 6,
    _ => 1 + i % 3,
  };
  int get gates => switch (w) {
    2 => 1,
    3 => i % 4 == 0 ? 1 : 0,
    5 => i % 3 == 0 ? 1 : 0,
    _ => 0,
  };
  int get vents => switch (w) {
    4 => 1 + i ~/ 7,
    5 => 1 + i % 2,
    _ => 0,
  };
  int get hazards => switch (w) {
    4 => i >= 6 ? 1 + (i >= 15 ? 1 : 0) : 0,
    5 => 1 + (i >= 10 ? 1 : 0),
    _ => 0,
  };

  /// The tile this level is about: it must be needed to win.
  String? get focus {
    if (w == 2) return T.gate;
    if (w == 3 && ice > 0) return T.ice;
    if (w == 4 && vents > 0 && i % 2 == 1) return 'vent';
    if (rocks > 0 && (w == 1 || i % 2 == 0)) return T.rock;
    return null;
  }
}

Level? tryBuild(Spec sp, Random r) {
  final (w, h) = sp.size;
  final g = List.generate(
    h,
    (y) => List.generate(
      w,
      (x) => x == 0 || y == 0 || x == w - 1 || y == h - 1 ? T.wall : T.floor,
    ),
  );
  final density = 0.12 + 0.02 * sp.w + r.nextDouble() * 0.06;
  for (var y = 1; y < h - 1; y++) {
    for (var x = 1; x < w - 1; x++) {
      if (r.nextDouble() < density) g[y][x] = T.wall;
    }
  }
  (int, int) freeCell() {
    for (var k = 0; k < 500; k++) {
      final x = 1 + r.nextInt(w - 2), y = 1 + r.nextInt(h - 2);
      if (g[y][x] == T.floor) return (x, y);
    }
    return (-1, -1);
  }

  void put(String t, int count) {
    for (var k = 0; k < count; k++) {
      final (x, y) = freeCell();
      if (x >= 0) g[y][x] = t;
    }
  }

  put(T.start, 1);
  put(T.core, 1);
  put(T.crystal, sp.crystals);
  put(T.rock, sp.rocks);
  put(T.ice, sp.ice);
  put(T.cooling, sp.cooling);
  put(T.gate, sp.gates);
  for (var k = 0; k < sp.vents; k++) {
    put(['^', 'v', '<', '>'][r.nextInt(4)], 1);
  }

  final hz = <List<int>>[];
  final hzCells = <int>{};
  for (var k = 0; k < sp.hazards; k++) {
    for (var attempt = 0; attempt < 60; attempt++) {
      final (x, y) = freeCell();
      if (x < 0) break;
      final horiz = r.nextBool();
      final len = 1 + r.nextInt(3);
      final x2 = horiz ? x + len : x, y2 = horiz ? y : y + len;
      if (x2 >= w - 1 || y2 >= h - 1) continue;
      var ok = true;
      for (var s = 0; s <= len; s++) {
        final cx = horiz ? x + s : x, cy = horiz ? y : y + s;
        if (g[cy][cx] != T.floor || hzCells.contains(cy * w + cx)) ok = false;
      }
      if (ok) {
        hz.add([x, y, x2, y2]);
        for (var s = 0; s <= len; s++) {
          hzCells.add(horiz ? y * w + x + s : (y + s) * w + x);
        }
        break;
      }
    }
  }

  final rows = [for (final row in g) row.join()];
  if (!rows.any((row) => row.contains(T.start)) ||
      !rows.any((row) => row.contains(T.core))) {
    return null;
  }

  Level make(List<String> rs, int heat, {int par = 0}) => Level.fromJson({
    'number': sp.n,
    'name': '',
    'heat': heat,
    'gate': sp.gates > 0 ? max(1, sp.crystals - (sp.i % 2)) : 0,
    'par': par,
    'grid': rs,
    'hazards': hz,
  });

  final probe = make(rows, 63);
  final rep = solve(probe, null, 120000);
  final sol = rep.allCrystals;
  if (!rep.exhausted || sol == null) return null;
  if (sol.moves.length < sp.minMoves || sol.moves.length > sp.maxMoves) {
    return null;
  }
  if (rep.fastest!.moves.length < max(1, sp.minMoves - 2)) return null;

  // The level's focus tile must be needed: walling it off must break it.
  final focus = sp.focus;
  if (focus != null) {
    final walled = [
      for (final row in rows)
        focus == 'vent'
            ? row.replaceAll(RegExp(r'[\^v<>]'), T.wall)
            : row.replaceAll(focus, T.wall),
    ];
    if (solve(make(walled, 63), null, 120000).allCrystals != null) return null;
  }
  final cost = 63 - sol.state.heat;
  final heat = cost + sp.slack;
  final tight = make(rows, heat);
  final check = solve(tight);
  if (check.allCrystals == null) return null;
  final par = check.allCrystals!.moves.length;
  final lv = make(rows, heat, par: par);
  // Replay the proof with the exact data that will be written.
  var st = MagmaState.start(lv);
  for (final d in check.allCrystals!.moves) {
    st = applyMove(lv, st, d).state;
  }
  if (st.status != Status.won) return null;
  return lv;
}

Level tutorialOne() => Level(
  number: 1,
  name: 'First Flow',
  hint: hints[1],
  heat: 8,
  parMoves: 3,
  rows: const ['#######', '#S....#', '#####.#', '#O....#', '#######'],
);

void main() {
  final out = Directory('assets/levels')..createSync(recursive: true);
  final seenGrids = <String>{};
  final usedNames = <String>{};
  final byWorld = List.generate(5, (_) => <Map<String, dynamic>>[]);
  for (var n = 1; n <= 100; n++) {
    final sp = Spec(n);
    Level? lv = n == 1 ? tutorialOne() : null;
    for (var seed = 0; lv == null; seed++) {
      if (seed > 40000) throw StateError('No level found for $n');
      final built = tryBuild(sp, Random(n * 100003 + seed));
      if (built != null && seenGrids.add(built.rows.join())) lv = built;
    }
    final nr = Random(n * 7);
    var name = lv.name;
    while (name.isEmpty || usedNames.contains(name)) {
      name =
          '${_adj[sp.w - 1][nr.nextInt(8)]} ${_noun[nr.nextInt(_noun.length)]}';
    }
    usedNames.add(name);
    final j = lv.toJson()
      ..['name'] = name
      ..remove('hint');
    if (hints[n] != null) j['hint'] = hints[n];
    byWorld[sp.w - 1].add(j);
    stdout.writeln(
      'L$n ${lv.width}x${lv.height} par ${lv.parMoves} heat ${lv.heat} $name',
    );
  }
  const enc = JsonEncoder.withIndent('  ');
  for (var w = 0; w < 5; w++) {
    File('${out.path}/world${w + 1}.json').writeAsStringSync(
      '${enc.convert({'world': w + 1, 'name': worldNames[w], 'levels': byWorld[w]})}\n',
    );
  }
}
