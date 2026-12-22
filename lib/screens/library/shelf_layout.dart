import 'dart:math' as math;

import '../../models/book.dart';

/// Rafın ölçüleri. Bir raf satırı yukarıdan aşağıya: kitapların durduğu
/// boşluk, rafın üstten görünen yüzeyi ve rafın ön kenarı.
abstract final class ShelfMetrics {
  static const rowHeight = 222.0;

  /// Raf yüzeyinin arka kenarı.
  static const surfaceTop = 186.0;

  /// Kitapların bastığı çizgi (raf yüzeyinin ortası).
  static const floor = 197.0;

  /// Raf yüzeyinin bittiği, ön kenarın başladığı çizgi.
  static const lipTop = 204.0;

  /// Dikey bölmenin kalınlığı.
  static const divider = 9.0;

  /// Bölme kenarıyla ilk kitap arasındaki boşluk.
  static const inset = 7.0;

  /// Kitabın sağ yan yüzünün ve üstünün görünen derinliği.
  static const bookDepth = 7.0;
  static const bookRise = 5.0;
}

/// Her çalıştırmada aynı kalan basit karma. (`String.hashCode` için
/// böyle bir güvence yok; kitabın rengi ve boyu hep aynı kalmalı.)
int stableHash(String s) {
  var h = 17;
  for (final c in s.codeUnits) {
    h = (h * 31 + c) & 0x3fffffff;
  }
  return h;
}

/// Bir kitabın raftaki kalınlığı ve boyu.
///
/// Kalınlık sayfa sayısından gelir; boy, kitaba özgü ama değişmezdir.
class BookShape {
  const BookShape(this.width, this.height);

  factory BookShape.of(Book book) {
    final h = stableHash(book.id);
    final width = book.pageCount > 0
        ? 27 + math.min(book.pageCount, 900) / 900 * 27
        : 30.0 + h % 13;
    final minHeight = book.title.length > 18 ? 146 : 122;
    final height = minHeight + (h ~/ 13) % (169 - minHeight);
    return BookShape(width, height.toDouble());
  }

  final double width;
  final double height;
}

/// Rafta yeri belli olan kitap. [x], rafın iç sol kenarına göredir.
class PlacedBook {
  const PlacedBook(this.book, this.shape, this.x, {this.angle = 0});

  final Book book;
  final BookShape shape;
  final double x;

  /// Sola, yanındaki kitaba yaslanma açısı (radyan).
  final double angle;

  /// Kitabın kapladığı alanın sağ ucu.
  double get right =>
      x +
      (shape.width + ShelfMetrics.bookDepth) * math.cos(angle) +
      (angle > 0 ? 2 : 0);
}

/// İki dikey tahta arasındaki bölme.
class ShelfBay {
  ShelfBay(this.left, this.width);

  final double left;
  final double width;
  final List<PlacedBook> books = [];

  double get right => left + width;
  double get usedRight => books.isEmpty ? left : books.last.right;
  double get spare => right - usedRight;
}

enum ShelfDecorKind {
  plant(64, 80),
  mug(50, 44),
  bookend(42, 66);

  const ShelfDecorKind(this.width, this.height);
  final double width;
  final double height;
}

class ShelfDecor {
  const ShelfDecor(this.kind, this.x);
  final ShelfDecorKind kind;
  final double x;
}

class ShelfRow {
  ShelfRow(this.bays);

  final List<ShelfBay> bays;
  final List<ShelfDecor> decor = [];

  Iterable<PlacedBook> get books => bays.expand((b) => b.books);
}

