import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import 'sudoku.dart';
import '../../widgets/app_art.dart';

/// Oynanabilir Sudoku. Hücreye dokunup alttaki tuş takımından rakam seçilir.
/// Kurallara aykırı rakamlar kırmızı gösterilir; bulmaca çözülünce
/// [onSolved] çağrılır.
class SudokuGame extends StatefulWidget {
  const SudokuGame({super.key, required this.puzzle, this.onSolved});

  final SudokuPuzzle puzzle;
  final void Function(Duration elapsed)? onSolved;

  @override
  State<SudokuGame> createState() => _SudokuGameState();
}

class _SudokuGameState extends State<SudokuGame> {
  late List<int> _board;
  int? _selected;
  bool _solved = false;
  final _stopwatch = Stopwatch();

  @override
  void initState() {
    super.initState();
    _board = List.of(widget.puzzle.puzzle);
    _stopwatch.start();
  }

  /// Tuş takımından rakam girişi. Aynı rakama tekrar basmak hücreyi temizler.
  void _input(int digit) {
    final i = _selected;
    if (i == null || _solved || widget.puzzle.isGiven(i)) return;
    _set(i, _board[i] == digit ? 0 : digit);
  }

  /// Seçili hücreye doğru rakamı yazar (silmez).
  void _hint() {
    final i = _selected;
    if (i == null || _solved || widget.puzzle.isGiven(i)) return;
    _set(i, widget.puzzle.solution[i]);
  }

  void _set(int i, int value) {
    setState(() => _board[i] = value);
    if (SudokuGenerator.isSolved(_board)) {
      _stopwatch.stop();
      setState(() => _solved = true);
      widget.onSolved?.call(_stopwatch.elapsed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final conflicts = SudokuGenerator.conflicts(_board);
    final selectedValue = _selected == null ? 0 : _board[_selected!];
    return Column(
      children: [
        AspectRatio(
          aspectRatio: 1,
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.paper,
              border: Border.all(color: AppColors.espresso, width: 2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: GridView.builder(
              physics: const NeverScrollableScrollPhysics(),
              padding: EdgeInsets.zero,
              itemCount: 81,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 9,
              ),
              itemBuilder: (context, i) {
                final r = i ~/ 9, c = i % 9;
                final value = _board[i];
                final given = widget.puzzle.isGiven(i);
                final isSelected = i == _selected;
                final related =
                    _selected != null &&
                    SudokuGenerator.peersOf(_selected!).contains(i);
                final sameValue = value != 0 && value == selectedValue;

                Color bg = AppColors.paper;
                if (related) bg = AppColors.cream;
                if (sameValue) bg = AppColors.sageLight;
                if (isSelected) bg = AppColors.latte;

                return GestureDetector(
                  key: Key('sudoku-cell-$i'),
                  onTap: () => setState(() => _selected = i),
                  child: Container(
                    decoration: BoxDecoration(
                      color: bg,
                      border: Border(
                        right: BorderSide(
                          color: AppColors.espresso.withValues(
                            alpha: c % 3 == 2 ? 0.9 : 0.15,
                          ),
                          width: c % 3 == 2 && c != 8 ? 1.5 : 0.5,
                        ),
                        bottom: BorderSide(
                          color: AppColors.espresso.withValues(
                            alpha: r % 3 == 2 ? 0.9 : 0.15,
                          ),
                          width: r % 3 == 2 && r != 8 ? 1.5 : 0.5,
                        ),
                      ),
                    ),
                    alignment: Alignment.center,
                    child: value == 0
                        ? null
                        : Text(
                            '$value',
                            style: TextStyle(
                              fontFamily: given
                                  ? AppFonts.serif
                                  : AppFonts.sans,
                              fontSize: 20,
                              fontWeight: given
                                  ? FontWeight.w700
                                  : FontWeight.w600,
                              color: conflicts.contains(i)
                                  ? AppColors.error
                                  : given
                                  ? AppColors.ink
                                  : AppColors.sageDark,
                            ),
                          ),
                  ),
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 14),
        if (_solved)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: ArtLine(
              art: AppArt.warmup,
              text: 'Tebrikler, zihnin ısındı!',
              style: TextStyle(
                fontFamily: AppFonts.serif,
                fontSize: 18,
                color: AppColors.sageDark,
                fontWeight: FontWeight.w700,
              ),
            ),
          )
        else ...[
          Row(
            children: [
              for (var d = 1; d <= 9; d++)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: _PadButton(
                      key: Key('sudoku-pad-$d'),
                      label: '$d',
                      onTap: () => _input(d),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TextButton.icon(
                onPressed: () {
                  final i = _selected;
                  if (i != null && !widget.puzzle.isGiven(i)) {
                    setState(() => _board[i] = 0);
                  }
                },
                icon: const Icon(Icons.backspace_outlined, size: 18),
                label: const Text('Sil'),
              ),
              const SizedBox(width: 12),
              TextButton.icon(
                onPressed: _hint,
                icon: const GlyphIcon(AppGlyph.hint, size: 18),
                label: const Text('İpucu'),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _PadButton extends StatelessWidget {
  const _PadButton({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.foam,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: SizedBox(
          height: 44,
          child: Center(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.espresso,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
