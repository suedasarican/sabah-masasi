import 'dart:math';

/// "Masa düzeni" mantık bulmacası: kahvaltı masasındaki misafirler,
/// ipuçlarına göre soldan sağa numaralı sandalyelere yerleştirilir.
/// Her bulmacanın tek bir çözümü vardır.

/// Misafir isimleri; baş harfleri farklı olduğu için tahtada harfle de
/// ayırt edilirler.
const seatingGuests = ['Ayşe', 'Bora', 'Cem', 'Deniz', 'Elif', 'Fatih'];

/// İsmin tamlayan (-in) hâli, ünlü uyumuyla: Bora'nın, Ayşe'nin, Cem'in,
/// Deniz'in, Umut'un, Gül'ün.
String genitive(String name) {
  const vowels = 'aeıioöuüAEIİOÖUÜ';
  final last = name.split('').lastWhere(vowels.contains, orElse: () => 'e');
  final suffix = switch (last.toLowerCase()) {
    'a' || 'ı' => 'ın',
    'e' || 'i' || 'İ' => 'in',
    'o' || 'u' => 'un',
    _ => 'ün',
  };
  final endsWithVowel = vowels.contains(name[name.length - 1]);
  return "$name'${endsWithVowel ? 'n' : ''}$suffix";
}

enum ClueKind {
  seat,
  notSeat,
  end,
  notEnd,
  nextTo,
  notNextTo,
  leftOf,
  rightBefore,
}

/// Bir ipucu. [a] ve [b] misafir indeksleri, [seat] 0'dan başlayan sandalye.
class SeatingClue {
  const SeatingClue(this.kind, this.a, {this.b = -1, this.seat = -1});

  final ClueKind kind;
  final int a;
  final int b;
  final int seat;

  /// Tam bir yerleşim (misafir → sandalye) bu ipucunu sağlıyor mu?
  bool holds(List<int> seatOf, int seats) {
    final sa = seatOf[a];
    final sb = b >= 0 ? seatOf[b] : -1;
    return switch (kind) {
      ClueKind.seat => sa == seat,
      ClueKind.notSeat => sa != seat,
      ClueKind.end => sa == 0 || sa == seats - 1,
      ClueKind.notEnd => sa != 0 && sa != seats - 1,
      ClueKind.nextTo => (sa - sb).abs() == 1,
      ClueKind.notNextTo => (sa - sb).abs() != 1,
      ClueKind.leftOf => sa < sb,
      ClueKind.rightBefore => sb - sa == 1,
    };
  }

  /// Kısmi yerleşimde ipucu kesin olarak çiğnenmiş mi? (Henüz yerleşmemiş
  /// misafir için -1.) Kullanıcıya erken uyarı göstermek için.
  bool brokenBy(List<int> seatOf, int seats) {
    final placed = seatOf[a] >= 0 && (b < 0 || seatOf[b] >= 0);
    return placed && !holds(seatOf, seats);
  }

  String text(List<String> names) {
    final x = names[a];
    final y = b >= 0 ? names[b] : '';
    return switch (kind) {
      ClueKind.seat => '$x ${seat + 1}. sandalyede oturuyor.',
      ClueKind.notSeat => '$x ${seat + 1}. sandalyede oturmuyor.',
      ClueKind.end => '$x masanın bir ucunda oturuyor.',
      ClueKind.notEnd => '$x uçlarda oturmuyor.',
      ClueKind.nextTo => '$x ile $y yan yana.',
      ClueKind.notNextTo => '$x ile $y yan yana değil.',
      ClueKind.leftOf => '$x, ${genitive(y)} solunda bir yerde.',
      ClueKind.rightBefore => '$x, ${genitive(y)} hemen solunda.',
    };
  }
}

class SeatingPuzzle {
  const SeatingPuzzle({
    required this.names,
    required this.solution,
    required this.clues,
  });

  final List<String> names;

