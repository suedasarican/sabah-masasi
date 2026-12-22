import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sabah_masasi/games/seating/seating.dart';
import 'package:sabah_masasi/games/seating/seating_board.dart';

void main() {
  final puzzle = SeatingGenerator(Random(4)).generate(size: 5);

  Future<List<Duration>> pump(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    final solved = <Duration>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: SeatingGame(puzzle: puzzle, onSolved: solved.add),
          ),
        ),
      ),
    );
    return solved;
  }

  Future<void> seat(WidgetTester tester, int guest, int seat) async {
    await tester.tap(find.byKey(Key('guest-$guest')));
    await tester.pump();
    await tester.tap(find.byKey(Key('seat-$seat')));
    await tester.pump();
  }

  testWidgets('doğru yerleşim bulmacayı bitirir', (tester) async {
    final solved = await pump(tester);
    for (var g = 0; g < puzzle.size; g++) {
      await seat(tester, g, puzzle.solution[g]);
    }
    expect(solved, hasLength(1));
    expect(find.text('Herkes yerini buldu, afiyet olsun! ☕'), findsOneWidget);
  });

  testWidgets(
    'yanlış yerleşimde uyarı çıkar, dolu sandalyeye dokunmak kaldırır',
    (tester) async {
      final solved = await pump(tester);
      // Herkesi bir kaydırarak yanlış oturt.
      for (var g = 0; g < puzzle.size; g++) {
        await seat(tester, g, (puzzle.solution[g] + 1) % puzzle.size);
      }
      expect(solved, isEmpty);
      expect(find.textContaining('bir yerde yanlışlık var'), findsOneWidget);
      expect(find.byIcon(Icons.close), findsWidgets);

      // Seçili misafir yokken dolu sandalyeye dokun: kalkar.
      final seatFinder = find.byKey(const Key('seat-0'));
      final before = find.descendant(of: seatFinder, matching: find.text('—'));
      expect(before, findsNothing);
      await tester.tap(seatFinder);
      await tester.pump();
      expect(
        find.descendant(of: seatFinder, matching: find.text('—')),
        findsOneWidget,
      );
    },
  );
}
