import 'dart:math';

enum SudokuDifficulty {
  easy('Kolay', 40),
  medium('Orta', 32),
  hard('Zor', 27);

  const SudokuDifficulty(this.label, this.givens);
  final String label;

  /// Başlangıçta açık olan hücre sayısı.
  final int givens;
}

/// Bir Sudoku bulmacası. Hücreler 0-80 arası indekslerle tutulur;
/// 0 değeri boş hücre demektir.
class SudokuPuzzle {
  SudokuPuzzle({
    required List<int> puzzle,
    required List<int> solution,
    required this.difficulty,
  })  : puzzle = List.unmodifiable(puzzle),
        solution = List.unmodifiable(solution);

  final List<int> puzzle;
  final List<int> solution;
  final SudokuDifficulty difficulty;

  bool isGiven(int index) => puzzle[index] != 0;
}

/// Sudoku üretici ve çözücü.
///
/// 1. Geri izleme (backtracking) ile rastgele, tam dolu geçerli bir tahta
///    üretilir.
/// 2. Hücreler rastgele sırayla silinir; her silmeden sonra bulmacanın hâlâ
///    TEK çözümü olup olmadığı kontrol edilir. Birden fazla çözüm çıkarsa
///    hücre geri konur. Böylece her bulmaca adil ve tek çözümlüdür.
class SudokuGenerator {
  SudokuGenerator([Random? random]) : _random = random ?? Random();

  final Random _random;

  SudokuPuzzle generate(SudokuDifficulty difficulty) {
    final solution = List<int>.filled(81, 0);
    _fill(solution, 0);

    final puzzle = List<int>.of(solution);
    final order = List<int>.generate(81, (i) => i)..shuffle(_random);
    var filled = 81;
    for (final index in order) {
      if (filled <= difficulty.givens) break;
      final backup = puzzle[index];
      puzzle[index] = 0;
      if (countSolutions(puzzle, limit: 2) != 1) {
        puzzle[index] = backup;
      } else {
        filled--;
      }
    }
    return SudokuPuzzle(
      puzzle: puzzle,
      solution: solution,
      difficulty: difficulty,
    );
  }

  bool _fill(List<int> board, int start) {
    final index = board.indexOf(0, start);
    if (index == -1) return true;
    final digits = List<int>.generate(9, (i) => i + 1)..shuffle(_random);
    for (final d in digits) {
      if (canPlace(board, index, d)) {
        board[index] = d;
        if (_fill(board, index + 1)) return true;
        board[index] = 0;
      }
    }
    return false;
  }

  /// [board] için çözüm sayısını [limit]'e kadar sayar.
  static int countSolutions(List<int> board, {int limit = 2}) {
    final work = List<int>.of(board);
    var count = 0;

    bool search() {
      // En az adayı olan boş hücreyi seç (MRV sezgiseli) — çok daha hızlı.
      var best = -1;
      var bestCandidates = <int>[];
      for (var i = 0; i < 81; i++) {
        if (work[i] != 0) continue;
        final c = candidates(work, i);
        if (c.isEmpty) return false;
        if (best == -1 || c.length < bestCandidates.length) {
          best = i;
          bestCandidates = c;
          if (c.length == 1) break;
        }
      }
      if (best == -1) {
        count++;
        return count >= limit;
      }
      for (final d in bestCandidates) {
        work[best] = d;
        if (search()) return true;
      }
      work[best] = 0;
      return false;
    }

    search();
    return count;
  }

  static List<int> candidates(List<int> board, int index) {
    final used = <int>{};
    for (final peer in peersOf(index)) {
      if (board[peer] != 0) used.add(board[peer]);
    }
    return [
      for (var d = 1; d <= 9; d++)
        if (!used.contains(d)) d,
    ];
  }

  static bool canPlace(List<int> board, int index, int digit) {
    for (final peer in peersOf(index)) {
      if (board[peer] == digit) return false;
    }
    return true;
  }

  static final List<List<int>> _peers = List.generate(81, _computePeers);

  /// Aynı satır, sütun veya 3x3 kutudaki diğer hücreler.
  static List<int> peersOf(int index) => _peers[index];

  static List<int> _computePeers(int index) {
    final r = index ~/ 9, c = index % 9;
    final br = (r ~/ 3) * 3, bc = (c ~/ 3) * 3;
    final set = <int>{};
    for (var i = 0; i < 9; i++) {
      set.add(r * 9 + i);
      set.add(i * 9 + c);
      set.add((br + i ~/ 3) * 9 + bc + i % 3);
    }
    set.remove(index);
    return set.toList(growable: false);
  }

  /// Oyuncunun tahtasında kurallara aykırı (çakışan) hücreleri döndürür.
  static Set<int> conflicts(List<int> board) {
    final result = <int>{};
    for (var i = 0; i < 81; i++) {
      final v = board[i];
      if (v == 0) continue;
      for (final p in peersOf(i)) {
        if (board[p] == v) {
          result
            ..add(i)
            ..add(p);
        }
      }
    }
    return result;
  }

  static bool isSolved(List<int> board) =>
      !board.contains(0) && conflicts(board).isEmpty;
}
