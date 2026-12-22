import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme.dart';
import '../../../games/word_search/word_search.dart';
import '../../../games/word_search/word_search_board.dart';
import '../../../models/book.dart';
import '../../../state/library_provider.dart';
import '../../../state/quote_provider.dart';
import '../../../state/session_controller.dart';
import '../../../widgets/common.dart';
import '../../library/book_cover.dart';
import '../../library/manual_book_dialog.dart';
import '../session_screen.dart';
import '../../../widgets/app_art.dart';

enum _PeakTab { words, reading }

/// Zirve: kelime avı ve kısa bir okuma bloğu.
class PeakStage extends StatefulWidget {
  const PeakStage({
    super.key,
    required this.hooks,
    required this.puzzle,
    required this.themeName,
  });

  final StageHooks hooks;
  final WordSearchPuzzle puzzle;
  final String themeName;

  @override
  State<PeakStage> createState() => _PeakStageState();
}

class _PeakStageState extends State<PeakStage> {
  _PeakTab _tab = _PeakTab.words;
  String? _bookId;
  final _page = TextEditingController();
  final _quote = TextEditingController();

  @override
  void initState() {
    super.initState();
    final controller = context.read<SessionController>();
    controller.wordsTotal = widget.puzzle.words.length;
    final reading = context.read<LibraryProvider>().reading;
    if (reading.isNotEmpty) _bookId = reading.first.id;
    widget.hooks.onLeave = _save;
  }

  @override
  void dispose() {
    _page.dispose();
    _quote.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final parsed = int.tryParse(_page.text.trim());
    final page = parsed != null && parsed > 0 ? parsed : null;
    final library = context.read<LibraryProvider>();
    final book = _bookId == null ? null : library.byId(_bookId!);
    if (book == null) return;
    final controller = context.read<SessionController>();
    final quotes = context.read<QuoteProvider>();
    if (page != null) {
      controller.pagesRead += await library.updateProgress(book.id, page);
    }
    // İsteğe bağlı alıntı; boşsa sağlayıcı kaydetmez.
    await quotes.add(
      text: _quote.text,
      bookTitle: book.title,
      author: book.authors.join(', '),
      bookId: book.id,
      page: page,
    );
  }

  Future<void> _quickAddBook() async {
    final result = await showDialog<BookSearchResult>(
      context: context,
      builder: (_) => const ManualBookDialog(title: 'Okuduğun kitap'),
    );
    if (result == null || !mounted) return;
    final library = context.read<LibraryProvider>();
    final existing = library.findExisting(
      title: result.title,
      authors: result.authors,
    );
    if (existing != null) {
      await library.setStatus(existing.id, BookStatus.reading);
      if (!mounted) return;
      setState(() => _bookId = existing.id);
      showSnack(
        context,
        'Bu kitap zaten kitaplığında, "Okunuyor" rafına alındı.',
      );
      return;
    }
    final book = await library.add(
      title: result.title,
      authors: result.authors,
      pageCount: result.pageCount,
    );
    if (mounted) setState(() => _bookId = book.id);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SegmentedButton<_PeakTab>(
          segments: const [
            ButtonSegment(
              value: _PeakTab.words,
              icon: GlyphIcon(AppGlyph.words),
              label: Text('Kelime avı'),
            ),
            ButtonSegment(
              value: _PeakTab.reading,
              icon: GlyphIcon(AppGlyph.library),
              label: Text('Okuma bloğu'),
            ),
          ],
          selected: {_tab},
          onSelectionChanged: (s) => setState(() => _tab = s.first),
        ),
        const SizedBox(height: 16),
        // İki sekme de canlı kalır (Offstage); kelime avı ilerlemesi kaybolmaz
        // ve gizli sekme yer kaplamaz.
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Offstage(
              offstage: _tab != _PeakTab.words,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Tema: ${widget.themeName}',
                    style: const TextStyle(
                      color: AppColors.coffee,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'İlk harfe sonra son harfe dokun ya da parmağını kelimenin üzerinde kaydır.',
                    style: TextStyle(color: AppColors.muted, fontSize: 13),
                  ),
                  const SizedBox(height: 12),
                  WordSearchGame(
                    puzzle: widget.puzzle,
                    onProgress: (found, _) =>
                        context.read<SessionController>().wordsFound = found,
                  ),
                ],
              ),
            ),
            Offstage(
              offstage: _tab != _PeakTab.reading,
              child: _buildReading(context),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildReading(BuildContext context) {
    final library = context.watch<LibraryProvider>();
    final reading = library.reading;
    final selected = _bookId == null ? null : library.byId(_bookId!);

    if (reading.isEmpty) {
      return Column(
        children: [
          const SizedBox(height: 12),
          const ArtIcon(AppArt.openBook, size: 96),
          const SizedBox(height: 8),
          const Text(
            'Şu an okuduğun bir kitap yok. Elindeki kitabı ekle, '
            'okuma bloğundan sonra kaçıncı sayfada kaldığını yaz.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.muted),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: _quickAddBook,
            icon: const Icon(Icons.add),
            label: const Text('Kitap ekle'),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Telefonu ters çevir, kitabını aç. Okuma bitince kaldığın sayfayı yaz.',
          style: TextStyle(color: AppColors.muted, fontSize: 13),
        ),
        const SizedBox(height: 12),
        for (final book in reading)
          _BookOption(
            book: book,
            selected: book.id == _bookId,
            onTap: () => setState(() => _bookId = book.id),
          ),
        const SizedBox(height: 12),
        TextField(
          key: const Key('peak-page'),
          controller: _page,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            labelText: 'Şu an kaçıncı sayfadasın?',
            helperText: selected == null
                ? null
                : 'Önceki: ${selected.currentPage}'
                      '${selected.pageCount > 0 ? ' / ${selected.pageCount}' : ''}',
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          key: const Key('peak-quote'),
          controller: _quote,
          minLines: 2,
          maxLines: 4,
          textCapitalization: TextCapitalization.sentences,
          style: const TextStyle(
            fontFamily: AppFonts.serif,
            fontStyle: FontStyle.italic,
            height: 1.4,
          ),
          decoration: const InputDecoration(
            labelText: 'Aklında kalan bir cümle? (isteğe bağlı)',
            helperText: 'Alıntı defterine eklenir.',
            alignLabelWithHint: true,
          ),
        ),
      ],
    );
  }
}

class _BookOption extends StatelessWidget {
  const _BookOption({
    required this.book,
    required this.selected,
    required this.onTap,
  });

  final Book book;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: selected ? AppColors.latte : AppColors.paper,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                BookCover(book: book, width: 40),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        book.title,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        book.authorLine,
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                if (selected)
                  const Icon(Icons.check_circle, color: AppColors.espresso),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