/// Kitapları verilen sırayla raflara dizer. Bölme dolunca sonrakine, raf
/// dolunca yeni rafa geçer; en az [minRows] raf her zaman görünür.
///
/// Dizilim yalnızca sıraya bağlıdır: sona eklenen kitap, önceki kitapların
/// yerini değiştirmez. [firstRow], kitaplığın kaçıncı rafından başlandığıdır.
List<ShelfRow> layoutShelves(
  List<Book> books, {
  required double innerWidth,
  int minRows = 3,
  int firstRow = 0,
}) {
  final rows = <ShelfRow>[ShelfRow(_baysFor(firstRow, innerWidth))];
  var bayIndex = 0;

  for (final book in books) {
    final shape = BookShape.of(book);
    while (true) {
      final bay = rows.last.bays[bayIndex];
      final x = bay.books.isEmpty
          ? bay.left + ShelfMetrics.inset
          : bay.books.last.x + bay.books.last.shape.width + 0.5;
      final fits = x + shape.width + ShelfMetrics.bookDepth <= bay.right;
      if (fits || bay.books.isEmpty) {
        bay.books.add(PlacedBook(book, shape, x));
        break;
      }
      bayIndex++;
      if (bayIndex == rows.last.bays.length) {
        rows.add(ShelfRow(_baysFor(firstRow + rows.length, innerWidth)));
        bayIndex = 0;
      }
    }
  }
  while (rows.length < minRows) {
    rows.add(ShelfRow(_baysFor(firstRow + rows.length, innerWidth)));
  }

  for (final (i, row) in rows.indexed) {
    row.bays.forEach(_leanLast);
    _decorate(row, firstRow + i);
  }
  return rows;
}

/// Bölmeler raftan rafa değişir; mobilyayı tekdüze olmaktan çıkarır.
List<ShelfBay> _baysFor(int row, double width) {
  final List<double> ratios;
  if (width < 480) {
    ratios = switch (row % 3) {
      0 => const [0.62, 0.38],
      1 => const [0.38, 0.62],
      _ => const [1],
    };
  } else {
    final n = math.max(2, (width / 230).round()) - row % 2;
    ratios = List.filled(n, 1 / n);
  }
  final usable = width - ShelfMetrics.divider * (ratios.length - 1);
  var x = 0.0;
  return [
    for (final r in ratios)
      () {
        final bay = ShelfBay(x, usable * r);
        x += usable * r + ShelfMetrics.divider;
        return bay;
      }(),
  ];
}

/// Yer varsa bölmenin son kitabı yanındakine yaslanır.
void _leanLast(ShelfBay bay) {
  if (bay.books.length < 2) return;
  final last = bay.books.last;
  if (stableHash(last.book.id) % 3 == 0) return;
  const angle = 0.13;
  final neighbour = bay.books[bay.books.length - 2];
  final reach = math.min(
    last.shape.height * math.sin(angle),
    neighbour.shape.height * math.tan(angle),
  );
  final leaned = PlacedBook(
    last.book,
    last.shape,
    neighbour.x + neighbour.shape.width + reach,
    angle: angle,
  );
  if (leaned.right <= bay.right) bay.books.last = leaned;
}

void _decorate(ShelfRow row, int index) {
  final filled = row.bays.where((b) => b.books.isNotEmpty);
  if (filled.isNotEmpty) {
    final bay = filled.last;
    const end = ShelfDecorKind.bookend;
    if (bay.books.length > 1 &&
        bay.books.last.angle == 0 &&
        bay.spare > end.width + 6) {
      row.decor.add(ShelfDecor(end, bay.usedRight - 5));
    }
  }
  if (index % 3 == 1 && filled.isEmpty) return;
  final kind = index.isEven ? ShelfDecorKind.plant : ShelfDecorKind.mug;
  final bay = row.bays.last;
  final taken = row.decor.isNotEmpty && row.decor.first.x >= bay.left
      ? ShelfDecorKind.bookend.width
      : 0;
  if (bay.spare - taken > kind.width + 24) {
    // Boş, bölmesiz rafta eşya solda durur; sağ altı "Kitap ekle" örter.
    final x = filled.isEmpty && row.bays.length == 1
        ? bay.left + 18
        : bay.right - kind.width - 12;
    row.decor.add(ShelfDecor(kind, x));
  }
}
