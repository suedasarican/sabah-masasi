import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:sabah_masasi/content/crossword_words.dart';
import 'package:sabah_masasi/games/crossword/crossword.dart';
import 'package:sabah_masasi/games/crossword/group_crossword.dart';
import 'package:sabah_masasi/games/word_search/word_search.dart';

/// Izgarada soldan sağa ve yukarıdan aşağı okunan, 2+ harfli her dizi
/// bulmacadaki bir kelime olmalı (istenmeyen "kelimeler" oluşmamalı).
void expectValid(CrosswordPuzzle p) {
  final grid = p.solution;
  final words = {
    for (final w in p.words) '${w.across}:${w.row}:${w.col}': w.answer,
  };
  for (final across in [true, false]) {
    for (var a = 0; a < (across ? p.rows : p.cols); a++) {
      var run = <GridPos>[];
      void flush() {
        if (run.length >= 2) {
          final key = '$across:${run.first.row}:${run.first.col}';
          expect(
            words[key],
            run.map((c) => grid[c]).join(),
            reason: 'beklenmeyen dizi $key',
          );
        }
        run = [];
      }

      for (var b = 0; b < (across ? p.cols : p.rows); b++) {
        final pos = across ? GridPos(a, b) : GridPos(b, a);
        if (grid.containsKey(pos)) {
          run.add(pos);
        } else {
          flush();
        }
      }
      flush();
    }
  }
}

void main() {
  test('ortak bulmaca: her üyede aynı, her turda ve grupta farklı', () {
    String shape(String group, int round) => groupCrossword(
      group,
      round,
    ).words.map((w) => '${w.answer}${w.row},${w.col}${w.across}').join(' ');
    expect(shape('g1', 1), shape('g1', 1));
    expect(shape('g1', 1), isNot(shape('g1', 2)));
    expect(shape('g1', 1), isNot(shape('g2', 1)));
    for (var round = 1; round <= 100; round++) {
      // Güvenlik kuralı kelime sırasını 0-11 ile sınırlar.
      expect(
        groupCrossword('grup', round).words.length,
        inInclusiveRange(9, 12),
      );
    }
  });

  test('her tohumla geçerli, numaralı ve birbirine bağlı bulmaca kurulur', () {
    for (var seed = 0; seed < 60; seed++) {
      final p = CrosswordGenerator(Random(seed))
          .generate(crosswordEntries, size: 9, wordCount: 6);
      expect(p.words.length, greaterThanOrEqualTo(5), reason: 'seed $seed');
      expect(p.rows, lessThanOrEqualTo(9));
      expect(p.cols, lessThanOrEqualTo(9));
      expectValid(p);
      // Numaralar 1'den başlar ve artar.
      final numbers = p.words.map((w) => w.number).toSet().toList()..sort();
      expect(numbers.first, 1);
      // Her kelime en az bir başka kelimeyle kesişir (bulmaca tek parça).
      for (final w in p.words) {
        final others = p.words
            .where((o) => o != w)
            .expand((o) => o.cells)
            .toSet();
        expect(
          w.cells.any(others.contains),
          isTrue,
          reason: 'seed $seed ${w.answer}',
        );
      }
      // İpuçları boş değil, cevaplar tekrar etmez.
      expect(p.words.every((w) => w.clue.isNotEmpty), isTrue);
      expect(p.words.map((w) => w.answer).toSet().length, p.words.length);
    }
  });

  test('çözüm kontrolü ve hücre sorguları', () {
    final p = CrosswordGenerator(Random(5)).generate(crosswordEntries);
    final w = p.words.first;
    expect(p.numberAt(GridPos(w.row, w.col)), w.number);
    expect(p.wordAt(w.cells.last, across: w.across), w);
    expect(p.isSolvedBy({}), isFalse);
    expect(p.isSolvedBy(Map.of(p.solution)), isTrue);
    final wrong = Map.of(p.solution)..[w.cells.first] = 'X';
    expect(p.isSolvedBy(wrong), isFalse);
  });

  test('havuzdaki kelimeler Türkçe alfabeyle yazılmış ve ipuçları dolu', () {
    for (final (word, clue) in crosswordEntries) {
      final upper = turkishUpper(word);
      expect(
        upper.split('').every(turkishAlphabet.contains),
        isTrue,
        reason: word,
      );
      expect(clue.trim(), isNotEmpty);
    }
  });
}
