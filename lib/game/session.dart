import 'puzzle.dart';

class GameSession {
  GameSession(this.puzzle) : board = [...puzzle.givens];
  final Puzzle puzzle;
  final List<int> board;
  final List<(int, int)> history = [];
  int seconds = 0, spent = 0;
  String? message;
  bool get solved => PuzzleRules.isSolved(puzzle, board);
  int get hintsLeft => puzzle.difficulty.hints - spent;
  void place(int i, int v) {
    if (puzzle.isGiven(i) || board[i] == v || solved) return;
    history.add((i, board[i]));
    board[i] = v;
    message = null;
  }

  void tap(int i) => place(i, (board[i] + 1) % 3);
  void clear(int i) => place(i, 0);
  void undo() {
    if (history.isEmpty || solved) return;
    final (i, v) = history.removeLast();
    board[i] = v;
    message = null;
  }

  void reset() {
    board.setAll(0, puzzle.givens);
    seconds = 0;
    spent = 0;
    history.clear();
    message = null;
  }

  void hint() {
    if (solved || hintsLeft == 0) return;
    final i = List.generate(
      board.length,
      (i) => i,
    ).firstWhere((i) => board[i] != puzzle.solution[i]);
    final answer = puzzle.solution[i];
    place(i, answer);
    spent++;
    message = '${puzzle.describe(i)} takes a ${symbols[answer]}.';
  }

  Map<String, dynamic> toJson() => {
    'cells': [...board],
    'clock': seconds,
    'spent': spent,
    'history': [
      for (final (i, v) in history) [i, v],
    ],
  };
  static GameSession restore(Puzzle p, Map<String, dynamic>? save) {
    final result = GameSession(p);
    if (save == null) return result;
    final values = save['cells'];
    if (values is! List || values.length != p.cells) return result;
    for (var i = 0; i < p.cells; i++) {
      final v = values[i];
      if (v is! int || v < 0 || v > 2 || p.isGiven(i) && v != p.givens[i]) {
        return result;
      }
    }
    result.board.setAll(0, values.cast<int>());
    if (save['clock'] case final int s when s >= 0) result.seconds = s;
    if (save['spent'] case final int n when n >= 0 && n <= p.difficulty.hints) {
      result.spent = n;
    }
    if (save['history'] case final List moves) {
      for (final move in moves) {
        if (move case [
          final int i,
          final int v,
        ] when i >= 0 && i < p.cells && !p.isGiven(i) && v >= 0 && v <= 2) {
          result.history.add((i, v));
        }
      }
    }
    return result;
  }
}
