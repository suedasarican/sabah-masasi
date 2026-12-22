import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sabah_masasi/models/book.dart';
import 'package:sabah_masasi/screens/library/cover_color.dart';
import 'package:sabah_masasi/screens/library/shelf_layout.dart';

List<Book> _books(int n) => [
  for (var i = 0; i < n; i++)
    Book(
      id: 'kitap-$i-${i * 7919}',
      title: 'Kitap $i',
      authors: const [],
      status: BookStatus.reading,
      addedAt: DateTime(2026, 1, 1).add(Duration(days: i)),
      pageCount: (i * 137) % 1200,
    ),
];

void main() {
  test('her kitap bir kez, sırayla, taşmadan ve çakışmadan yerleşir', () {
    for (final width in [264.0, 355.0, 440.0, 824.0]) {
      for (final n in [0, 1, 5, 12, 60, 300]) {
        final books = _books(n);
        final rows = layoutShelves(books, innerWidth: width);
        expect([
          for (final r in rows)
            for (final p in r.books) p.book.id,
        ], books.map((b) => b.id));
        for (final row in rows) {
          for (final bay in row.bays) {
            expect(bay.right, lessThanOrEqualTo(width + 0.01));
            for (final (i, p) in bay.books.indexed) {
              expect(p.x, greaterThanOrEqualTo(bay.left));
              expect(p.right, lessThanOrEqualTo(bay.right + 0.01));
              expect(p.shape.height, lessThan(ShelfMetrics.floor - 20));
              if (i > 0) {
                final prev = bay.books[i - 1];
                expect(p.x, greaterThanOrEqualTo(prev.x + prev.shape.width));
              }
            }
          }
        }
      }
    }
  });

  test('raflar dolunca yeni raf açılır, eski kitaplar yerinde kalır', () {
    int rowOf(List<ShelfRow> rows, String id) =>
        rows.indexWhere((r) => r.books.any((p) => p.book.id == id));

    expect(layoutShelves(const [], innerWidth: 355), hasLength(3));
    final books = _books(80);
    var previous = layoutShelves(const [], innerWidth: 355);
    for (var n = 1; n <= books.length; n++) {
      final rows = layoutShelves(books.sublist(0, n), innerWidth: 355);
      expect(rows.length, greaterThanOrEqualTo(previous.length));
      for (final b in books.sublist(0, n - 1)) {
        expect(rowOf(rows, b.id), rowOf(previous, b.id));
      }
      previous = rows;
    }
    expect(previous.length, greaterThan(3));
  });

  test('kalın kitap rafta da kalındır, boylar birbirinden farklıdır', () {
    Book book(String id, int pages) => Book(
      id: id,
      title: 'x',
      authors: const [],
      status: BookStatus.reading,
      addedAt: DateTime(2026),
      pageCount: pages,
    );
    expect(
      BookShape.of(book('a', 700)).width,
      greaterThan(BookShape.of(book('a', 120)).width + 10),
    );
    final heights = _books(20).map((b) => BookShape.of(b).height).toSet();
    expect(heights.length, greaterThan(8));
  });

  test('kapağın baskın rengi beyaz zemini değil canlı rengi seçer', () {
    final px = <int>[
      for (var i = 0; i < 60; i++) ...[255, 255, 255, 255],
      for (var i = 0; i < 40; i++) ...[180, 40, 40, 255],
    ];
    final c = dominantColor(ByteData.sublistView(Uint8List.fromList(px)))!;
    expect(c.r, greaterThan(c.g * 2));
  });
}
