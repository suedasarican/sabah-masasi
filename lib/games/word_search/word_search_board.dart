import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import 'word_search.dart';
import '../../widgets/app_art.dart';

/// Oynanabilir kelime avı. Kelimenin ilk harfine, sonra son harfine dokunarak
/// ya da parmağını harflerin üzerinde sürükleyerek kelime seçilir.
class WordSearchGame extends StatefulWidget {
  const WordSearchGame({super.key, required this.puzzle, this.onProgress});

  final WordSearchPuzzle puzzle;
  final void Function(int found, int total)? onProgress;

  @override
  State<WordSearchGame> createState() => _WordSearchGameState();
}

class _WordSearchGameState extends State<WordSearchGame> {
  final Set<String> _found = {};
  final Set<GridPos> _foundCells = {};

  /// İki dokunuşla seçimde ilk dokunulan harf.
  GridPos? _tapAnchor;

  /// Sürükleme sırasında başlangıç ve bitiş hücreleri.
  GridPos? _dragStart;
  GridPos? _dragEnd;

  WordSearchPuzzle get _p => widget.puzzle;

  Set<GridPos> get _preview {
    final start = _dragStart, end = _dragEnd;
    if (start != null && end != null && start != end) {
      return WordSearchPuzzle.lineBetween(start, end).toSet();
    }
    return {?_tapAnchor, ?start};
  }

  void _tryMatch(GridPos a, GridPos b) {
    final word = _p.match(a, b);
    if (word != null && !_found.contains(word.word)) {
      _found.add(word.word);
      _foundCells.addAll(word.cells);
      widget.onProgress?.call(_found.length, _p.words.length);
    }
  }

  GridPos? _posFromOffset(Offset local, double cell) {
    final r = (local.dy / cell).floor(), c = (local.dx / cell).floor();
    if (r < 0 || c < 0 || r >= _p.size || c >= _p.size) return null;
    return GridPos(r, c);
  }

  void _onEnd() {
    final start = _dragStart, end = _dragEnd;
    setState(() {
      if (start != null && end != null && start != end) {
        // Sürükleyerek seçim.
        _tryMatch(start, end);
        _tapAnchor = null;
      } else if (start != null) {
        // Dokunma: ilk dokunuş başlangıcı, ikincisi bitişi belirler.
        final anchor = _tapAnchor;
        if (anchor == null) {
          _tapAnchor = start;
        } else {
          _tryMatch(anchor, start);
          _tapAnchor = null;
        }
      }
      _dragStart = null;
      _dragEnd = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final preview = _preview;
    return Column(
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final side = constraints.maxWidth;
            final cell = side / _p.size;
            // Izgara, kaydırılabilir seans ekranının içinde durur. Dokunuş
            // ızgarada başlarsa hareketi hemen sahiplenen bir tanıyıcı
            // kullanılır; aksi hâlde dikey sürükleme sayfayı kaydırır ve
            // dikey kelimeler parmakla seçilemez.
            return RawGestureDetector(
              key: const Key('word-search-grid'),
              gestures: {
                _EagerPanRecognizer:
                    GestureRecognizerFactoryWithHandlers<_EagerPanRecognizer>(
                      _EagerPanRecognizer.new,
                      (r) => r
                        ..onStart = (d) {
                          final pos = _posFromOffset(d.localPosition, cell);
                          setState(() {
                            _dragStart = pos;
                            _dragEnd = pos;
                          });
                        }
                        ..onUpdate = (d) {
                          final pos = _posFromOffset(d.localPosition, cell);
                          if (pos != null && pos != _dragEnd) {
                            setState(() => _dragEnd = pos);
                          }
                        }
                        ..onEnd = (_) {
                          _onEnd();
                        }
                        ..onCancel = () => setState(() {
                          _dragStart = null;
                          _dragEnd = null;
                        }),
                    ),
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
                    decoration: _found.contains(w.word)
                        ? TextDecoration.lineThrough
                        : null,
                    color: _found.contains(w.word)
                        ? AppColors.muted
                        : AppColors.ink,
                  ),
                ),
                backgroundColor: _found.contains(w.word)
                    ? AppColors.sageLight
                    : AppColors.paper,
              ),
          ],
        ),
        if (_found.length == _p.words.length) ...[
          const SizedBox(height: 12),
          const ArtLine(
            art: AppArt.peak,
            text: 'Hepsini buldun!',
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

/// Dokunuşu beklemeden kabul eden sürükleme tanıyıcısı. Böylece ızgara
/// üzerindeki hareket, dıştaki kaydırma alanına kaptırılmaz.
class _EagerPanRecognizer extends PanGestureRecognizer {
  _EagerPanRecognizer();

  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    resolve(GestureDisposition.accepted);
  }
}
