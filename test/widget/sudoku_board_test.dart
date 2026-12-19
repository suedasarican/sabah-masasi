import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sabah_masasi/games/sudoku/sudoku.dart';
import 'package:sabah_masasi/games/sudoku/sudoku_board.dart';

void main() {
  final puzzle = SudokuGenerator(Random(3)).generate(SudokuDifficulty.easy);
  final empty = List.generate(
    81,
    (i) => i,
  ).firstWhere((i) => !puzzle.isGiven(i));
  final answer = puzzle.solution[empty];

  Future<void> pump(
    WidgetTester tester, {
    void Function(Duration)? onSolved,
  }) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: SudokuGame(puzzle: puzzle, onSolved: onSolved),
          ),
        ),
      ),
    );
  }

  Finder cellText(int value) => find.descendant(
    of: find.byKey(Key('sudoku-cell-$empty')),
    matching: find.text('$value'),
  );

  testWidgets('ipucu doğru rakamı yazar; tekrar basmak silmez', (tester) async {
    await pump(tester);
    await tester.tap(find.byKey(Key('sudoku-cell-$empty')));
    await tester.pump();
    await tester.tap(find.text('İpucu'));
    await tester.pump();
    expect(cellText(answer), findsOneWidget);

    await tester.tap(find.text('İpucu'));
    await tester.pump();
    expect(cellText(answer), findsOneWidget);
  });

  testWidgets('aynı rakama iki kez basmak hücreyi temizler', (tester) async {
    await pump(tester);
    await tester.tap(find.byKey(Key('sudoku-cell-$empty')));
    await tester.pump();
    await tester.tap(find.byKey(Key('sudoku-pad-$answer')));
    await tester.pump();
    expect(cellText(answer), findsOneWidget);
    await tester.tap(find.byKey(Key('sudoku-pad-$answer')));
    await tester.pump();
    expect(cellText(answer), findsNothing);
  });

  testWidgets('verilen rakamlar değiştirilemez', (tester) async {
    await pump(tester);
    final given = List.generate(81, (i) => i).firstWhere(puzzle.isGiven);
    final value = puzzle.puzzle[given];
    final other = value % 9 + 1;
    await tester.tap(find.byKey(Key('sudoku-cell-$given')));
    await tester.pump();
    await tester.tap(find.byKey(Key('sudoku-pad-$other')));
    await tester.pump();
    expect(
      find.descendant(
        of: find.byKey(Key('sudoku-cell-$given')),
        matching: find.text('$value'),
      ),
      findsOneWidget,
    );
  });
}
