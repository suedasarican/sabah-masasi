import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sabah_masasi/core/theme.dart';
import 'package:sabah_masasi/data/cups.dart';
import 'package:sabah_masasi/widgets/cup_art.dart';

void main() {
  testWidgets('tüm fincanlar açık, kilitli, boş ve buharlı çizilir', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Wrap(
            children: [
              for (final c in CupStyle.values) ...[
                CupArt(style: c, size: 24),
                CupArt(style: c, size: 96, steam: true),
                CupArt(style: c, fill: 0),
                CupArt(style: c, locked: true),
              ],
            ],
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.byType(CupArt), findsNWidgets(CupStyle.values.length * 4));
    expect(find.bySemanticsLabel('Çini fincan, kilitli'), findsOneWidget);
  });

  test('ruh hâli tonu: iyi sabah daha koyu, seçilmemişse orta ton', () {
    double lum(Color c) => c.computeLuminance();
    expect(lum(coffeeForMood(5)), lessThan(lum(coffeeForMood(1))));
    expect(coffeeForMood(null), AppColors.coffee);
  });
}
