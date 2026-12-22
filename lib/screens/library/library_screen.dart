import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../models/book.dart';
import '../../state/library_provider.dart';
import 'book_detail_sheet.dart';
import 'book_search_screen.dart';
import '../quotes/quotes_screen.dart';
import 'bookcase.dart';

/// Kitaplık: Okunuyor / Okunacak / Bitti sekmelerinin her biri, kitapların
/// raflarında durduğu bir ahşap kitaplıktır.
class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen>
    with SingleTickerProviderStateMixin {
  static const _tabs = [
    BookStatus.reading,
    BookStatus.toRead,
    BookStatus.finished,
  ];

  late final _tab = TabController(length: _tabs.length, vsync: this);

  /// Az önce eklenen, rafına konması canlandırılacak kitap.
  String? _arrivingId;

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  Future<void> _addBook() async {
    final book = await Navigator.of(
      context,
    ).push<Book>(MaterialPageRoute(builder: (_) => const BookSearchScreen()));
    if (book == null || !mounted) return;
    _tab.animateTo(_tabs.indexOf(book.status));
    setState(() => _arrivingId = book.id);
  }

  /// Raf sırası: eskiden yeniye. Yeni gelen kitap sona, ilk boş yere konur;
  /// diğerlerinin yeri değişmez.
  static List<Book> _shelfOrder(List<Book> books) {
    DateTime key(Book b) => b.finishedAt ?? b.addedAt;
    return books..sort((a, b) => key(a).compareTo(key(b)));
  }

  @override
  Widget build(BuildContext context) {
    final library = context.watch<LibraryProvider>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kitaplık'),
        actions: [
          IconButton(
            key: const Key('open-quotes'),
            tooltip: 'Alıntı defteri',
            icon: const Icon(Icons.format_quote_outlined),
            onPressed: () => Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => const QuotesScreen())),
          ),
          const SizedBox(width: 4),
        ],
        bottom: TabBar(
          controller: _tab,
          labelColor: AppColors.espresso,
          indicatorColor: AppColors.espresso,
          unselectedLabelColor: AppColors.muted,
          tabs: [
            for (final s in _tabs)
              Tab(text: '${s.label} (${library.byStatus(s).length})'),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'add-book-fab',
        key: const Key('add-book'),
        backgroundColor: AppColors.espresso,
        foregroundColor: AppColors.paper,
        onPressed: _addBook,
        icon: const Icon(Icons.add),
        label: const Text('Kitap ekle'),
      ),
      body: !library.loaded
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tab,
              children: [
                for (final s in _tabs)
                  Bookcase(
                    key: PageStorageKey('bookcase-${s.name}'),
                    books: _shelfOrder(library.byStatus(s)),
                    arrivingId: _arrivingId,
                    onArrived: () => setState(() => _arrivingId = null),
                    onOpen: (book) => showBookDetail(context, book.id),
                    emptyTitle: switch (s) {
                      BookStatus.reading => 'Şu an okuduğun kitap yok',
                      BookStatus.toRead => 'Okuma listen boş',
                      BookStatus.finished => 'Henüz bitirilen kitap yok',
                    },
                    emptyMessage: s == BookStatus.finished
                        ? 'Bitirdiğin kitaplar bu raflarda birikecek.'
                        : 'Sağ alttaki düğmeyle ilk kitabını rafa koy.',
                  ),
              ],
            ),
    );
  }
}
