import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:sabah_masasi/content/daily_menu.dart';
import 'package:sabah_masasi/models/session.dart';
import 'package:sabah_masasi/paper/paper_menu.dart';

void main() {
  setUpAll(() => initializeDateFormatting('tr_TR'));

  PaperFonts fonts() {
    pw.Font load(String name) => pw.Font.ttf(
      File('assets/fonts/$name').readAsBytesSync().buffer.asByteData(),
    );
    return PaperFonts(
      sans: load('Nunito.ttf'),
      serif: load('Lora.ttf'),
      serifItalic: load('Lora-Italic.ttf'),
    );
  }

  test('kâğıt menüsü, uygulamadaki seansla aynı bulmacaları içerir', () {
    final a = DailyMenu(DateTime(2026, 12, 22, 7), SessionLength.medium);
    final b = DailyMenu(DateTime(2026, 12, 22, 21), SessionLength.medium);
    expect(a.sudoku.puzzle, b.sudoku.puzzle);
    expect(a.wordSearch.grid, b.wordSearch.grid);
    final other = DailyMenu(DateTime(2026, 12, 23), SessionLength.medium);
    expect(other.sudoku.puzzle, isNot(a.sudoku.puzzle));
  });

  for (final length in SessionLength.values) {
    test(
      '${length.minutes} dakikalık menü için 3 sayfalık PDF üretilir',
      () async {
        final bytes = await buildPaperMenu(
          DailyMenu(DateTime(2026, 12, 22), length),
          fonts(),
          name: 'Şule',
        );
        expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
        final text = String.fromCharCodes(bytes);
        expect(RegExp(r'/Type\s*/Page\b').allMatches(text).length, 3);
      },
    );
  }
}
