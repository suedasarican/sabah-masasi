import 'dart:math';

import '../core/date_utils.dart';
import '../games/crossword/crossword.dart';
import '../games/seating/seating.dart';
import '../games/sudoku/sudoku.dart';
import '../games/word_search/word_search.dart';
import '../models/session.dart';
import 'crossword_words.dart';
import 'daily_content.dart';

/// Bir günün, seçilen seans uzunluğuna göre bulmaca menüsü.
///
/// Tarihten üretilen tohum (seed) sayesinde aynı gün aynı uzunlukta herkes
/// aynı bulmacaları alır. Uygulamadaki seans da kâğıt çıktısı da bu sınıfı
/// kullanır; böylece ikisi birebir aynı olur.
class DailyMenu {
  DailyMenu(DateTime date, this.length)
    : date = dateOnly(date),
      content = DailyContent(dateOnly(date)) {
    final seed = daySeed(this.date);
    final difficulty = switch (length) {
      SessionLength.short => SudokuDifficulty.easy,
      SessionLength.medium => SudokuDifficulty.medium,
      SessionLength.long => SudokuDifficulty.hard,
    };
    sudoku = SudokuGenerator(Random(seed + difficulty.index))
        .generate(difficulty);

    final theme = content.wordTheme;
    themeName = theme.key;
    final wordCount = switch (length) {
      SessionLength.short => 6,
      SessionLength.medium => 8,
      SessionLength.long => 10,
    };
    final words = (List.of(
      theme.value,
    )..shuffle(Random(seed))).take(wordCount).toList();
    wordSearch = WordSearchGenerator(Random(seed)).generate(
      words,
      size: length == SessionLength.short ? 9 : 10,
      allowBackwards: length == SessionLength.long,
    );

    crossword = CrosswordGenerator(Random(seed * 7 + length.index)).generate(
      crosswordEntries,
      size: 9,
      wordCount: switch (length) {
        SessionLength.short => 5,
        SessionLength.medium => 6,
        SessionLength.long => 8,
      },
    );

    seating = SeatingGenerator(Random(seed * 13 + length.index)).generate(
      size: switch (length) {
        SessionLength.short => 4,
        SessionLength.medium => 5,
        SessionLength.long => 6,
      },
    );
  }

  final DateTime date;
  final SessionLength length;
  final DailyContent content;
  late final SudokuPuzzle sudoku;
  late final WordSearchPuzzle wordSearch;
  late final CrosswordPuzzle crossword;
  late final SeatingPuzzle seating;
  late final String themeName;
}
