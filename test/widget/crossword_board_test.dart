import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sabah_masasi/content/crossword_words.dart';
import 'package:sabah_masasi/games/crossword/crossword.dart';
import 'package:sabah_masasi/games/crossword/crossword_board.dart';

void main() {
  final puzzle = CrosswordGenerator(Random(11)).generate(crosswordEntries);

  Future<List<Duration>> pump(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    final solved = <Duration>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: CrosswordGame(puzzle: puzzle, onSolved: solved.add),
          ),
        ),
      ),
    );
    return solved;
  }

  // İpucuna dokununca imleç kelimenin ilk boş hücresine gider; kesişmelerden
  // dolayı dolu olan hücreler atlanarak kalan harfler yazılır.
  final filled = <Object>{};
  Future<void> typeWord(WidgetTester tester, CrosswordWord w) async {
    await tester.tap(find.text('${w.number}. ${w.clue} (${w.length})'));
    await tester.pump();
    final cells = w.cells;
    final start = cells.indexWhere((c) => !filled.contains(c));
    if (start < 0) return;
    for (var i = start; i < cells.length; i++) {
      await tester.tap(find.byKey(Key('cw-key-${w.answer[i]}')));
      await tester.pump();
      filled.add(cells[i]);
    }
  }

  testWidgets('kelimeler klavyeyle yazılır, hepsi doğruysa bulmaca biter', (
    tester,
  ) async {
    filled.clear();
    final solved = await pump(tester);
    expect(find.byKey(const Key('cw-clue')), findsOneWidget);
    for (final w in puzzle.words) {
      await typeWord(tester, w);
    }
    expect(solved, hasLength(1));
    expect(find.text('Tebrikler, çengel tamam! ☕'), findsOneWidget);
  });

  testWidgets('yanlış harf bulmacayı bitirmez; sil ve ipucu çalışır', (
    tester,
  ) async {
    final solved = await pump(tester);
    final w = puzzle.words.first;
    final cell = find.byKey(Key('cw-cell-${w.row}-${w.col}'));
    await tester.tap(cell);
    await tester.pump();
    final wrong = w.answer[0] == 'Z' ? 'C' : 'Z';
    await tester.tap(find.byKey(Key('cw-key-$wrong')));
    await tester.pump();
    expect(
      find.descendant(of: cell, matching: find.text(wrong)),
      findsOneWidget,
    );

    // Sil: imleç sonraki hücreye geçmişti; boş hücrede sil geri gidip temizler.
    await tester.tap(find.byKey(const Key('cw-delete')));
    await tester.pump();
    expect(find.descendant(of: cell, matching: find.text(wrong)), findsNothing);

    await tester.tap(find.byKey(const Key('cw-hint')));
    await tester.pump();
    expect(
      find.descendant(of: cell, matching: find.text(w.answer[0])),
      findsOneWidget,
    );
    expect(solved, isEmpty);
  });

  testWidgets('ipucu harfi yazar ve sonraki hücreye geçer', (tester) async {
    await pump(tester);
    final w = puzzle.words.first;
    await tester.tap(find.text('${w.number}. ${w.clue} (${w.length})'));
    await tester.pump();
    await tester.tap(find.byKey(const Key('cw-hint')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('cw-hint')));
    await tester.pump();
    for (var i = 0; i < 2; i++) {
      final c = w.cells[i];
      expect(
        find.descendant(
          of: find.byKey(Key('cw-cell-${c.row}-${c.col}')),
          matching: find.text(w.answer[i]),
        ),
        findsOneWidget,
      );
    }
  });
}
