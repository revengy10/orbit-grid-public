import 'dart:convert';

const puzzleAsset = 'assets/puzzles/puzzles.json';

enum Difficulty {
  easy('Easy', 3),
  medium('Medium', 2),
  hard('Hard', 1);

  const Difficulty(this.label, this.hints);
  final String label;
  final int hints;
}

typedef Relation = ({int a, int b, bool same});

class Puzzle {
  Puzzle._(Map<String, dynamic> map)
    : id = map['id'] as String,
      level = map['level'] as String,
      size = map['size'] as int,
      difficulty = Difficulty.values.singleWhere(
        (d) => d.label == map['difficulty'],
      ),
      givens = List<int>.from(map['givens'] as List),
      solution = List<int>.from(map['solution'] as List),
      relations = [
        for (final r in map['relations'])
          (a: r['a'] as int, b: r['b'] as int, same: r['same'] as bool),
      ];
  final String id, level;
  final int size;
  final Difficulty difficulty;
  final List<int> givens, solution;
  final List<Relation> relations;
  int get cells => size * size;
  bool isGiven(int i) => givens[i] > 0;
  String describe(int i) => 'row ${1 + i ~/ size}, column ${1 + i % size}';
  static List<Puzzle> listFromJson(String source) => [
    for (final row in jsonDecode(source)) Puzzle._(row),
  ];
}

const symbols = ['empty', 'star', 'orbit'];

class PuzzleRules {
  static Set<int> conflicts(Puzzle p, List<int> board) {
    final flagged = <int>{};
    for (final link in p.relations) {
      final a = board[link.a], b = board[link.b];
      if (a * b != 0 && (a == b) != link.same) flagged.addAll([link.a, link.b]);
    }
    void inspect(List<int> indices) {
      for (final value in [1, 2]) {
        final used = indices.where((i) => board[i] == value);
        if (used.length > p.size ~/ 2) flagged.addAll(used);
        var streak = <int>[];
        for (final i in indices) {
          if (board[i] != value) {
            streak = [];
            continue;
          }
          streak.add(i);
          if (streak.length >= 3) flagged.addAll(streak);
        }
      }
    }

    for (var i = 0; i < p.size; i++) {
      inspect(List.generate(p.size, (j) => i * p.size + j));
      inspect(List.generate(p.size, (j) => j * p.size + i));
    }
    return flagged;
  }

  static bool isSolved(Puzzle p, List<int> values) {
    if (values.length != p.cells || values.any((v) => v != 1 && v != 2)) {
      return false;
    }
    for (var i = 0; i < p.cells; i++) {
      if (p.isGiven(i) && values[i] != p.givens[i]) return false;
    }
    return conflicts(p, values).isEmpty;
  }

  static int countSolutions(Puzzle p) {
    final trial = [...p.givens];
    int search() {
      if (conflicts(p, trial).isNotEmpty) return 0;
      final i = trial.indexOf(0);
      if (i < 0) return 1;
      trial[i] = 1;
      final first = search();
      trial[i] = 2;
      final second = first >= 2 ? 0 : search();
      trial[i] = 0;
      return first + second;
    }

    return search();
  }
}
