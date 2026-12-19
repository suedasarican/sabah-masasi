import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme.dart';
import '../../../games/word_search/word_search.dart';
import '../../../games/word_search/word_search_board.dart';
import '../../../models/book.dart';
import '../../../state/library_provider.dart';
import '../../../state/session_controller.dart';
import '../../library/book_cover.dart';
import '../session_screen.dart';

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
    super.dispose();
  }

  Future<void> _save() async {
    final page = int.tryParse(_page.text.trim());
    if (_bookId == null || page == null) return;
    final controller = context.read<SessionController>();
    final read = await context.read<LibraryProvider>().updateProgress(_bookId!, page);
    controller.pagesRead += read;
  }

  Future<void> _quickAddBook() async {
    final title = TextEditingController();
    final pages = TextEditingController();
    final added = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Okuduğun kitap'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: title,
              autofocus: true,
              decoration: const InputDecoration(labelText: 'Kitap adı'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: pages,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Sayfa sayısı (isteğe bağlı)'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Vazgeç')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Ekle')),
        ],
      ),
    );
    if (added == true && title.text.trim().isNotEmpty && mounted) {
      final book = await context.read<LibraryProvider>().add(
            title: title.text,
            pageCount: int.tryParse(pages.text.trim()) ?? 0,
          );
      setState(() => _bookId = book.id);
    }
    title.dispose();
    pages.dispose();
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
              icon: Icon(Icons.grid_on),
              label: Text('Kelime avı'),
            ),
            ButtonSegment(
              value: _PeakTab.reading,
              icon: Icon(Icons.menu_book),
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
                    style: const TextStyle(color: AppColors.coffee, fontWeight: FontWeight.w700),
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
          const Text('📖', style: TextStyle(fontSize: 40)),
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
      ],
    );
  }
}

class _BookOption extends StatelessWidget {
  const _BookOption({required this.book, required this.selected, required this.onTap});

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
                      Text(book.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                      Text(book.authorLine, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                    ],
                  ),
                ),
                if (selected) const Icon(Icons.check_circle, color: AppColors.espresso),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
