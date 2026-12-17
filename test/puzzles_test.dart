import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_grid/game/puzzle.dart';

void main() {
  test('every chart has a unique solution matching its answer', () {
    final bank = Puzzle.listFromJson(File(puzzleAsset).readAsStringSync());
    expect(bank.length, 30);
    for (final p in bank) {
      expect(PuzzleRules.isSolved(p, p.solution), true, reason: p.id);
      expect(PuzzleRules.countSolutions(p), 1, reason: p.id);
    }
  });
}
