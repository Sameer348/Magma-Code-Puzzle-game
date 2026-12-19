// Pure Dart (no Flutter imports) so tool/generate_levels.dart can use it.

/// Swipe directions.
enum Dir {
  up(0, -1),
  down(0, 1),
  left(-1, 0),
  right(1, 0);

  const Dir(this.dx, this.dy);
  final int dx;
  final int dy;
}

/// Tile characters used in level files.
abstract final class T {
  static const wall = '#';
  static const floor = '.';
  static const start = 'S';
  static const core = 'O';
  static const crystal = '*';
  static const rock = 'R';
  static const ice = 'I';
  static const cooling = 'C';
  static const gate = 'G';
  static const ventUp = '^';
  static const ventDown = 'v';
  static const ventLeft = '<';
  static const ventRight = '>';
  static const all = '#.SO*RICG^v<>';

  static Dir? vent(String t) => switch (t) {
    ventUp => Dir.up,
    ventDown => Dir.down,
    ventLeft => Dir.left,
    ventRight => Dir.right,
    _ => null,
  };
}

/// A cooling drip that patrols back and forth along a straight line,
/// one cell per move the player makes.
class Hazard {
  Hazard(this.cells) : assert(cells.length >= 2);

  /// Cell indices along the patrol line, in order.
  final List<int> cells;

  int get period => 2 * (cells.length - 1);

  int at(int tick) {
    final k = tick % period;
    return cells[k < cells.length ? k : period - k];
  }
}

class Level {
  Level({
    required this.number,
    required this.name,
    required this.rows,
    required this.heat,
    this.hint,
    this.gateCost = 0,
    this.hazards = const [],
    this.parMoves = 0,
  }) : width = rows.first.length,
       height = rows.length {
    if (rows.any((r) => r.length != width)) {
      throw const FormatException('Level rows differ in length');
    }
    for (var i = 0; i < width * height; i++) {
      final t = tile(i);
      if (!T.all.contains(t)) throw FormatException('Unknown tile "$t"');
      if (t == T.start) start = i;
      if (t == T.core) core = i;
      if (t == T.crystal) crystals.add(i);
      if (t == T.rock || t == T.ice) meltables.add(i);
    }
    if (start < 0 || core < 0) {
      throw const FormatException('Level needs a start and a core');
    }
    if (meltables.length > 30 || crystals.length > 30) {
      throw const FormatException('Too many meltables or crystals');
    }
    for (final h in hazards) {
      if (h.cells.any((c) => c < 0 || c >= width * height)) {
        throw const FormatException('Hazard outside the grid');
      }
    }
  }

  factory Level.fromJson(Map<String, dynamic> j) {
    final rows = (j['grid'] as List).cast<String>();
    final w = rows.first.length;
    return Level(
      number: j['number'] as int,
      name: j['name'] as String,
      rows: rows,
      heat: j['heat'] as int,
      hint: j['hint'] as String?,
      gateCost: (j['gate'] as int?) ?? 0,
      parMoves: (j['par'] as int?) ?? 0,
      hazards: [
        for (final h in (j['hazards'] as List?) ?? const [])
          Hazard(_line((h as List).cast<int>(), w)),
      ],
    );
  }

  Map<String, dynamic> toJson() => {
    'number': number,
    'name': name,
    if (hint != null) 'hint': hint,
    'heat': heat,
    if (gateCost > 0) 'gate': gateCost,
    'par': parMoves,
    'grid': rows,
    if (hazards.isNotEmpty)
      'hazards': [
        for (final h in hazards)
          [
            h.cells.first % width,
            h.cells.first ~/ width,
            h.cells.last % width,
            h.cells.last ~/ width,
          ],
      ],
  };

  /// Cells of a straight line [x1, y1, x2, y2].
  static List<int> _line(List<int> p, int w) {
    if (p.length != 4 || (p[0] != p[2] && p[1] != p[3])) {
      throw const FormatException('Hazard path must be a straight line');
    }
    final dx = (p[2] - p[0]).sign, dy = (p[3] - p[1]).sign;
    final n = (p[2] - p[0]).abs() + (p[3] - p[1]).abs();
    return [for (var k = 0; k <= n; k++) (p[1] + dy * k) * w + p[0] + dx * k];
  }

  final int number;
  final String name;
  final String? hint;
  final List<String> rows;
  final int width;
  final int height;
  final int heat;
  final int gateCost;
  final List<Hazard> hazards;
  final int parMoves;

  int start = -1;
  int core = -1;
  final List<int> crystals = [];
  final List<int> meltables = [];

  int get world => (number - 1) ~/ 20 + 1;
  int get indexInWorld => (number - 1) % 20 + 1;

  String tile(int i) => rows[i ~/ width][i % width];

  /// Ticks after which every hazard is back where it started.
  int get hazardCycle {
    var l = 1;
    for (final h in hazards) {
      l = l * h.period ~/ _gcd(l, h.period);
    }
    return l;
  }

  static int _gcd(int a, int b) => b == 0 ? a : _gcd(b, a % b);
}
