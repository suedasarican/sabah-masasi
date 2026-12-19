import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme.dart';
import '../../../games/sudoku/sudoku.dart';
import '../../../games/sudoku/sudoku_board.dart';
import '../../../state/session_controller.dart';

/// Isınma: günün Sudoku'su.
class WarmupStage extends StatelessWidget {
  const WarmupStage({super.key, required this.puzzle});

  final SudokuPuzzle puzzle;

  @override
  Widget build(BuildContext context) {
    final controller = context.read<SessionController>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Günün Sudoku\'su · ${puzzle.difficulty.label}',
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
          puzzle: puzzle,
          onSolved: (elapsed) {
            controller
              ..sudokuSolved = true
              ..sudokuSeconds = elapsed.inSeconds;
          },
        ),
      ],
    );
  }
}
