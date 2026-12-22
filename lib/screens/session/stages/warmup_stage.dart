import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../content/daily_menu.dart';
import '../../../core/theme.dart';
import '../../../games/crossword/crossword_board.dart';
import '../../../games/seating/seating_board.dart';
import '../../../games/sudoku/sudoku_board.dart';
import '../../../state/session_controller.dart';
import '../../../widgets/app_art.dart';

enum _WarmupTab { sudoku, crossword, seating }

/// Isınma: günün bulmacaları. Kullanıcı istediğini seçer; sekmeler arasında
/// geçince ilerleme kaybolmaz.
class WarmupStage extends StatefulWidget {
  const WarmupStage({super.key, required this.menu});

  final DailyMenu menu;

  @override
  State<WarmupStage> createState() => _WarmupStageState();
}

class _WarmupStageState extends State<WarmupStage> {
  _WarmupTab _tab = _WarmupTab.sudoku;

  @override
  Widget build(BuildContext context) {
    final controller = context.read<SessionController>();
    final sudoku = widget.menu.sudoku;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SegmentedButton<_WarmupTab>(
          segments: const [
            ButtonSegment(
              value: _WarmupTab.sudoku,
              icon: GlyphIcon(AppGlyph.sudoku),
              label: Text('Sudoku'),
            ),
            ButtonSegment(
              value: _WarmupTab.crossword,
              icon: GlyphIcon(AppGlyph.crossword),
              label: Text('Çengel'),
            ),
            ButtonSegment(
              value: _WarmupTab.seating,
              icon: GlyphIcon(AppGlyph.seating),
              label: Text('Masa'),
            ),
          ],
          selected: {_tab},
          onSelectionChanged: (s) => setState(() => _tab = s.first),
        ),
        const SizedBox(height: 14),
        Offstage(
          offstage: _tab != _WarmupTab.sudoku,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Günün Sudoku\'su · ${sudoku.difficulty.label}',
                style: const TextStyle(
                  color: AppColors.coffee,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Her satır, sütun ve 3x3 kutuda 1-9 rakamları birer kez olmalı. '
                'Acele yok; bitiremesen de olur.',
                style: TextStyle(color: AppColors.muted, fontSize: 13),
              ),
              const SizedBox(height: 14),
              SudokuGame(
                puzzle: sudoku,
                onSolved: (elapsed) => controller
                  ..sudokuSolved = true
                  ..sudokuSeconds = elapsed.inSeconds,
              ),
            ],
          ),
        ),
        Offstage(
          offstage: _tab != _WarmupTab.crossword,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Günün çengel bulmacası',
                style: TextStyle(
                  color: AppColors.coffee,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Bir hücreye dokun, harfleri alttaki klavyeden yaz. '
                'Aynı hücreye tekrar dokunursan yön değişir.',
                style: TextStyle(color: AppColors.muted, fontSize: 13),
              ),
              const SizedBox(height: 14),
              CrosswordGame(
                puzzle: widget.menu.crossword,
                onSolved: (_) => controller.crosswordSolved = true,
              ),
            ],
          ),
        ),
        Offstage(
          offstage: _tab != _WarmupTab.seating,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Masa düzeni',
                style: TextStyle(
                  color: AppColors.coffee,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Misafirleri ipuçlarına göre kahvaltı masasına oturt. '
                'Sandalyeler soldan sağa numaralı; tek bir doğru düzen var.',
                style: TextStyle(color: AppColors.muted, fontSize: 13),
              ),
              const SizedBox(height: 14),
              SeatingGame(
                puzzle: widget.menu.seating,
                onSolved: (_) => controller.seatingSolved = true,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
