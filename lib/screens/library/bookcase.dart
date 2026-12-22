import 'dart:math' as math;

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../models/book.dart';
import 'bookcase_painters.dart';
import 'cover_color.dart';
import 'shelf_layout.dart';

/// Kitaplıkta kendi raflarında duran, etiketli bölüm.
class ShelfSection {
  const ShelfSection(this.label, this.books);

  final String label;

  /// Raf sırasıyla kitaplar.
  final List<Book> books;
}

/// Kitapların raflarda sırt sırta durduğu ahşap kitaplık.
///
/// Bir kitaba dokununca kitap raftan öne çekilir, ön kapağı ve kısa bilgi
/// kartı görünür; "İncele" ya da kapağa dokunmak [onOpen]'ı çağırır.
class Bookcase extends StatefulWidget {
  const Bookcase({
    super.key,
    this.books = const [],
    this.sections = const [],
    required this.onOpen,
    this.arrivingId,
    this.onArrived,
    this.emptyTitle = '',
    this.emptyMessage = '',
  });

  /// Raf sırasıyla kitaplar (ilk kitap sol üstte).
  final List<Book> books;

  /// Verilirse [books] yerine bölümler alt alta dizilir; her bölüm yeni
  /// raftan başlar.
  final List<ShelfSection> sections;
  final void Function(Book book) onOpen;

  /// Az önce eklenen kitap: görünür olana kadar kaydırılır, rafına konur.
  final String? arrivingId;
  final VoidCallback? onArrived;

  final String emptyTitle;
  final String emptyMessage;

  @override
  State<Bookcase> createState() => _BookcaseState();
}

class _BookcaseState extends State<Bookcase> {
  static const _margin = 10.0;
  static const _overhang = 5.0;
  static const _post = 13.0;
  static const _crown = 17.0;
  static const _plinth = 30.0;
  static const _topGap = 18.0;

  /// "Kitap ekle" düğmesi son rafı kapatmasın.
  static const _bottomGap = 92.0;

  static const _coverSize = Size(114, 170);
  static const _cardWidth = 256.0;

  final _scroll = ScrollController();
  final _cardKey = GlobalKey();
  String? _selectedId;
  List<ShelfRow> _rows = const [];

  /// Bölümün başladığı raf → etiketi.
  Map<int, String> _plates = const {};

  List<Book> get _books => _booksOf(widget);

  static List<Book> _booksOf(Bookcase w) =>
      w.sections.isEmpty ? w.books : [for (final s in w.sections) ...s.books];

  @override
  void initState() {
    super.initState();
    _showArriving();
  }