  /// solution[misafir] = sandalye (0'dan başlar).
  final List<int> solution;
  final List<SeatingClue> clues;

  int get size => names.length;

  bool isSolvedBy(List<int> seatOf) {
    if (seatOf.length != size) return false;
    for (var i = 0; i < size; i++) {
      if (seatOf[i] != solution[i]) return false;
    }
    return true;
  }
}

/// Tek çözümlü bulmaca üretir: rastgele bir oturma düzeni seçilir, bu
/// düzende doğru olan ipuçları karıştırılıp çözüm tekleşene kadar eklenir,
/// sonra gereksiz ipuçları çıkarılır.
class SeatingGenerator {
  SeatingGenerator([Random? random]) : _random = random ?? Random();

  final Random _random;

  SeatingPuzzle generate({int size = 5}) {
    final names = seatingGuests.take(size).toList();
    final seats = List<int>.generate(size, (i) => i)..shuffle(_random);
    final all = _permutations(size);

    final candidates = _trueClues(seats, size)..shuffle(_random);
    // Doğrudan "X. sandalyede" ipuçları bulmacayı kolaylaştırır: sona at.
    candidates.sort(
      (a, b) =>
          (a.kind == ClueKind.seat ? 1 : 0) - (b.kind == ClueKind.seat ? 1 : 0),
    );

    final clues = <SeatingClue>[];
    var remaining = all;
    for (final clue in candidates) {
      final next = remaining.where((p) => clue.holds(p, size)).toList();
      if (next.length == remaining.length) continue; // bilgi katmıyor
      clues.add(clue);
      remaining = next;
      if (remaining.length == 1) break;
    }

    // Gereksiz ipuçlarını çıkar (çözüm yine tek kalmalı).
    for (final clue in List.of(clues)..shuffle(_random)) {
      final without = clues.where((c) => c != clue).toList();
      if (_count(all, without, size) == 1) clues.remove(clue);
    }
    clues.shuffle(_random);
    return SeatingPuzzle(names: names, solution: seats, clues: clues);
  }

  /// İpuçlarına uyan yerleşim sayısı (test ve doğrulama için).
  static int countSolutions(SeatingPuzzle p) =>
      _count(_permutations(p.size), p.clues, p.size);

  static int _count(List<List<int>> perms, List<SeatingClue> clues, int size) =>
      perms.where((p) => clues.every((c) => c.holds(p, size))).length;

  List<SeatingClue> _trueClues(List<int> seatOf, int n) {
    final out = <SeatingClue>[];
    for (var a = 0; a < n; a++) {
      out.add(SeatingClue(ClueKind.seat, a, seat: seatOf[a]));
      for (var s = 0; s < n; s++) {
        if (s != seatOf[a]) out.add(SeatingClue(ClueKind.notSeat, a, seat: s));
      }
      final atEnd = seatOf[a] == 0 || seatOf[a] == n - 1;
      out.add(SeatingClue(atEnd ? ClueKind.end : ClueKind.notEnd, a));
      for (var b = 0; b < n; b++) {
        if (a == b) continue;
        final d = seatOf[b] - seatOf[a];
        if (a < b) {
          out.add(
            SeatingClue(
              d.abs() == 1 ? ClueKind.nextTo : ClueKind.notNextTo,
              a,
              b: b,
            ),
          );
        }
        if (d == 1) out.add(SeatingClue(ClueKind.rightBefore, a, b: b));
        if (d > 1) out.add(SeatingClue(ClueKind.leftOf, a, b: b));
      }
    }
    return out;
  }

  static List<List<int>> _permutations(int n) {
    final result = <List<int>>[];
    void go(List<int> current, Set<int> used) {
      if (current.length == n) {
        result.add(List.of(current));
        return;
      }
      for (var s = 0; s < n; s++) {
        if (used.add(s)) {
          current.add(s);
          go(current, used);
          current.removeLast();
          used.remove(s);
        }
      }
    }

    go([], {});
    return result;
  }
}
