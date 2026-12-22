import 'dart:math';

import '../word_search/word_search.dart' show GridPos, turkishUpper;

/// Çengel bulmacadaki bir kelime.
class CrosswordWord {
  const CrosswordWord({
    required this.answer,
    required this.clue,
    required this.row,
    required this.col,
    required this.across,
    this.number = 0,
  });

  /// Büyük harfli cevap (ör. "ÇAY").
  final String answer;
  final String clue;
  final int row;
  final int col;

  /// true: soldan sağa, false: yukarıdan aşağı.
  final bool across;

  /// Izgarada başlangıç hücresine yazılan numara.
  final int number;

  int get length => answer.length;

  List<GridPos> get cells => [
    for (var i = 0; i < answer.length; i++)
      GridPos(across ? row : row + i, across ? col + i : col),
  ];

  CrosswordWord copyWith({int? row, int? col, int? number}) => CrosswordWord(
    answer: answer,
    clue: clue,
    row: row ?? this.row,
    col: col ?? this.col,
    across: across,
    number: number ?? this.number,
  );
}

/// Kurulmuş bir çengel bulmaca: boyutlar ve numaralanmış kelimeler.
class CrosswordPuzzle {
  CrosswordPuzzle({required this.rows, required this.cols, required this.words})
    : solution = {
        for (final w in words)
          for (var i = 0; i < w.length; i++) w.cells[i]: w.answer[i],
      };

  final int rows;
  final int cols;
  final List<CrosswordWord> words;

  /// Harf içeren her hücre ve doğru harfi.
  final Map<GridPos, String> solution;

  bool isCell(GridPos p) => solution.containsKey(p);

  List<CrosswordWord> get across => words.where((w) => w.across).toList();
  List<CrosswordWord> get down => words.where((w) => !w.across).toList();

  /// Hücrenin başlangıç numarası (yoksa null).
  int? numberAt(GridPos p) {
    for (final w in words) {
      if (w.row == p.row && w.col == p.col) return w.number;
    }
    return null;
  }

  /// Hücreden geçen, istenen yöndeki kelime.
  CrosswordWord? wordAt(GridPos p, {required bool across}) {
    for (final w in words) {
      if (w.across == across && w.cells.contains(p)) return w;
    }
    return null;
  }

  /// Kullanıcının harfleriyle bulmaca tamamen doğru mu?
  bool isSolvedBy(Map<GridPos, String> letters) =>
      solution.entries.every((e) => letters[e.key] == e.value);
}

/// Kelime havuzundan küçük bir çengel bulmaca kurar.
///
/// İlk kelime ortaya yatay yerleşir. Sonraki her aday kelime için, mevcut
/// harflerle kesişen ve kurallara uyan tüm konumlar denenir; en çok kesişen
/// konum seçilir. Kurallar: ızgaradan taşmamak, farklı harfle çakışmamak,
/// kesişme dışında yan yana kelime oluşturmamak, kelimenin başı ve sonu boş
/// kalmak. Sonunda ızgara dolu alana göre kırpılır ve kelimeler numaralanır.
class CrosswordGenerator {
  CrosswordGenerator([Random? random]) : _random = random ?? Random();

  final Random _random;

  CrosswordPuzzle generate(
    List<(String, String)> entries, {
    int size = 9,
    int wordCount = 6,
  }) {
    final pool = [
      for (final (word, clue) in entries)
        if (turkishUpper(word).length >= 3 && turkishUpper(word).length <= size)
          (turkishUpper(word), clue),
    ]..shuffle(_random);

    CrosswordPuzzle? best;
    // Birkaç deneme yapılır; en çok kelime yerleşen bulmaca seçilir.
    for (var attempt = 0; attempt < 12; attempt++) {
      final placed = _build(pool, size, wordCount);
      if (best == null || placed.length > best.words.length) {
        best = _finish(placed);
      }
      if (placed.length >= wordCount) break;
      pool.shuffle(_random);
    }
    return best!;
  }