  @override
  void didUpdateWidget(Bookcase old) {
    super.didUpdateWidget(old);
    if (widget.arrivingId != old.arrivingId) _showArriving();
    // Raftan kalkan ya da başka bölüme geçen kitabın kartı açık kalmaz.
    BookStatus? statusIn(Bookcase w) =>
        _booksOf(w).where((b) => b.id == _selectedId).firstOrNull?.status;
    final status = statusIn(widget);
    if (status == null || status != statusIn(old)) _selectedId = null;
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  double _rowTop(int row) => _topGap + _crown + row * ShelfMetrics.rowHeight;

  int _rowOf(String id) =>
      _rows.indexWhere((r) => r.books.any((p) => p.book.id == id));

  void _showArriving() {
    final id = widget.arrivingId;
    if (id == null) return;
    _selectedId = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final row = _rowOf(id);
      if (row >= 0) {
        _reveal(_rowTop(row), _rowTop(row + 1) + _bottomGap);
      }
    });
  }

  /// [top]-[bottom] aralığını görünür kılacak kadar kaydırır.
  /// İkisi birden sığmazsa üst taraf, [preferBottom] ise alt taraf kalır.
  void _reveal(double top, double bottom, {bool preferBottom = false}) {
    if (!_scroll.hasClients) return;
    final p = _scroll.position;
    final forBottom = bottom - p.viewportDimension;
    var target = p.pixels;
    if (preferBottom) {
      target = math.max(math.min(target, top), forBottom);
    } else {
      target = math.min(math.max(target, forBottom), top);
    }
    target = target.clamp(p.minScrollExtent, p.maxScrollExtent);
    if (target == p.pixels) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _scroll.jumpTo(target);
    } else {
      _scroll.animateTo(
        target,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _select(String? id) {
    setState(() => _selectedId = id);
    if (id == null) return;
    final row = _rowOf(id);
    if (row < 0) return;
    // Kartın gerçek yüksekliği ancak çizildikten sonra bilinir.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final card = _cardKey.currentContext?.size?.height;
      if (!mounted || card == null) return;
      if (_cardAbove(row)) {
        _reveal(_rowTop(row) - card, _rowTop(row + 1));
      } else {
        _reveal(
          _rowTop(row),
          _rowTop(row + 1) + card + _bottomGap,
          preferBottom: true,
        );
      }
    });
  }

  /// Son rafın altında karta yer yoktur; kart üstte açılır.
  bool _cardAbove(int row) => row > 0 && row == _rows.length - 1;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final caseWidth = math.min(constraints.maxWidth - _margin * 2, 860.0);
        final caseLeft = (constraints.maxWidth - caseWidth) / 2;
        final innerLeft = caseLeft + _overhang + _post;
        final innerWidth = caseWidth - (_overhang + _post) * 2;
        final minRows = math.max(
          3,
          ((constraints.maxHeight - _topGap - _crown - _plinth - _bottomGap) /
                  ShelfMetrics.rowHeight)
              .ceil(),
        );
        _layOut(innerWidth, minRows);
        final rows = _rows;
        final caseHeight =
            _crown + rows.length * ShelfMetrics.rowHeight + _plinth;

        return SingleChildScrollView(
          controller: _scroll,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _selectedId == null ? null : () => _select(null),
            child: SizedBox(
              width: constraints.maxWidth,
              height: _topGap + caseHeight + _bottomGap,
              child: Stack(
                children: [
                  Positioned(
                    left: caseLeft,
                    top: _topGap,
                    width: caseWidth,
                    height: caseHeight,
                    child: const RepaintBoundary(
                      child: CustomPaint(
                        painter: CasePainter(
                          crown: _crown,
                          post: _post,
                          plinth: _plinth,
                        ),
                      ),
                    ),
                  ),
                  for (final (i, row) in rows.indexed)
                    Positioned(
                      left: innerLeft,
                      top: _rowTop(i),
                      width: innerWidth,
                      height: ShelfMetrics.rowHeight,
                      child: RepaintBoundary(child: _buildRow(row, i)),
                    ),
                  for (final MapEntry(key: row, value: label)
                      in _plates.entries)
                    Positioned(
                      left: innerLeft + 14,
                      top: _rowTop(row) + ShelfMetrics.lipTop - 2,
                      child: _Plate(label),
                    ),
                  if (_books.isEmpty)
                    Positioned(
                      left: innerLeft + 20,
                      width: innerWidth - 40,
                      top: _rowTop(1) + 26,
                      child: _EmptyNote(
                        title: widget.emptyTitle,
                        message: widget.emptyMessage,
                      ),
                    ),
                  ..._buildSelection(innerLeft, innerWidth),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _layOut(double innerWidth, int minRows) {
    if (widget.sections.isEmpty) {
      _plates = const {};
      _rows = layoutShelves(
        widget.books,
        innerWidth: innerWidth,
        minRows: minRows,
      );
      return;
    }
    final rows = <ShelfRow>[];
    final plates = <int, String>{};
    for (final s in widget.sections) {
      plates[rows.length] = '${s.label} (${s.books.length})';
      rows.addAll(
        layoutShelves(
          s.books,
          innerWidth: innerWidth,
          firstRow: rows.length,
          minRows: s == widget.sections.last
              ? math.max(1, minRows - rows.length)
              : 1,
        ),
      );
    }
    _rows = rows;
    _plates = plates;
  }

  Widget _buildRow(ShelfRow row, int index) {
    return CustomPaint(
      painter: ShelfPainter(
        index: index,
        dividers: [
          for (final b in row.bays.skip(1)) b.left - ShelfMetrics.divider,
        ],
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (final d in row.decor)
            Positioned(
              left: d.x,
              top: ShelfMetrics.floor - d.kind.height,
              width: d.kind.width,
              height: d.kind.height,
              child: IgnorePointer(
                child: CustomPaint(painter: DecorPainter(d.kind)),
              ),
            ),
          for (final p in row.books)
            Positioned(
              key: ValueKey(p.book.id),
              left: p.x,
              top: ShelfMetrics.floor - p.shape.height - ShelfMetrics.bookRise,
              width: p.shape.width + ShelfMetrics.bookDepth,
              height: p.shape.height + ShelfMetrics.bookRise,
              child: Transform.rotate(
                angle: -p.angle,
                alignment: Alignment.bottomLeft,
                child: _Spine(
                  key: ValueKey('spine-${p.book.id}'),
                  book: p.book,
                  hidden: p.book.id == _selectedId,
                  arriving: p.book.id == widget.arrivingId,
                  onArrived: widget.onArrived,
                  onTap: () => _select(p.book.id),
                ),
              ),
            ),
        ],
      ),
    );
  }

  List<Widget> _buildSelection(double innerLeft, double innerWidth) {
    final id = _selectedId;
    final row = id == null ? -1 : _rowOf(id);
    if (row < 0) return const [];
    final placed = _rows[row].books.firstWhere((p) => p.book.id == id);
    final center = innerLeft + placed.x + placed.shape.width / 2;
    double clampLeft(double width) => (center - width / 2).clamp(
      innerLeft + 4,
      innerLeft + innerWidth - width - 4,
    );
    final cardWidth = math.min(_cardWidth, innerWidth - 8);
    final coverTop = _rowTop(row) + ShelfMetrics.lipTop - 2 - _coverSize.height;
    final above = _cardAbove(row);
    final caseBottom = _rowTop(_rows.length) + _plinth + _bottomGap;

    return [
      Positioned(
        left: clampLeft(_coverSize.width),
        top: coverTop,
        width: _coverSize.width,
        height: _coverSize.height,
        child: _FrontCover(
          key: ValueKey('cover-$id'),
          book: placed.book,
          onTap: () => widget.onOpen(placed.book),
        ),
      ),
      Positioned(
        left: clampLeft(cardWidth),
        width: cardWidth,
        top: above ? null : _rowTop(row + 1) - 6,
        bottom: above ? caseBottom - coverTop + 8 : null,
        child: KeyedSubtree(
          key: _cardKey,
          child: _BookCard(
            key: ValueKey('card-$id'),
            book: placed.book,
            onOpen: () => widget.onOpen(placed.book),
          ),
        ),
      ),
    ];
  }
}

/// Kitabın rengi: kapak görseli varsa ondan, yoksa paletten.
mixin _BookColor<T extends StatefulWidget> on State<T> {
  Book get book;
  Color? _fromCover;
  String? _url;

  Color get color => _fromCover ?? paletteColorOf(book);

  void loadColor() {
    final url = book.thumbnailUrl;
    if (url == _url) return;
    _url = url;
    _fromCover = null;
    if (url == null) return;
    coverColor(url).then((c) {
      if (mounted && c != null && _url == url) setState(() => _fromCover = c);
    });
  }

  @override
  void initState() {
    super.initState();
    loadColor();
  }

  @override
  void didUpdateWidget(T old) {
    super.didUpdateWidget(old);
    loadColor();
  }
}

class _Spine extends StatefulWidget {
  const _Spine({
    super.key,
    required this.book,
    required this.hidden,
    required this.arriving,
    required this.onArrived,
    required this.onTap,
  });

  final Book book;

  /// Kitap öne çekildi; raftaki yeri boş görünür.
  final bool hidden;
  final bool arriving;
  final VoidCallback? onArrived;
  final VoidCallback onTap;

  @override
  State<_Spine> createState() => _SpineState();
}

class _SpineState extends State<_Spine>
    with SingleTickerProviderStateMixin, _BookColor {
  @override
  Book get book => widget.book;

  late final _drop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 750),
    value: 1,
  );

  @override
  void initState() {
    super.initState();
    if (widget.arriving) _arrive();
  }

  @override
  void didUpdateWidget(_Spine old) {
    super.didUpdateWidget(old);
    if (widget.arriving && !old.arriving) _arrive();
  }

  void _arrive() {
    _drop.forward(from: 0).then((_) {
      if (mounted) widget.onArrived?.call();
    });
  }

  @override
  void dispose() {
    _drop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = stableHash(book.id) ~/ 3;
    final spine = TweenAnimationBuilder<Color?>(
      tween: ColorTween(end: color),
      duration: const Duration(milliseconds: 300),
      builder: (context, value, child) => CustomPaint(
        painter: SpinePainter(color: value ?? color, style: style),
        child: child,
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          2,
          ShelfMetrics.bookRise + 24,
          ShelfMetrics.bookDepth + 2,
          24,
        ),
        child: _SpineTitle(title: book.title, color: inkOn(color)),
      ),
    );
    return Semantics(
      button: true,
      label: '${book.title}, ${book.authorLine}, ${book.status.label}',
      excludeSemantics: true,
      onTap: widget.onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: AnimatedOpacity(
          opacity: widget.hidden ? 0 : 1,
          duration: const Duration(milliseconds: 150),
          child: AnimatedBuilder(
            animation: _drop,
            builder: (context, child) => Transform.translate(
              offset: Offset(
                0,
                -70 * (1 - Curves.bounceOut.transform(_drop.value)),
              ),
              child: Opacity(
                opacity: math.min(1, _drop.value * 4),
                child: child,
              ),
            ),
            child: spine,
          ),
        ),
      ),
    );
  }
}

