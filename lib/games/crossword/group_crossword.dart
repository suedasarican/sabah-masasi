import 'dart:math';

import '../../content/crossword_words.dart';
import 'crossword.dart';

/// Grubun ortak çengel bulmacası. Izgara buluta yazılmaz: grup kimliği ve tur
/// numarasından üretildiği için her üyenin telefonunda aynı bulmaca kurulur.
CrosswordPuzzle groupCrossword(String groupId, int round) {
  final seed = '$groupId#$round'.codeUnits.fold(
    17,
    (h, c) => (h * 31 + c) % 1000000007,
  );
  return CrosswordGenerator(Random(seed))
      .generate(crosswordEntries, size: 11, wordCount: 12);
}