  List<CrosswordWord> _build(
    List<(String, String)> pool,
    int size,
    int wordCount,
  ) {
    final grid = <GridPos, String>{};
    final placed = <CrosswordWord>[];

    // İlk kelime: 4-7 harfli, ortada yatay.
    final first = pool.firstWhere(
      (e) => e.$1.length >= 4,
      orElse: () => pool.first,
    );
    final firstWord = CrosswordWord(
      answer: first.$1,
      clue: first.$2,
      row: size ~/ 2,
      col: (size - first.$1.length) ~/ 2,
      across: true,
    );
    _place(grid, firstWord);
    placed.add(firstWord);

    for (final (answer, clue) in pool) {
      if (placed.length >= wordCount) break;
      if (placed.any((w) => w.answer == answer)) continue;
      final options = <(CrosswordWord, int)>[];
      for (final entry in grid.entries) {
        for (var i = 0; i < answer.length; i++) {
          if (answer[i] != entry.value) continue;
          for (final across in const [true, false]) {
            final candidate = CrosswordWord(
              answer: answer,
              clue: clue,
              row: across ? entry.key.row : entry.key.row - i,
              col: across ? entry.key.col - i : entry.key.col,
              across: across,
            );
            final crossings = _fits(grid, candidate, size);
            if (crossings > 0) options.add((candidate, crossings));
          }
        }
      }
      if (options.isEmpty) continue;
      final most = options.map((o) => o.$2).reduce(max);
      final top = options.where((o) => o.$2 == most).toList();
      final choice = top[_random.nextInt(top.length)].$1;
      _place(grid, choice);
      placed.add(choice);
    }
    return placed;
  }

  void _place(Map<GridPos, String> grid, CrosswordWord w) {
    final cells = w.cells;
    for (var i = 0; i < cells.length; i++) {
      grid[cells[i]] = w.answer[i];
    }
  }

  /// Kelime yerleşebilirse kesişme sayısını, yerleşemezse -1 döndürür.
  int _fits(Map<GridPos, String> grid, CrosswordWord w, int size) {
    final cells = w.cells;
    if (cells.any(
      (c) => c.row < 0 || c.col < 0 || c.row >= size || c.col >= size,
    )) {
      return -1;
    }
    // Kelimenin hemen önü ve arkası boş olmalı.
    final before = w.across
        ? GridPos(w.row, w.col - 1)
        : GridPos(w.row - 1, w.col);
    final after = w.across
        ? GridPos(w.row, w.col + w.length)
        : GridPos(w.row + w.length, w.col);
    if (grid.containsKey(before) || grid.containsKey(after)) return -1;

    var crossings = 0;
    for (var i = 0; i < cells.length; i++) {
      final c = cells[i];
      final existing = grid[c];
      if (existing != null) {
        if (existing != w.answer[i]) return -1;
        crossings++;
        continue;
      }
      // Boş hücrenin yanları (kelimeye dik yönde) da boş olmalı; yoksa
      // istenmeyen iki harfli "kelimeler" oluşur.
      final sides = w.across
          ? [GridPos(c.row - 1, c.col), GridPos(c.row + 1, c.col)]
          : [GridPos(c.row, c.col - 1), GridPos(c.row, c.col + 1)];
      if (sides.any(grid.containsKey)) return -1;
    }
    // Tamamı mevcut harflerden oluşan bir yerleşim yeni kelime değildir.
    if (crossings == cells.length) return -1;
    return crossings;
  }

  /// Izgarayı kırpar ve kelimeleri satır-sütun sırasıyla numaralar.
  CrosswordPuzzle _finish(List<CrosswordWord> placed) {
    final cells = placed.expand((w) => w.cells);
    final minRow = cells.map((c) => c.row).reduce(min);
    final minCol = cells.map((c) => c.col).reduce(min);
    final maxRow = cells.map((c) => c.row).reduce(max);
    final maxCol = cells.map((c) => c.col).reduce(max);

    final shifted = [
      for (final w in placed)
        w.copyWith(row: w.row - minRow, col: w.col - minCol),
    ];
    final starts = {for (final w in shifted) GridPos(w.row, w.col)}.toList()
      ..sort((a, b) => a.row != b.row ? a.row - b.row : a.col - b.col);
    final numbers = {for (var i = 0; i < starts.length; i++) starts[i]: i + 1};
    final words = [
      for (final w in shifted)
        w.copyWith(number: numbers[GridPos(w.row, w.col)]),
    ]..sort((a, b) => a.number - b.number);

    return CrosswordPuzzle(
      rows: maxRow - minRow + 1,
      cols: maxCol - minCol + 1,
      words: words,
    );
  }
}