/// Aşağıdan yukarı okunan sırt yazısı; sığmazsa iki satıra iner.
class _SpineTitle extends StatelessWidget {
  const _SpineTitle({required this.title, required this.color});

  final String title;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return RotatedBox(
      quarterTurns: 3,
      child: LayoutBuilder(
        builder: (context, c) {
          TextStyle style(double size) => TextStyle(
            fontFamily: AppFonts.serif,
            fontWeight: FontWeight.w600,
            fontSize: size,
            height: 1.1,
            letterSpacing: 0,
            color: color,
          );
          // Sırt fiziksel bir yüzey: yazı, sırtın kalınlığına göre boyutlanır.
          final one = (c.maxHeight * 0.52).clamp(12.0, 17.0);
          bool fits(double size, int lines) {
            final painter = TextPainter(
              text: TextSpan(text: title, style: style(size)),
              textDirection: Directionality.of(context),
              maxLines: lines,
            )..layout(maxWidth: c.maxWidth);
            final ok = !painter.didExceedMaxLines;
            painter.dispose();
            return ok;
          }

          final single = fits(one, 1);
          var two = ((c.maxHeight - 1) / 2.25).clamp(9.5, 14.0);
          while (!single && two > 9.5 && !fits(two, 2)) {
            two -= 0.5;
          }
          return Center(
            child: Text(
              title,
              maxLines: single ? 1 : 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              textScaler: TextScaler.noScaling,
              style: style(single ? one : two),
            ),
          );
        },
      ),
    );
  }
}

