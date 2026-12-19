import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sabah_masasi/games/word_search/word_search.dart';
import 'package:sabah_masasi/games/word_search/word_search_board.dart';

/// Kelime avı, seans ekranında kaydırılabilir bir alanın içinde durur.
/// Dikey kelimeler parmakla seçilirken kaydırma hareketi seçimi
/// "çalmamalı".
void main() {
  // 5x5 ızgara: KAHVE yukarıdan aşağı (sütun 0), ÇAY soldan sağa (satır 0'ın sonu).
  final puzzle = WordSearchPuzzle(
    size: 5,
    grid: [
      ['K', 'B', 'Ç', 'A', 'Y'],
      ['A', 'M', 'N', 'P', 'R'],
      ['H', 'T', 'S', 'L', 'U'],
      ['V', 'D', 'O', 'F', 'Z'],
      ['E', 'G', 'İ', 'C', 'J'],
    ],
    words: const [
      PlacedWord(
        word: 'KAHVE',
        start: GridPos(0, 0),
        direction: WordDirection.down,
      ),
      PlacedWord(
        word: 'ÇAY',
        start: GridPos(0, 2),
        direction: WordDirection.right,
      ),
    ],
  );

  Future<(List<int>, Rect)> pump(WidgetTester tester) async {
    final progress = <int>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: Column(
              children: [
                SizedBox(
                  width: 300,
                  child: WordSearchGame(
                    puzzle: puzzle,
                    onProgress: (found, _) => progress.add(found),
                  ),
                ),
                const SizedBox(height: 2000),
              ],
            ),
          ),
        ),
      ),
    );
    final rect = tester.getRect(find.byKey(const Key('word-search-grid')));
    return (progress, rect);
  }

  Offset cellCenter(Rect grid, int row, int col) {
    final cell = grid.width / 5;
    return grid.topLeft + Offset(cell * (col + 0.5), cell * (row + 0.5));
  }

  testWidgets('kaydırılabilir alanda dikey sürükleme kelimeyi seçer', (
    tester,
  ) async {
    final (progress, grid) = await pump(tester);
    final gesture = await tester.startGesture(cellCenter(grid, 0, 0));
    for (var r = 1; r <= 4; r++) {
      await gesture.moveTo(cellCenter(grid, r, 0));
      await tester.pump();
    }
    await gesture.up();
    await tester.pump();

    expect(progress, [1]);
    // Sayfa kaymamış olmalı.
    expect(tester.getRect(find.byKey(const Key('word-search-grid'))), grid);
  });

  testWidgets('iki dokunuşla (ilk ve son harf) kelime seçilir', (tester) async {
    final (progress, grid) = await pump(tester);
    await tester.tapAt(cellCenter(grid, 0, 2));
    await tester.pump();
    await tester.tapAt(cellCenter(grid, 0, 4));
    await tester.pump();
    expect(progress, [1]);
  });

  testWidgets('yanlış seçim kelime saymaz', (tester) async {
    final (progress, grid) = await pump(tester);
    await tester.tapAt(cellCenter(grid, 1, 1));
    await tester.pump();
    await tester.tapAt(cellCenter(grid, 3, 3));
    await tester.pump();
    expect(progress, isEmpty);
  });
}
