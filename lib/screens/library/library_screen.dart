import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../models/book.dart';
import '../../state/library_provider.dart';
import '../../widgets/common.dart';
import 'book_cover.dart';
import 'book_detail_sheet.dart';
import 'book_search_screen.dart';
import '../quotes/quotes_screen.dart';
import '../../widgets/app_art.dart';

/// Kitaplık: Okunuyor / Okunacak / Bitti sekmeleri.
class LibraryScreen extends StatelessWidget {
  const LibraryScreen({super.key});

  static const _tabs = [
    BookStatus.reading,
    BookStatus.toRead,
    BookStatus.finished,
  ];

  @override
  Widget build(BuildContext context) {
    final library = context.watch<LibraryProvider>();
    return DefaultTabController(
      length: _tabs.length,
      child: Scaffold(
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
          onPressed: () => Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => const BookSearchScreen())),
          icon: const Icon(Icons.add),
          label: const Text('Kitap ekle'),
        ),
        body: !library.loaded
            ? const Center(child: CircularProgressIndicator())
            : TabBarView(
                children: [
                  for (final s in _tabs)
                    _BookList(books: library.byStatus(s), status: s),
                ],
              ),
      ),
    );
  }
}

class _BookList extends StatelessWidget {
  const _BookList({required this.books, required this.status});

  final List<Book> books;
  final BookStatus status;

  @override
  Widget build(BuildContext context) {
    if (books.isEmpty) {
      return EmptyState(
        art: switch (status) {
          BookStatus.reading => AppArt.openBook,
          BookStatus.toRead => AppArt.books,
          BookStatus.finished => AppArt.finished,
        },
        title: switch (status) {
          BookStatus.reading => 'Şu an okuduğun kitap yok',
          BookStatus.toRead => 'Okuma listen boş',
          BookStatus.finished => 'Henüz bitirilen kitap yok',
        },
        message: status == BookStatus.finished
            ? 'Bitirdiğin kitaplar burada birikecek.'
            : 'Sağ alttaki düğmeyle kitap arayıp ekleyebilirsin.',
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      itemCount: books.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, i) => _BookTile(book: books[i]),
    );
  }
}

class _BookTile extends StatelessWidget {
  const _BookTile({required this.book});

  final Book book;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => showBookDetail(context, book.id),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              BookCover(book: book),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      book.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      book.authorLine,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (book.pageCount > 0) ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: book.progress,
                          minHeight: 6,
                          backgroundColor: AppColors.foam,
                          color: AppColors.sageDark,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${book.currentPage} / ${book.pageCount} sayfa · %${(book.progress * 100).round()}',
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 12,
                        ),
                      ),
                    ] else
                      Text(
                        book.currentPage > 0
                            ? '${book.currentPage}. sayfa'
                            : 'Sayfa bilgisi yok',
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 12,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
