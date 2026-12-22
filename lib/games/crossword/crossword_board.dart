import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../word_search/word_search.dart' show GridPos;
import 'crossword.dart';
import '../../widgets/app_art.dart';

/// Oynanabilir çengel bulmaca. Hücreye dokunulur, harf alttaki Türkçe
/// klavyeden girilir. Aynı hücreye tekrar dokunmak yönü değiştirir.
/// Doğru tamamlanan kelimeler yeşile döner.
///
/// [onWordFound] verilirse bulmaca ortak oynanır: [found] içindeki kelimeler
/// bulanın rengiyle dolu ve kilitli gelir, ipucu sayısı [hintsLeft] kadardır.
class CrosswordGame extends StatefulWidget {
  const CrosswordGame({
    super.key,
    required this.puzzle,
    this.onSolved,
    this.found = const {},
    this.onWordFound,
    this.hinted = const {},
    this.hintsLeft = 0,
    this.onHint,
  });

  final CrosswordPuzzle puzzle;
  final void Function(Duration elapsed)? onSolved;

  /// Kelimenin `puzzle.words` içindeki sırası → bulan kişi.
  final Map<int, WordFinder> found;

  /// Kullanıcı bir kelimeyi tamamlayınca çağrılır. Kaydedilemezse false
  /// döndürür; kullanıcı son harfi yeniden yazarak tekrar deneyebilir.
  final Future<bool> Function(int word)? onWordFound;

  /// Ortak bulmacada ipucuyla açılmış hücreler; harfleri silinemez.
  final Set<GridPos> hinted;
  final int hintsLeft;
  final void Function(GridPos cell)? onHint;

  @override
  State<CrosswordGame> createState() => _CrosswordGameState();
}

/// Ortak bulmacada bir kelimeyi bulan kişi.
typedef WordFinder = ({String name, Color color});

/// Türkçe Q klavye düzeni (Q, W, X yok).
const _keyRows = [
  ['E', 'R', 'T', 'Y', 'U', 'I', 'O', 'P', 'Ğ', 'Ü'],
  ['A', 'S', 'D', 'F', 'G', 'H', 'J', 'K', 'L', 'Ş', 'İ'],
  ['Z', 'C', 'V', 'B', 'N', 'M', 'Ö', 'Ç'],
];

class _CrosswordGameState extends State<CrosswordGame> {
  final Map<GridPos, String> _letters = {};
  late GridPos _selected;
  bool _across = true;
  bool _solvedAlone = false;
  final _reported = <int>{};
  final _stopwatch = Stopwatch()..start();

  CrosswordPuzzle get _p => widget.puzzle;
  bool get _shared => widget.onWordFound != null;
  bool get _solved =>
      _shared ? widget.found.length >= _p.words.length : _solvedAlone;

  /// Bulunmuş kelimelerin hücreleri ve bulanın rengi.
  Map<GridPos, Color> get _locked => {
    for (final e in widget.found.entries)
      if (e.key < _p.words.length)
        for (final c in _p.words[e.key].cells) c: e.value.color,
  };

  String? _letterAt(GridPos p, Map<GridPos, Color> locked) =>
      _isFixed(p, locked) ? _p.solution[p] : _letters[p];

  bool _isFixed(GridPos p, Map<GridPos, Color> locked) =>
      locked.containsKey(p) || widget.hinted.contains(p);

  @override
  void initState() {
    super.initState();
    final first = _p.words.first;
    _selected = GridPos(first.row, first.col);
    _across = first.across;
  }

