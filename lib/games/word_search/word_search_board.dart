import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import 'word_search.dart';

/// Oynanabilir kelime avı. Kelimenin ilk harfine, sonra son harfine dokunarak
/// ya da parmağını harflerin üzerinde sürükleyerek kelime seçilir.
class WordSearchGame extends StatefulWidget {
  const WordSearchGame({
    super.key,
    required this.puzzle,
    this.onProgress,
  });

  final WordSearchPuzzle puzzle;
  final void Function(int found, int total)? onProgress;

  @override
  State<WordSearchGame> createState() => _WordSearchGameState();
}

class _WordSearchGameState extends State<WordSearchGame> {
  final Set<String> _found = {};
  final Set<GridPos> _foundCells = {};
  GridPos? _anchor;
  GridPos? _dragEnd;
  final _gridKey = GlobalKey();

  WordSearchPuzzle get _p => widget.puzzle;

  List<GridPos> get _preview => _anchor == null || _dragEnd == null
      ? (_anchor == null ? const [] : [_anchor!])
      : WordSearchPuzzle.lineBetween(_anchor!, _dragEnd!);

  void _tryMatch(GridPos a, GridPos b) {
    final word = _p.match(a, b);
    if (word != null && !_found.contains(word.word)) {
      setState(() {
        _found.add(word.word);
        _foundCells.addAll(word.cells);
      });
      widget.onProgress?.call(_found.length, _p.words.length);
    }
  }

  void _onTap(GridPos pos) {
    if (_anchor == null) {
      setState(() => _anchor = pos);
      return;
    }
    _tryMatch(_anchor!, pos);
    setState(() {
      _anchor = null;
      _dragEnd = null;
    });
  }

  GridPos? _posFromOffset(Offset local, double cell) {
    final r = (local.dy / cell).floor(), c = (local.dx / cell).floor();
    if (r < 0 || c < 0 || r >= _p.size || c >= _p.size) return null;
    return GridPos(r, c);
  }

  @override
  Widget build(BuildContext context) {
    final preview = _preview.toSet();
    return Column(
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final side = constraints.maxWidth;
            final cell = side / _p.size;
            return GestureDetector(
              key: _gridKey,
              onTapUp: (d) {
                final pos = _posFromOffset(d.localPosition, cell);
                if (pos != null) _onTap(pos);
              },
              onPanStart: (d) {
                final pos = _posFromOffset(d.localPosition, cell);
                setState(() {
                  _anchor = pos;
                  _dragEnd = pos;
                });
              },
              onPanUpdate: (d) {
                final pos = _posFromOffset(d.localPosition, cell);
                if (pos != null && pos != _dragEnd) setState(() => _dragEnd = pos);
              },
              onPanEnd: (_) {
                if (_anchor != null && _dragEnd != null && _anchor != _dragEnd) {
                  _tryMatch(_anchor!, _dragEnd!);
                }
                setState(() {
                  _anchor = null;
                  _dragEnd = null;
                });
              },
              child: Container(
                width: side,
                height: side,
                decoration: BoxDecoration(
                  color: AppColors.paper,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.latte),
                ),
                child: Column(
                  children: [
                    for (var r = 0; r < _p.size; r++)
                      Expanded(
                        child: Row(
                          children: [
                            for (var c = 0; c < _p.size; c++)
                              Expanded(
                                child: _LetterCell(
                                  letter: _p.grid[r][c],
                                  found: _foundCells.contains(GridPos(r, c)),
                                  selected: preview.contains(GridPos(r, c)),
                                ),
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            for (final w in _p.words)
              Chip(
                label: Text(
                  w.word,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1,
                    decoration: _found.contains(w.word) ? TextDecoration.lineThrough : null,
                    color: _found.contains(w.word) ? AppColors.muted : AppColors.ink,
                  ),
                ),
                backgroundColor: _found.contains(w.word) ? AppColors.sageLight : AppColors.paper,
              ),
          ],
        ),
        if (_found.length == _p.words.length) ...[
          const SizedBox(height: 12),
          const Text(
            'Hepsini buldun! 🔥',
            style: TextStyle(
              fontFamily: AppFonts.serif,
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.sageDark,
            ),
          ),
        ],
      ],
    );
  }
}

class _LetterCell extends StatelessWidget {
  const _LetterCell({
    required this.letter,
    required this.found,
    required this.selected,
  });

  final String letter;
  final bool found;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      margin: const EdgeInsets.all(1.5),
      decoration: BoxDecoration(
        color: selected
            ? AppColors.latte
            : found
                ? AppColors.sageLight
                : Colors.transparent,
        borderRadius: BorderRadius.circular(6),
      ),
      alignment: Alignment.center,
      child: Text(
        letter,
        style: TextStyle(
          fontWeight: FontWeight.w700,
          fontSize: 17,
          color: found ? AppColors.sageDark : AppColors.ink,
        ),
      ),
    );
  }
}
