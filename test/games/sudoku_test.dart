import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:sabah_masasi/games/sudoku/sudoku.dart';

void main() {
  group('SudokuGenerator', () {
    for (final difficulty in SudokuDifficulty.values) {
      test('${difficulty.label} bulmaca geçerli ve tek çözümlü', () {
        final puzzle = SudokuGenerator(Random(42)).generate(difficulty);

        // Çözüm kurallara uygun ve tam dolu olmalı.
        expect(SudokuGenerator.isSolved(puzzle.solution), isTrue);

        // Açık hücreler çözümle uyumlu olmalı.
        for (var i = 0; i < 81; i++) {
          if (puzzle.puzzle[i] != 0) {
            expect(puzzle.puzzle[i], puzzle.solution[i]);
          }
        }

        // Açık hücre sayısı zorluk hedefine eşit (ya da tekliği korumak
        // için biraz fazla) olmalı.
        final givens = puzzle.puzzle.where((v) => v != 0).length;
        expect(givens, greaterThanOrEqualTo(difficulty.givens));
        expect(givens, lessThan(difficulty.givens + 8));

        // Tek çözüm.
        expect(SudokuGenerator.countSolutions(puzzle.puzzle), 1);
      });
    }

    test('aynı tohum aynı bulmacayı üretir (günün bulmacası)', () {
      final a = SudokuGenerator(Random(20261219))
          .generate(SudokuDifficulty.easy);
      final b = SudokuGenerator(Random(20261219))
          .generate(SudokuDifficulty.easy);
      expect(a.puzzle, b.puzzle);
    });
  });

  group('kurallar', () {
    test('çakışan hücreler bulunur', () {
      final board = List<int>.filled(81, 0);
      board[0] = 5;
      board[8] = 5; // aynı satır
      board[40] = 3;
      expect(SudokuGenerator.conflicts(board), {0, 8});
    });

    test('boş hücre varken çözülmüş sayılmaz', () {
      final p = SudokuGenerator(Random(1)).generate(SudokuDifficulty.easy);
      expect(SudokuGenerator.isSolved(p.puzzle), isFalse);
    });

    test('her hücrenin 20 komşusu vardır', () {
      for (var i = 0; i < 81; i++) {
        expect(SudokuGenerator.peersOf(i).length, 20);
      }
    });
  });
}
