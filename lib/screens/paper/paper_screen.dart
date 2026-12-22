import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../content/daily_menu.dart';
import '../../core/date_utils.dart';
import '../../core/theme.dart';
import '../../models/journal_entry.dart';
import '../../models/session.dart';
import '../../paper/paper_menu.dart';
import '../../state/auth_provider.dart';
import '../../state/routine_provider.dart';
import '../../widgets/app_art.dart';

/// "Kâğıda geç": günün menüsünü yazdırılabilir PDF olarak gösterir.
/// Sabahı tamamen ekransız geçirmek isteyen kullanıcı için.
class PaperScreen extends StatelessWidget {
  const PaperScreen({super.key, required this.length});

  final SessionLength length;

  static Future<PaperFonts> _loadFonts() async {
    Future<pw.Font> load(String file) async =>
        pw.Font.ttf(await rootBundle.load('assets/fonts/$file'));
    return PaperFonts(
      sans: await load('Nunito.ttf'),
      serif: await load('Lora.ttf'),
      serifItalic: await load('Lora-Italic.ttf'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final routine = context.read<RoutineProvider>();
    final menu = DailyMenu(routine.now, length);
    final name = context.read<AuthProvider>().user?.firstName;
    return Scaffold(
      appBar: AppBar(title: const Text('Kâğıda geç')),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            color: AppColors.sageLight,
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
            child: const Text(
              'Menüyü akşamdan yazdır, sabah telefonu hiç açmadan kalemle çöz. '
              'Bitince "Kâğıtta tamamladım"a dokun; serin devam etsin.',
              style: TextStyle(height: 1.4),
            ),
          ),
          Expanded(
            child: PdfPreview(
              build: (_) async =>
                  buildPaperMenu(menu, await _loadFonts(), name: name),
              canChangePageFormat: false,
              canChangeOrientation: false,
              canDebug: false,
              pdfFileName: 'sabah-masasi-${dayKey(menu.date)}.pdf',
              loadingWidget: const CircularProgressIndicator(),
              onError: (context, error) => const Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'PDF hazırlanamadı. Lütfen tekrar dene.',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  key: const Key('paper-done'),
                  icon: const Icon(Icons.check),
                  label: const Text('Kâğıtta tamamladım'),
                  onPressed: () => showPaperDoneSheet(context, menu),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Kâğıtta yapılan seansın kısa özetini alır ve seans olarak kaydeder.
Future<void> showPaperDoneSheet(BuildContext context, DailyMenu menu) async {
  final saved = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: AppColors.paper,
    builder: (_) => ChangeNotifierProvider.value(
      value: context.read<RoutineProvider>(),
      child: _PaperDoneSheet(menu: menu),
    ),
  );
  if (saved == true && context.mounted) {
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Kâğıttaki sabahın kaydedildi. Afiyet olsun!'),
      ),
    );
  }
}

class _PaperDoneSheet extends StatefulWidget {
  const _PaperDoneSheet({required this.menu});

  final DailyMenu menu;

  @override
  State<_PaperDoneSheet> createState() => _PaperDoneSheetState();
}

class _PaperDoneSheetState extends State<_PaperDoneSheet> {
  bool _sudoku = false;
  bool _crossword = false;
  bool _seating = false;
  double _words = 0;
  Mood? _mood;
  bool _saving = false;

  Future<void> _save() async {
    setState(() => _saving = true);
    final routine = context.read<RoutineProvider>();
    final now = routine.now;
    await routine.recordSession(
      SessionRecord(
        id: const Uuid().v4(),
        // Kâğıtta geçen süre ölçülemez; seçilen seans süresi kabul edilir.
        startedAt: now.subtract(Duration(minutes: widget.menu.length.minutes)),
        finishedAt: now,
        length: widget.menu.length,
        sudokuSolved: _sudoku,
        crosswordSolved: _crossword,
        seatingSolved: _seating,
        wordsFound: _words.round(),
        wordsTotal: widget.menu.wordSearch.words.length,
        moodScore: _mood?.score,
        onPaper: true,
      ),
    );
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.menu.wordSearch.words.length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Kâğıttaki sabahın nasıl geçti?',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            key: const Key('paper-sudoku'),
            contentPadding: EdgeInsets.zero,
            title: const Text('Sudoku\'yu bitirdim'),
            value: _sudoku,
            onChanged: (v) => setState(() => _sudoku = v),
          ),
          SwitchListTile(
            key: const Key('paper-crossword'),
            contentPadding: EdgeInsets.zero,
            title: const Text('Çengel bulmacayı bitirdim'),
            value: _crossword,
            onChanged: (v) => setState(() => _crossword = v),
          ),
          SwitchListTile(
            key: const Key('paper-seating'),
            contentPadding: EdgeInsets.zero,
            title: const Text('Masa düzenini çözdüm'),
            value: _seating,
            onChanged: (v) => setState(() => _seating = v),
          ),
          Text('Bulduğum kelime: ${_words.round()} / $total'),
          Slider(
            key: const Key('paper-words'),
            value: _words,
            max: total.toDouble(),
            divisions: total,
            label: '${_words.round()}',
            activeColor: AppColors.sageDark,
            onChanged: (v) => setState(() => _words = v),
          ),
          const SizedBox(height: 4),
          const Text('Ruh hâlin'),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final m in Mood.values)
                ChoiceChip(
                  avatar: ArtIcon(m.art, size: 24),
                  showCheckmark: false,
                  label: Text(m.label),
                  selected: _mood == m,
                  onSelected: (_) => setState(() => _mood = m),
                ),
            ],
          ),
          const SizedBox(height: 20),
          FilledButton(
            key: const Key('paper-save'),
            onPressed: _saving ? null : _save,
            child: const Text('Kaydet'),
          ),
        ],
      ),
    );
  }
}
