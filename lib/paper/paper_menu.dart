import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../content/daily_menu.dart';
import '../games/crossword/crossword.dart';
import '../games/word_search/word_search.dart' show GridPos;
import '../models/session.dart';

/// PDF'te kullanılan yazı tipleri. Türkçe harfler (ç, ğ, ı, İ, ö, ş, ü) için
/// uygulamaya gömülü yazı tipleri kullanılır; PDF'in varsayılan yazı tipi
/// bu harfleri içermez.
class PaperFonts {
  const PaperFonts({
    required this.sans,
    required this.serif,
    required this.serifItalic,
  });

  final pw.Font sans;
  final pw.Font serif;
  final pw.Font serifItalic;
}

// Uygulamanın paleti (PDF renkleri).
const _espresso = PdfColor.fromInt(0xFF4A3426);
const _coffee = PdfColor.fromInt(0xFF7B5B45);
const _latte = PdfColor.fromInt(0xFFD9C3A5);
const _muted = PdfColor.fromInt(0xFF8A7B6E);
const _ink = PdfColor.fromInt(0xFF2E241D);

/// "Kâğıda geç" modu: günün menüsünü yazdırılabilir bir PDF'e çevirir.
///
/// Sabahı ekransız geçirmek isteyen kullanıcı menüyü akşamdan yazdırır,
/// sabah kalem ve kâğıtla çözer, bitince uygulamada "Kâğıtta tamamladım" der.
/// 1. sayfa: Isınma (Sudoku) ve Odaklanma; 2. sayfa: Zirve (kelime avı) ve
/// Soğuma (yazma sayfası); 3. sayfa: cevaplar.
Future<Uint8List> buildPaperMenu(
  DailyMenu menu,
  PaperFonts fonts, {
  String? name,
}) {
  final theme = pw.ThemeData.withFont(
    base: fonts.sans,
    bold: fonts.serif,
    italic: fonts.serifItalic,
  );
  final doc = pw.Document(
    title:
        'Sabah Masası · ${DateFormat('d MMMM y', 'tr_TR').format(menu.date)}',
    author: 'Sabah Masası',
    theme: theme,
  );
  final date = DateFormat('d MMMM y, EEEE', 'tr_TR').format(menu.date);
  final minutes = menu.length.stageMinutes;

  pw.Widget header(String subtitle) => pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.end,
        children: [
          pw.Text(
            'Sabah Masası',
            style: pw.TextStyle(
              font: fonts.serif,
              fontSize: 22,
              color: _espresso,
            ),
          ),
          pw.Spacer(),
          pw.Text(date, style: const pw.TextStyle(fontSize: 10, color: _muted)),
        ],
      ),
      pw.SizedBox(height: 2),
      pw.Text(
        '${name == null || name.isEmpty ? '' : '$name · '}$subtitle',
        style: const pw.TextStyle(fontSize: 10, color: _muted),
      ),
      pw.Divider(color: _latte, thickness: 1, height: 14),
    ],
  );

  pw.Widget stageTitle(SessionStage stage, String detail) => pw.Padding(
    padding: const pw.EdgeInsets.only(top: 6, bottom: 6),
    child: pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.end,
      children: [
        pw.Text(
          stage.title,
          style: pw.TextStyle(
            font: fonts.serif,
            fontSize: 16,
            color: _espresso,
          ),
        ),
        pw.SizedBox(width: 8),
        pw.Text(
          detail,
          style: const pw.TextStyle(fontSize: 10, color: _coffee),
        ),
        pw.Spacer(),
        pw.Text(
          '${minutes[stage]} dk',
          style: const pw.TextStyle(fontSize: 10, color: _muted),
        ),
      ],
    ),
  );

  pw.Widget writingLines(int count, {double gap = 22}) => pw.Column(
    children: [
      for (var i = 0; i < count; i++)
        pw.Container(
          height: gap,
          decoration: const pw.BoxDecoration(
            border: pw.Border(bottom: pw.BorderSide(color: _latte, width: 0.7)),
          ),
        ),
    ],
  );

  pw.Widget checkbox(String hint) => pw.Padding(
    padding: const pw.EdgeInsets.only(top: 10),
    child: pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.end,
      children: [
        pw.Container(
          width: 11,
          height: 11,
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: _espresso, width: 0.8),
          ),
        ),
        pw.SizedBox(width: 8),
        pw.Expanded(
          child: pw.Container(
            height: 16,
            alignment: pw.Alignment.bottomLeft,
            decoration: const pw.BoxDecoration(
              border: pw.Border(
                bottom: pw.BorderSide(color: _latte, width: 0.7),
              ),
            ),
            child: pw.Text(
              hint,
              style: const pw.TextStyle(fontSize: 8, color: _latte),
            ),
          ),
        ),
      ],
    ),
  );

  // 1. sayfa: Isınma + Odaklanma
  doc.addPage(
    pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.fromLTRB(40, 36, 40, 36),
      build: (_) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          header(
            '${menu.length.minutes} dakikalık sabah · ${menu.length.label}',
          ),
          pw.Text(
            'Telefonunu başka odada bırak, bir fincan hazırla. Kalemin yeter.',
            style: pw.TextStyle(
              font: fonts.serifItalic,
              fontSize: 11,
              color: _coffee,
            ),
          ),
          pw.SizedBox(height: 8),
          stageTitle(
            SessionStage.warmup,
            'Günün Sudoku\'su · ${menu.sudoku.difficulty.label}',
          ),
          pw.Center(child: _sudokuGrid(menu.sudoku.puzzle, fonts, cell: 30)),
          pw.SizedBox(height: 4),
          pw.Center(
            child: pw.Text(
              'Her satır, sütun ve 3x3 kutuda 1-9 rakamları birer kez olmalı.',
              style: const pw.TextStyle(fontSize: 9, color: _muted),
            ),
          ),
          pw.SizedBox(height: 10),
          stageTitle(SessionStage.focus, 'Günün sorusu ve günün 3 işi'),
          pw.Text(
            menu.content.question,
            style: pw.TextStyle(
              font: fonts.serifItalic,
              fontSize: 13,
              color: _ink,
            ),
          ),
          writingLines(2),
          pw.SizedBox(height: 8),
          pw.Text(
            'Günün 3 işi',
            style: pw.TextStyle(
              font: fonts.serif,
              fontSize: 12,
              color: _espresso,
            ),
          ),
          checkbox('En önemli iş'),
          checkbox('İkinci iş'),
          checkbox('Üçüncü iş'),
        ],
      ),
    ),
  );

  // Isınmanın ikinci bulmacası: çengel
  final cw = menu.crossword;
  final seating = menu.seating;
  pw.Widget clues(String title, List<CrosswordWord> words) => pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      pw.Text(
        title,
        style: pw.TextStyle(font: fonts.serif, fontSize: 12, color: _espresso),
      ),
      pw.SizedBox(height: 4),
      for (final w in words)
        pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 3),
          child: pw.Text(
            '${w.number}. ${w.clue} (${w.length})',
            style: const pw.TextStyle(fontSize: 10),
          ),
        ),
    ],
  );
  doc.addPage(
    pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.fromLTRB(40, 36, 40, 36),
      build: (_) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          header('Isınma · ek bulmacalar (isteğe bağlı)'),
          stageTitle(SessionStage.warmup, 'Günün çengel bulmacası'),
          pw.SizedBox(height: 6),
          pw.Center(child: _crosswordGrid(cw, fonts, cell: 28)),
          pw.SizedBox(height: 16),
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(child: clues('Soldan sağa', cw.across)),
              pw.SizedBox(width: 16),
              pw.Expanded(child: clues('Yukarıdan aşağı', cw.down)),
            ],
          ),
          pw.SizedBox(height: 14),
          pw.Text(
            'Masa düzeni',
            style: pw.TextStyle(
              font: fonts.serif,
              fontSize: 14,
              color: _espresso,
            ),
          ),
          pw.SizedBox(height: 2),
          pw.Text(
            'Misafirleri ipuçlarına göre soldan sağa numaralı sandalyelere yaz. Tek bir doğru düzen var.',
            style: const pw.TextStyle(fontSize: 9, color: _muted),
          ),
          pw.SizedBox(height: 8),
          pw.Row(
            children: [
              for (var i = 0; i < seating.size; i++)
                pw.Expanded(
                  child: pw.Container(
                    height: 34,
                    margin: const pw.EdgeInsets.symmetric(horizontal: 3),
                    alignment: pw.Alignment.topLeft,
                    padding: const pw.EdgeInsets.all(3),
                    decoration: pw.BoxDecoration(
                      border: pw.Border.all(color: _espresso, width: 0.7),
                      borderRadius: const pw.BorderRadius.all(
                        pw.Radius.circular(4),
                      ),
                    ),
                    child: pw.Text(
                      '${i + 1}',
                      style: const pw.TextStyle(fontSize: 8, color: _muted),
                    ),
                  ),
                ),
            ],
          ),
          pw.SizedBox(height: 6),
          pw.Text(
            'Misafirler: ${seating.names.join(', ')}',
            style: const pw.TextStyle(fontSize: 10),
          ),
          pw.SizedBox(height: 4),
          for (final c in seating.clues)
            pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 2),
              child: pw.Text(
                '• ${c.text(seating.names)}',
                style: const pw.TextStyle(fontSize: 10),
              ),
            ),
        ],
      ),
    ),
  );

  // 2. sayfa: Zirve + Soğuma
  final ws = menu.wordSearch;
  doc.addPage(
    pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.fromLTRB(40, 36, 40, 36),
      build: (_) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          header('Zirve ve Soğuma'),
          stageTitle(SessionStage.peak, 'Kelime avı: ${menu.themeName}'),
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              _letterGrid(ws.grid, fonts, cell: 24),
              pw.SizedBox(width: 18),
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'Bulunacak kelimeler',
                      style: pw.TextStyle(
                        font: fonts.serif,
                        fontSize: 11,
                        color: _espresso,
                      ),
                    ),
                    pw.SizedBox(height: 6),
                    for (final w in ws.words)
                      pw.Padding(
                        padding: const pw.EdgeInsets.only(bottom: 4),
                        child: pw.Row(
                          children: [
                            pw.Container(
                              width: 8,
                              height: 8,
                              decoration: pw.BoxDecoration(
                                border: pw.Border.all(
                                  color: _coffee,
                                  width: 0.7,
                                ),
                              ),
                            ),
                            pw.SizedBox(width: 6),
                            pw.Text(
                              w.word,
                              style: pw.TextStyle(
                                font: fonts.serif,
                                fontSize: 11,
                                letterSpacing: 1,
                              ),
                            ),
                          ],
                        ),
                      ),
                    pw.SizedBox(height: 10),
                    pw.Text(
                      'Okuma bloğu: kitabını aç, bitince kaldığın sayfayı yaz.',
                      style: const pw.TextStyle(fontSize: 9, color: _muted),
                    ),
                    pw.SizedBox(height: 6),
                    pw.Text(
                      'Kitap: ________________',
                      style: const pw.TextStyle(fontSize: 10),
                    ),
                    pw.SizedBox(height: 6),
                    pw.Text(
                      'Kaldığım sayfa: ______',
                      style: const pw.TextStyle(fontSize: 10),
                    ),
                  ],
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 12),
          stageTitle(SessionStage.cooldown, 'Serbest yazım ve ruh hâli'),
          pw.Row(
            children: [
              pw.Text(
                'Bu sabah nasıl hissediyorum?  ',
                style: const pw.TextStyle(fontSize: 10),
              ),
              for (final label in const [
                'Yorgun',
                'Durgun',
                'İdare eder',
                'İyi',
                'Harika',
              ])
                pw.Padding(
                  padding: const pw.EdgeInsets.only(right: 10),
                  child: pw.Row(
                    children: [
                      pw.Container(
                        width: 9,
                        height: 9,
                        decoration: pw.BoxDecoration(
                          shape: pw.BoxShape.circle,
                          border: pw.Border.all(color: _espresso, width: 0.7),
                        ),
                      ),
                      pw.SizedBox(width: 3),
                      pw.Text(label, style: const pw.TextStyle(fontSize: 9)),
                    ],
                  ),
                ),
            ],
          ),
          pw.SizedBox(height: 8),
          pw.Text(
            menu.content.writingPrompt,
            style: pw.TextStyle(
              font: fonts.serifItalic,
              fontSize: 12,
              color: _ink,
            ),
          ),
          pw.Expanded(
            child: pw.LayoutBuilder(
              builder: (_, c) =>
                  writingLines(((c?.maxHeight ?? 200) / 22).floor()),
            ),
          ),
          pw.SizedBox(height: 6),
          pw.Text(
            'Bitince uygulamada "Kâğıtta tamamladım"a dokun; serin devam etsin.',
            style: const pw.TextStyle(fontSize: 9, color: _muted),
          ),
        ],
      ),
    ),
  );

  // 3. sayfa: cevaplar (merak edene; katlayıp arkaya koymak için)
  final answerCells = {for (final w in ws.words) ...w.cells};
  doc.addPage(
    pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.fromLTRB(40, 36, 40, 36),
      build: (_) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          header('Cevaplar · önce kendin dene'),
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'Sudoku',
                    style: pw.TextStyle(
                      font: fonts.serif,
                      fontSize: 12,
                      color: _espresso,
                    ),
                  ),
                  pw.SizedBox(height: 6),
                  _sudokuGrid(
                    menu.sudoku.solution,
                    fonts,
                    cell: 18,
                    givens: menu.sudoku.puzzle,
                  ),
                ],
              ),
              pw.SizedBox(width: 24),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'Kelime avı',
                    style: pw.TextStyle(
                      font: fonts.serif,
                      fontSize: 12,
                      color: _espresso,
                    ),
                  ),
                  pw.SizedBox(height: 6),
                  _letterGrid(
                    ws.grid,
                    fonts,
                    cell: 17,
                    highlight: (r, c) =>
                        answerCells.any((p) => p.row == r && p.col == c),
                  ),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 18),
          pw.Text(
            'Çengel bulmaca',
            style: pw.TextStyle(
              font: fonts.serif,
              fontSize: 12,
              color: _espresso,
            ),
          ),
          pw.SizedBox(height: 6),
          _crosswordGrid(cw, fonts, cell: 20, showAnswers: true),
          pw.SizedBox(height: 14),
          pw.Text(
            'Masa düzeni',
            style: pw.TextStyle(
              font: fonts.serif,
              fontSize: 12,
              color: _espresso,
            ),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            [
              for (var seat = 0; seat < seating.size; seat++)
                '${seat + 1}. ${seating.names[seating.solution.indexOf(seat)]}',
            ].join('   '),
            style: const pw.TextStyle(fontSize: 10),
          ),
        ],
      ),
    ),
  );

  return doc.save();
}

