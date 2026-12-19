import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:sabah_masasi/games/word_search/word_search.dart';

void main() {
  test('Türkçe büyük harf dönüşümü', () {
    expect(turkishUpper('çiçek'), 'ÇİÇEK');
    expect(turkishUpper('ılık'), 'ILIK');
    expect(turkishUpper('Şeftali ağacı'), 'ŞEFTALİ AĞACI');
  });

  group('WordSearchGenerator', () {
    const words = ['kahve', 'çay', 'simit', 'peynir', 'zeytin', 'bal', 'reçel'];

    test('tüm kelimeler ızgarada doğru yerde', () {
      final puzzle = WordSearchGenerator(Random(7)).generate(words, size: 10);
      expect(puzzle.words.length, words.length);
      for (final w in puzzle.words) {
        final letters = w.cells.map(puzzle.letterAt).join();
        expect(letters, w.word);
      }
    });

    test('ızgarada boş hücre kalmaz ve yalnızca Türk alfabesi kullanılır', () {
      final puzzle = WordSearchGenerator(Random(3)).generate(words, size: 9);
      for (final row in puzzle.grid) {
        expect(row.length, 9);
        for (final ch in row) {
          expect(turkishAlphabet.contains(ch), isTrue, reason: ch);
        }
      }
    });

    test('kelime iki yönden de seçilebilir', () {
      final puzzle = WordSearchGenerator(Random(11)).generate(words);
      final w = puzzle.words.first;
      expect(puzzle.match(w.start, w.end)?.word, w.word);
      expect(puzzle.match(w.end, w.start)?.word, w.word);
      expect(puzzle.match(w.start, w.start), isNull);
    });

    test('ızgaraya sığmayan kelime atlanır', () {
      final puzzle = WordSearchGenerator(Random(1))
          .generate(['kısa', 'buçokuzunbirkelime'], size: 6);
      expect(puzzle.words.map((w) => w.word), ['KISA']);
    });
  });

  group('lineBetween', () {
    test('yatay, dikey ve çapraz çizgiler', () {
      expect(
        WordSearchPuzzle.lineBetween(
          const GridPos(0, 0),
          const GridPos(0, 3),
        ).length,
        4,
      );
      expect(
        WordSearchPuzzle.lineBetween(
          const GridPos(4, 2),
          const GridPos(1, 2),
        ).length,
        4,
      );
      expect(
        WordSearchPuzzle.lineBetween(
          const GridPos(0, 0),
          const GridPos(2, 2),
        ).length,
        3,
      );
    });

    test('düz çizgi olmayan seçim boş döner', () {
      expect(
        WordSearchPuzzle.lineBetween(const GridPos(0, 0), const GridPos(1, 3)),
        isEmpty,
      );
    });
  });
}
