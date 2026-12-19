import 'dart:math';

/// Türkçe büyük harf dönüşümü. Dart'ın toUpperCase() metodu "i" harfini
/// "I" yapar; Türkçede doğrusu "İ" olduğu için önce özel harfler çevrilir.
String turkishUpper(String input) => input
    .replaceAll('i', 'İ')
    .replaceAll('ı', 'I')
    .toUpperCase();

const turkishAlphabet = 'ABCÇDEFGĞHIİJKLMNOÖPRSŞTUÜVYZ';

/// Izgara üzerindeki bir hücre.
class GridPos {
  const GridPos(this.row, this.col);
  final int row;
  final int col;

  @override
  bool operator ==(Object other) =>
      other is GridPos && other.row == row && other.col == col;

  @override
  int get hashCode => Object.hash(row, col);

  @override
  String toString() => '($row,$col)';
}

/// Kelimenin yerleştirilebileceği yönler.
enum WordDirection {
  right(0, 1),
  down(1, 0),
  downRight(1, 1),
  upRight(-1, 1),
  left(0, -1),
  up(-1, 0),
  upLeft(-1, -1),
  downLeft(1, -1);

  const WordDirection(this.dr, this.dc);
  final int dr;
  final int dc;

  bool get isForward =>
      this == right || this == down || this == downRight || this == upRight;
}

class PlacedWord {
  const PlacedWord({
    required this.word,
    required this.start,
    required this.direction,
  });

  /// Büyük harfli (ızgaradaki) hâli.
  final String word;
  final GridPos start;
  final WordDirection direction;

  List<GridPos> get cells => [
        for (var i = 0; i < word.length; i++)
          GridPos(
            start.row + direction.dr * i,
            start.col + direction.dc * i,
          ),
      ];

  GridPos get end => cells.last;
}

class WordSearchPuzzle {
  const WordSearchPuzzle({
    required this.size,
    required this.grid,
    required this.words,
  });

  final int size;
  final List<List<String>> grid;
  final List<PlacedWord> words;

  String letterAt(GridPos p) => grid[p.row][p.col];

  /// Kullanıcının seçtiği başlangıç ve bitiş hücresi bir kelimeye denk
  /// geliyorsa o kelimeyi döndürür. Kelime ters yönden de seçilebilir.
  PlacedWord? match(GridPos a, GridPos b) {
    for (final w in words) {
      if ((w.start == a && w.end == b) || (w.start == b && w.end == a)) {
        return w;
      }
    }
    return null;
  }

  /// İki hücre aynı satır, sütun veya çapraz üzerindeyse aradaki hücreler.
  static List<GridPos> lineBetween(GridPos a, GridPos b) {
    final dr = b.row - a.row, dc = b.col - a.col;
    if (dr != 0 && dc != 0 && dr.abs() != dc.abs()) return const [];
    final steps = max(dr.abs(), dc.abs());
    final sr = dr.sign, sc = dc.sign;
    return [
      for (var i = 0; i <= steps; i++) GridPos(a.row + sr * i, a.col + sc * i),
    ];
  }
}

/// Kelime avı üretici: kelimeleri rastgele yön ve konumlara yerleştirir,
/// boş hücreleri Türk alfabesinden rastgele harflerle doldurur.
class WordSearchGenerator {
  WordSearchGenerator([Random? random]) : _random = random ?? Random();

  final Random _random;

  WordSearchPuzzle generate(
    List<String> words, {
    int size = 10,
    bool allowBackwards = false,
    int maxAttemptsPerWord = 200,
  }) {
    final grid = List.generate(size, (_) => List<String>.filled(size, ''));
    final directions = WordDirection.values
        .where((d) => allowBackwards || d.isForward)
        .toList();

    // Uzun kelimeleri önce yerleştirmek başarı oranını artırır.
    final prepared = words
        .map(turkishUpper)
        .map((w) => w.replaceAll(RegExp(r'\s+'), ''))
        .where((w) => w.length >= 2 && w.length <= size)
        .toSet()
        .toList()
      ..sort((a, b) => b.length.compareTo(a.length));

    final placed = <PlacedWord>[];
    for (final word in prepared) {
      for (var attempt = 0; attempt < maxAttemptsPerWord; attempt++) {
        final dir = directions[_random.nextInt(directions.length)];
        final start = GridPos(_random.nextInt(size), _random.nextInt(size));
        final candidate = PlacedWord(word: word, start: start, direction: dir);
        if (_fits(grid, candidate, size)) {
          for (var i = 0; i < word.length; i++) {
            final c = candidate.cells[i];
            grid[c.row][c.col] = word[i];
          }
          placed.add(candidate);
          break;
        }
      }
    }

    for (final row in grid) {
      for (var c = 0; c < size; c++) {
        if (row[c].isEmpty) {
          row[c] = turkishAlphabet[_random.nextInt(turkishAlphabet.length)];
        }
      }
    }
    return WordSearchPuzzle(size: size, grid: grid, words: placed);
  }

  bool _fits(List<List<String>> grid, PlacedWord w, int size) {
    final cells = w.cells;
    for (var i = 0; i < cells.length; i++) {
      final c = cells[i];
      if (c.row < 0 || c.row >= size || c.col < 0 || c.col >= size) {
        return false;
      }
      final existing = grid[c.row][c.col];
      if (existing.isNotEmpty && existing != w.word[i]) return false;
    }
    return true;
  }
}