/// Çengel ızgarası: harf hücreleri çerçeveli, başlangıçlarda numara.
pw.Widget _crosswordGrid(
  CrosswordPuzzle p,
  PaperFonts fonts, {
  required double cell,
  bool showAnswers = false,
}) {
  return pw.Column(
    mainAxisSize: pw.MainAxisSize.min,
    children: [
      for (var r = 0; r < p.rows; r++)
        pw.Row(
          mainAxisSize: pw.MainAxisSize.min,
          children: [
            for (var c = 0; c < p.cols; c++)
              () {
                final pos = GridPos(r, c);
                if (!p.isCell(pos)) {
                  return pw.SizedBox(width: cell, height: cell);
                }
                final number = p.numberAt(pos);
                return pw.Container(
                  width: cell,
                  height: cell,
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: _espresso, width: 0.8),
                  ),
                  child: pw.Stack(
                    children: [
                      if (number != null)
                        pw.Positioned(
                          left: 2,
                          top: 1,
                          child: pw.Text(
                            '$number',
                            style: pw.TextStyle(
                              fontSize: cell * 0.24,
                              color: _coffee,
                            ),
                          ),
                        ),
                      if (showAnswers)
                        pw.Center(
                          child: pw.Text(
                            p.solution[pos]!,
                            style: pw.TextStyle(
                              font: fonts.serif,
                              fontSize: cell * 0.5,
                              color: _ink,
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              }(),
          ],
        ),
    ],
  );
}

/// 9x9 Sudoku ızgarası. [givens] verilirse oradaki rakamlar koyu, diğerleri
/// açık renkte yazılır (cevap sayfası için).
pw.Widget _sudokuGrid(
  List<int> values,
  PaperFonts fonts, {
  required double cell,
  List<int>? givens,
}) {
  pw.BorderSide side(int i) =>
      pw.BorderSide(color: _espresso, width: i % 3 == 2 && i != 8 ? 1.4 : 0.35);
  return pw.Container(
    decoration: pw.BoxDecoration(
      border: pw.Border.all(color: _espresso, width: 1.6),
    ),
    child: pw.Column(
      mainAxisSize: pw.MainAxisSize.min,
      children: [
        for (var r = 0; r < 9; r++)
          pw.Row(
            mainAxisSize: pw.MainAxisSize.min,
            children: [
              for (var c = 0; c < 9; c++)
                pw.Container(
                  width: cell,
                  height: cell,
                  alignment: pw.Alignment.center,
                  decoration: pw.BoxDecoration(
                    border: pw.Border(
                      right: c == 8 ? pw.BorderSide.none : side(c),
                      bottom: r == 8 ? pw.BorderSide.none : side(r),
                    ),
                  ),
                  child: values[r * 9 + c] == 0
                      ? null
                      : pw.Text(
                          '${values[r * 9 + c]}',
                          style: pw.TextStyle(
                            font: fonts.serif,
                            fontSize: cell * 0.55,
                            color: givens == null || givens[r * 9 + c] != 0
                                ? _ink
                                : _coffee,
                          ),
                        ),
                ),
            ],
          ),
      ],
    ),
  );
}

pw.Widget _letterGrid(
  List<List<String>> grid,
  PaperFonts fonts, {
  required double cell,
  bool Function(int row, int col)? highlight,
}) {
  return pw.Container(
    padding: const pw.EdgeInsets.all(4),
    decoration: pw.BoxDecoration(
      border: pw.Border.all(color: _latte, width: 1),
      borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
    ),
    child: pw.Column(
      mainAxisSize: pw.MainAxisSize.min,
      children: [
        for (var r = 0; r < grid.length; r++)
          pw.Row(
            mainAxisSize: pw.MainAxisSize.min,
            children: [
              for (var c = 0; c < grid[r].length; c++)
                pw.Container(
                  width: cell,
                  height: cell,
                  alignment: pw.Alignment.center,
                  color: highlight != null && highlight(r, c) ? _latte : null,
                  child: pw.Text(
                    grid[r][c],
                    style: pw.TextStyle(
                      font: fonts.serif,
                      fontSize: cell * 0.52,
                      color: _ink,
                    ),
                  ),
                ),
            ],
          ),
      ],
    ),
  );
}