  /// Başkasının bulduğu bir kelime ya da ipucu, yarım kelimeyi tamamlayabilir.
  @override
  void didUpdateWidget(CrosswordGame oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_shared) _reportFound();
  }

  CrosswordWord? get _word =>
      _p.wordAt(_selected, across: _across) ??
      _p.wordAt(_selected, across: !_across);

  bool _isCorrect(CrosswordWord w, Map<GridPos, Color> locked) =>
      w.cells.every((c) => _letterAt(c, locked) == _p.solution[c]);

  void _select(GridPos pos) {
    setState(() {
      if (pos == _selected) {
        if (_p.wordAt(pos, across: !_across) != null) _across = !_across;
      } else {
        _selected = pos;
        if (_p.wordAt(pos, across: _across) == null) _across = !_across;
      }
    });
  }

  void _selectWord(CrosswordWord w) {
    final locked = _locked;
    setState(() {
      _across = w.across;
      _selected = w.cells.firstWhere(
        (c) => _letterAt(c, locked) == null,
        orElse: () => w.cells.first,
      );
    });
  }

  void _type(String letter) {
    if (_solved) return;
    final word = _word;
    final locked = _locked;
    setState(() {
      if (!_isFixed(_selected, locked)) _letters[_selected] = letter;
      if (word != null) {
        _across = word.across;
        final i = word.cells.indexOf(_selected);
        if (i < word.length - 1) _selected = word.cells[i + 1];
      }
    });
    if (_shared) {
      _reportFound();
    } else {
      _checkSolved();
    }
  }

  Future<void> _reportFound() async {
    final locked = _locked;
    for (final (i, w) in _p.words.indexed) {
      if (widget.found.containsKey(i) || !_isCorrect(w, locked)) continue;
      if (!_reported.add(i)) continue;
      if (!await widget.onWordFound!(i)) _reported.remove(i);
      if (!mounted) return;
    }
  }

  void _delete() {
    if (_solved) return;
    final word = _word;
    final locked = _locked;
    setState(() {
      if ((_isFixed(_selected, locked) || _letters.remove(_selected) == null) &&
          word != null) {
        final i = word.cells.indexOf(_selected);
        if (i > 0) {
          _selected = word.cells[i - 1];
          _letters.remove(_selected);
        }
      }
    });
  }

  /// Seçili hücrenin doğru harfini yazar ve harf girişi gibi bir sonraki
  /// hücreye geçer.
  void _hint() {
    if (_solved) return;
    if (_shared) widget.onHint?.call(_selected);
    _type(_p.solution[_selected]!);
  }

  void _checkSolved() {
    if (!_solved && _p.isSolvedBy(_letters)) {
      _stopwatch.stop();
      setState(() => _solvedAlone = true);
      widget.onSolved?.call(_stopwatch.elapsed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final word = _word;
    final locked = _locked;
    final active = word?.cells.toSet() ?? const {};
    final correct = {
      for (final w in _p.words)
        if (_isCorrect(w, locked)) ...w.cells,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final cell = (constraints.maxWidth / _p.cols).clamp(0.0, 44.0);
            return Center(
              child: SizedBox(
                width: cell * _p.cols,
                height: cell * _p.rows,
                child: Column(
                  children: [
                    for (var r = 0; r < _p.rows; r++)
                      Row(
                        children: [
                          for (var c = 0; c < _p.cols; c++)
                            _cell(GridPos(r, c), cell, active, correct, locked),
                        ],
                      ),
                  ],
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 12),
        if (_solved)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: ArtLine(
              art: AppArt.warmup,
              text: 'Tebrikler, çengel tamam!',
              style: TextStyle(
                fontFamily: AppFonts.serif,
                fontSize: 18,
                color: AppColors.sageDark,
                fontWeight: FontWeight.w700,
              ),
            ),
          )
        else ...[
          if (word != null)
            Container(
              key: const Key('cw-clue'),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.foam,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '${word.number} ${word.across ? 'Soldan sağa' : 'Yukarıdan aşağı'} · ${word.clue}',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          const SizedBox(height: 10),
          for (final row in _keyRows)
            Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (final k in row)
                    Flexible(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 1.5),
                        child: _Key(
                          key: Key('cw-key-$k'),
                          label: k,
                          onTap: () => _type(k),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TextButton.icon(
                key: const Key('cw-delete'),
                onPressed: _delete,
                icon: const Icon(Icons.backspace_outlined, size: 18),
                label: const Text('Sil'),
              ),
              const SizedBox(width: 12),
              TextButton.icon(
                key: const Key('cw-hint'),
                onPressed:
                    _shared &&
                        (widget.hintsLeft <= 0 || _isFixed(_selected, locked))
                    ? null
                    : _hint,
                icon: const GlyphIcon(AppGlyph.hint, size: 18),
                label: Text(_shared ? 'İpucu (${widget.hintsLeft})' : 'İpucu'),
              ),
            ],
          ),
        ],
        const SizedBox(height: 8),
        _clueList('Soldan sağa', _p.across, correct),
        const SizedBox(height: 8),
        _clueList('Yukarıdan aşağı', _p.down, correct),
      ],
    );
  }

  Widget _cell(
    GridPos pos,
    double size,
    Set<GridPos> active,
    Set<GridPos> correct,
    Map<GridPos, Color> locked,
  ) {
    if (!_p.isCell(pos)) return SizedBox(width: size, height: size);
    final number = _p.numberAt(pos);
    final letter = _letterAt(pos, locked);
    Color bg = AppColors.paper;
    if (correct.contains(pos)) bg = locked[pos] ?? AppColors.sageLight;
    if (active.contains(pos)) bg = AppColors.foam;
    if (pos == _selected) bg = AppColors.latte;
    return GestureDetector(
      key: Key('cw-cell-${pos.row}-${pos.col}'),
      onTap: () => _select(pos),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: bg,
          border: Border.all(color: AppColors.espresso, width: 0.8),
        ),
        child: Stack(
          children: [
            if (number != null)
              Positioned(
                left: 2,
                top: 1,
                child: Text(
                  '$number',
                  style: TextStyle(
                    fontSize: size * 0.24,
                    color: AppColors.coffee,
                  ),
                ),
              ),
            Center(
              child: Text(
                letter ?? '',
                style: TextStyle(
                  fontSize: size * 0.48,
                  fontWeight: FontWeight.w700,
                  color: correct.contains(pos) && !locked.containsKey(pos)
                      ? AppColors.sageDark
                      : AppColors.ink,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _finderOf(CrosswordWord w) {
    final finder = widget.found[_p.words.indexOf(w)];
    return finder == null ? '' : ' · ${finder.name}';
  }

  Widget _clueList(
    String title,
    List<CrosswordWord> words,
    Set<GridPos> correct,
  ) {
    if (words.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            color: AppColors.coffee,
          ),
        ),
        const SizedBox(height: 4),
        for (final w in words)
          InkWell(
            onTap: _solved ? null : () => _selectWord(w),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Text(
                '${w.number}. ${w.clue} (${w.length})${_finderOf(w)}',
                style: TextStyle(
                  color: w.cells.every(correct.contains)
                      ? AppColors.muted
                      : AppColors.ink,
                  decoration: w.cells.every(correct.contains)
                      ? TextDecoration.lineThrough
                      : null,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _Key extends StatelessWidget {
  const _Key({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.foam,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: SizedBox(
          height: 42,
          width: 34,
          child: Center(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 16,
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
