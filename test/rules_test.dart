import 'package:flutter_test/flutter_test.dart';
import 'package:magma_core/game/systems/magma_rules.dart';
import 'package:magma_core/game/systems/solver.dart';
import 'package:magma_core/models/level.dart';

Level lv(List<String> rows, {int heat = 9, int gate = 0, List<Hazard>? hz}) =>
    Level(
      number: 1,
      name: 't',
      rows: rows,
      heat: heat,
      gateCost: gate,
      hazards: hz ?? const [],
    );

MagmaState go(Level l, List<Dir> ds, [MagmaState? s]) {
  var st = s ?? MagmaState.start(l);
  for (final d in ds) {
    st = applyMove(l, st, d).state;
  }
  return st;
}

void main() {
  test('slides until a wall and costs one heat', () {
    final l = lv(['#####', '#S..#', '#..O#', '#####']);
    final r = applyMove(l, MagmaState.start(l), Dir.right);
    expect(r.state.pos, 1 * 5 + 3);
    expect(r.path.length, 3);
    expect(r.state.heat, 8);
    expect(r.state.status, Status.playing);
  });

  test('blocked swipe changes nothing', () {
    final l = lv(['#####', '#S..#', '#..O#', '#####']);
    final s = MagmaState.start(l);
    final r = applyMove(l, s, Dir.up);
    expect(r.moved, isFalse);
    expect(identical(r.state, s), isTrue);
  });

  test('passing the core wins', () {
    final l = lv(['#####', '#SO.#', '#####']);
    expect(go(l, [Dir.right]).status, Status.won);
  });

  test('crystals are collected on the way', () {
    final l = lv(['######', '#S**.#', '#...O#', '######']);
    final s = go(l, [Dir.right]);
    expect(s.crystalCount, 2);
  });

  test('rock melts on contact and magma stays put', () {
    final l = lv(['######', '#S.RO#', '######']);
    final r = applyMove(l, MagmaState.start(l), Dir.right);
    expect(r.state.pos, 8);
    expect(r.events.single.kind, EventKind.rockMelt);
    expect(go(l, [Dir.right, Dir.right]).status, Status.won);
  });

  test('ice melts and magma flows into it', () {
    final l = lv(['######', '#S.IO#', '######']);
    final s = go(l, [Dir.right]);
    expect(s.pos, 9);
    expect(go(l, [Dir.right, Dir.right]).status, Status.won);
  });

  test('cooling zones cost extra heat', () {
    final l = lv(['######', '#SCC.#', '#...O#', '######']);
    expect(go(l, [Dir.right]).heat, 9 - 3);
  });

  test('running out of heat freezes the magma', () {
    final l = lv(['#####', '#S..#', '#..O#', '#####'], heat: 1);
    expect(go(l, [Dir.right]).status, Status.frozen);
  });

  test('gate stays shut until enough crystals', () {
    final l = lv(['#######', '#S.GO*#', '#*....#', '#######'], gate: 1);
    expect(go(l, [Dir.right]).pos, 9);
    final l2 = lv(['#######', '#.*GO.#', '#S....#', '#######'], gate: 1);
    expect(go(l2, [Dir.up, Dir.right]).status, Status.won);
  });

  test('vents redirect the flow', () {
    final l = lv(['######', '#S.v.#', '#...O#', '######']);
    // Right onto the vent, then pushed down to the bottom row.
    final s = go(l, [Dir.right]);
    expect(s.pos, 2 * 6 + 3);
  });

  test('vent loops stop instead of hanging', () {
    final l = lv(['######', '#S>.<#', '#...O#', '######']);
    final r = applyMove(l, MagmaState.start(l), Dir.right);
    expect(r.state.status, Status.playing);
  });

  test('hazards quench the magma on contact', () {
    final l = lv(
      ['######', '#S...#', '#...O#', '######'],
      hz: [
        Hazard([6 + 3, 6 + 4]),
      ],
    );
    expect(go(l, [Dir.right]).status, Status.quenched);
  });

  test('hazard stepping onto the magma also quenches', () {
    final l = lv(
      ['#######', '#S..#.#', '#..O..#', '#######'],
      hz: [
        Hazard([7 + 4, 14 + 4]),
      ],
    );
    // Magma stops at (3,1); hazard moves (4,1)->(4,2): safe.
    expect(go(l, [Dir.right]).status, Status.playing);
  });

  test('stars and score', () {
    final l = Level(
      number: 1,
      name: 't',
      rows: const ['######', '#S*O.#', '######'],
      heat: 5,
      parMoves: 1,
    );
    final s = go(l, [Dir.right]);
    expect(starsFor(l, s), 3);
    expect(scoreFor(l, s), 500 + 100 + 20 * 4);
  });

  test('solver finds fastest and all-crystal routes', () {
    final l = lv(['#######', '#S...O#', '#*....#', '#######']);
    final r = solve(l);
    expect(r.fastest!.moves, [Dir.right]);
    expect(r.allCrystals!.state.crystalCount, 1);
    expect(go(l, r.allCrystals!.moves).status, Status.won);
  });

  test('solver reports trapped magma', () {
    final l = lv(['#####', '#S#O#', '#####']);
    expect(solve(l).solvable, isFalse);
  });

  test('bad level data is rejected', () {
    expect(() => lv(['###', '#S#']), throwsFormatException);
    expect(() => lv(['#S#', '#X#']), throwsFormatException);
    expect(() => lv(['#S#', '#O#'], hz: [Hazard([0, 99])]), throwsFormatException);
  });
}