/// Raftan öne çekilen kitabın ön yüzü.
class _FrontCover extends StatefulWidget {
  const _FrontCover({super.key, required this.book, required this.onTap});

  final Book book;
  final VoidCallback onTap;

  @override
  State<_FrontCover> createState() => _FrontCoverState();
}

class _FrontCoverState extends State<_FrontCover> with _BookColor {
  @override
  Book get book => widget.book;

  @override
  Widget build(BuildContext context) {
    final drawn = _DrawnCover(book: book, color: color);
    final url = book.thumbnailUrl;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 380),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) => Transform(
        // Sırttan ön kapağa dönüş.
        alignment: Alignment.center,
        transform: Matrix4.identity()
          ..setEntry(3, 2, 0.0014)
          ..rotateY((1 - t) * math.pi / 2.1),
        child: child,
      ),
      child: Semantics(
        button: true,
        label: '${book.title} detaylarını aç',
        excludeSemantics: true,
        onTap: widget.onTap,
        child: GestureDetector(
          onTap: widget.onTap,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(5),
              boxShadow: [
                BoxShadow(
                  color: Wood.shadow.withValues(alpha: 0.45),
                  blurRadius: 14,
                  offset: const Offset(2, 5),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(5),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // Görsel inene kadar ya da inemezse çizilmiş kapak görünür.
                  drawn,
                  if (url != null)
                    Image.network(
                      url,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                  // Kapağın menteşe izi.
                  const Positioned(
                    left: 0,
                    top: 0,
                    bottom: 0,
                    width: 14,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Color(0x40000000),
                            Color(0x26FFFFFF),
                            Color(0x2E000000),
                            Color(0x00000000),
                          ],
                          stops: [0, 0.35, 0.75, 1],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Görseli olmayan kitap için sırt rengiyle uyumlu, çizilmiş kapak.
class _DrawnCover extends StatelessWidget {
  const _DrawnCover({required this.book, required this.color});

  final Book book;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xFFF8EEDC),
      child: Row(
        children: [
          Container(width: 14, color: color),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 14, 8, 12),
              child: Column(
                children: [
                  Expanded(
                    child: Center(
                      child: Text(
                        book.title,
                        maxLines: 5,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        textScaler: TextScaler.noScaling,
                        style: TextStyle(
                          fontFamily: AppFonts.serif,
                          fontWeight: FontWeight.w700,
                          fontSize: book.title.length > 32 ? 12.5 : 15,
                          height: 1.25,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                  ),
                  Container(
                    width: 40,
                    height: 1.5,
                    margin: const EdgeInsets.symmetric(vertical: 10),
                    color: color,
                  ),
                  Text(
                    book.authors.join(', '),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    textScaler: TextScaler.noScaling,
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: AppColors.espresso,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Öne çekilen kitabın kısa bilgi kartı.
class _BookCard extends StatelessWidget {
  const _BookCard({super.key, required this.book, required this.onOpen});

  final Book book;
  final VoidCallback onOpen;

  String get _line {
    if (book.status == BookStatus.finished) {
      final at = book.finishedAt;
      return at == null
          ? 'Bitti'
          : 'Bitti · ${DateFormat('d MMM y', 'tr_TR').format(at)}';
    }
    if (book.pageCount > 0) {
      return '${book.currentPage} / ${book.pageCount} sayfa · '
          '%${(book.progress * 100).round()}';
    }
    return book.currentPage > 0
        ? '${book.currentPage}. sayfa'
        : book.status.label;
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.paper,
      elevation: 8,
      shadowColor: Wood.shadow.withValues(alpha: 0.5),
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 13, 12, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              book.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
            ),
            Text(
              book.authorLine,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppColors.muted, fontSize: 13),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (book.pageCount > 0) ...[
                        ClipRRect(
                          borderRadius: BorderRadius.circular(3),
                          child: LinearProgressIndicator(
                            value: book.progress,
                            minHeight: 5,
                            backgroundColor: AppColors.foam,
                            color: AppColors.sageDark,
                          ),
                        ),
                        const SizedBox(height: 4),
                      ],
                      Text(
                        _line,
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                FilledButton(
                  key: const Key('open-book'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(64, 40),
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    shape: const StadiumBorder(),
                    textStyle: const TextStyle(
                      fontFamily: AppFonts.sans,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                  onPressed: onOpen,
                  child: const Text('İncele'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Rafın ön kenarındaki pirinç çerçeveli bölüm etiketi.
class _Plate extends StatelessWidget {
  const _Plate(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Semantics(
        header: true,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
          decoration: BoxDecoration(
            color: AppColors.paper,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: const Color(0xFFB08D57), width: 2),
            boxShadow: [
              BoxShadow(
                color: Wood.shadow.withValues(alpha: 0.45),
                blurRadius: 3,
                offset: const Offset(0, 1.5),
              ),
            ],
          ),
          child: Text(
            label,
            // Etiket fiziksel bir plaka; rafın kenarından taşmasın.
            textScaler: MediaQuery.textScalerOf(context)
                .clamp(maxScaleFactor: 1.3),
            style: const TextStyle(
              fontFamily: AppFonts.serif,
              fontWeight: FontWeight.w700,
              fontSize: 13,
              height: 1.25,
              color: AppColors.espresso,
            ),
          ),
        ),
      ),
    );
  }
}

/// Boş kitaplıkta rafa iliştirilmiş not.
class _EmptyNote extends StatelessWidget {
  const _EmptyNote({required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.paper,
      elevation: 5,
      shadowColor: Wood.shadow.withValues(alpha: 0.5),
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontSize: 18),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.muted, height: 1.35),
            ),
          ],
        ),
      ),
    );
  }
}
