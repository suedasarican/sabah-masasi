import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:sabah_masasi/games/seating/seating.dart';

void main() {
  test(
    'üretilen her bulmacanın tek çözümü var ve çözüm tüm ipuçlarını sağlar',
    () {
      for (final size in [4, 5, 6]) {
        for (var seed = 0; seed < 25; seed++) {
          final p = SeatingGenerator(Random(seed)).generate(size: size);
          expect(
            SeatingGenerator.countSolutions(p),
            1,
            reason: 'size $size seed $seed',
          );
          expect(p.clues.every((c) => c.holds(p.solution, size)), isTrue);
          expect(p.isSolvedBy(p.solution), isTrue);
          // İpucu sayısı makul: ne bir tane ne de onlarca.
          expect(p.clues.length, inInclusiveRange(2, size * 3));
          // Hiçbir ipucu gereksiz değil.
          for (final c in p.clues) {
            final reduced = SeatingPuzzle(
              names: p.names,
              solution: p.solution,
              clues: p.clues.where((x) => x != c).toList(),
            );
            expect(SeatingGenerator.countSolutions(reduced), greaterThan(1));
          }
        }
      }
    },
  );

  test('ipucu metinleri ve kısmi yerleşimde çiğneme kontrolü', () {
    const c = SeatingClue(ClueKind.rightBefore, 0, b: 1);
    expect(c.text(seatingGuests), "Ayşe, Bora'nın hemen solunda.");
    expect(
      ['Ayşe', 'Bora', 'Cem', 'Deniz', 'Umut', 'Gül', 'Ilgaz'].map(genitive),
      [
        "Ayşe'nin",
        "Bora'nın",
        "Cem'in",
        "Deniz'in",
        "Umut'un",
        "Gül'ün",
        "Ilgaz'ın",
      ],
    );
    expect(c.holds([1, 2, 0], 3), isTrue);
    expect(c.holds([2, 1, 0], 3), isFalse);
    expect(c.brokenBy([2, -1, -1], 3), isFalse); // Bora henüz oturmadı
    expect(c.brokenBy([2, 1, -1], 3), isTrue);
    expect(const SeatingClue(ClueKind.end, 2).holds([0, 1, 2], 3), isTrue);
  });
}
