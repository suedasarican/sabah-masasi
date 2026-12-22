import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../data/book_search_service.dart';
import '../../models/book.dart';
import '../../state/library_provider.dart';
import '../../widgets/common.dart';
import 'book_cover.dart';
import 'manual_book_dialog.dart';
import '../../widgets/app_art.dart';

/// Kitap arama ekranı. API isteği asenkron yapılır ve sonuç
/// FutureBuilder ile yükleniyor / hata / sonuç durumlarına göre çizilir.
class BookSearchScreen extends StatefulWidget {
  const BookSearchScreen({
    super.key,
    this.onAdd,
    this.statusLabel = _ownLabel,
    this.addTooltip = 'Kitaplığa ekle',
  });

  /// Verilirse kitap kişisel kitaplık yerine buraya eklenir (ör. grubun
  /// rafı). Eklenemezse nedenini gösterip null döner; ekran açık kalır.
  final Future<Book?> Function(
    BuildContext context,
    BookSearchResult result,
    BookStatus status,
  )?
  onAdd;
  final String Function(BookStatus status) statusLabel;
  final String addTooltip;

  static String _ownLabel(BookStatus s) => s.label;

  @override
  State<BookSearchScreen> createState() => _BookSearchScreenState();
}

class _BookSearchScreenState extends State<BookSearchScreen> {
  final _query = TextEditingController();
  Future<List<BookSearchResult>>? _results;
  Timer? _debounce;

  /// Kitap eklenirken ikinci dokunuş aynı kitabı bir daha eklemesin.
  bool _adding = false;

  @override
  void dispose() {
    _debounce?.cancel();
    _query.dispose();
    super.dispose();
  }

  void _search() {
    _debounce?.cancel();
    final q = _query.text.trim();
    if (q.length < 2) return;
    final results = context.read<BookSearchService>().search(q);
    setState(() {
      _results = results;
    });
  }

  /// Kullanıcı yazmayı bıraktıktan kısa süre sonra otomatik ara
  /// (her tuşta istek atmamak için "debounce").
  void _onChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 600), _search);
  }

  Future<void> _add(BookSearchResult r, BookStatus status) async {
    if (_adding) return;
    _adding = true;
    try {
      final add = widget.onAdd ?? _addToLibrary;
      final book = await add(context, r, status);
      // Rafı gösteren ekran yeni kitabı yerinde gösterir.
      if (book != null && mounted) Navigator.of(context).pop(book);
    } finally {
      _adding = false;
    }
  }

  Future<Book?> _addToLibrary(
    BuildContext context,
    BookSearchResult r,
    BookStatus status,
  ) async {
    final library = context.read<LibraryProvider>();
    if (library.contains(isbn: r.isbn, title: r.title, authors: r.authors)) {
      showSnack(context, 'Bu kitap zaten kitaplığında.');
      return null;
    }
    final book = await library.add(
      title: r.title,
      authors: r.authors,
      pageCount: r.pageCount,
      thumbnailUrl: r.thumbnailUrl,
      isbn: r.isbn,
      status: status,
    );
    if (context.mounted) {
      showSnack(
        context,
        '"${r.title}" ${status.label.toLowerCase()} listesine eklendi.',
      );
    }
    return book;
  }

  Future<void> _manualAdd() async {
    final result = await showDialog<BookSearchResult>(
      context: context,
      builder: (_) => const ManualBookDialog(),
    );
    if (result != null && mounted) await _add(result, BookStatus.reading);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kitap ekle'),
        actions: [
          TextButton.icon(
            onPressed: _manualAdd,
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Elle ekle'),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              key: const Key('book-search-field'),
              controller: _query,
              autofocus: true,
              textInputAction: TextInputAction.search,
              onChanged: _onChanged,
              onSubmitted: (_) => _search(),
              decoration: InputDecoration(
                hintText: 'Kitap adı, yazar ya da ISBN',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  tooltip: 'Ara',
                  icon: const Icon(Icons.arrow_forward),
                  onPressed: _search,
                ),
              ),
            ),
          ),
          Expanded(
            child: _results == null
                ? const EmptyState(
                    art: AppArt.search,
                    title: 'Hangi kitabı okuyorsun?',
                    message: 'Adını ya da yazarını yaz. Bulamazsan "Elle ekle" ile ekleyebilirsin.',
                  )
                : FutureBuilder<List<BookSearchResult>>(
                    future: _results,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState != ConnectionState.done) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (snapshot.hasError) {
                        return EmptyState(
                          art: AppArt.offline,
                          title: 'Arama yapılamadı',
                          message: snapshot.error.toString(),
                          action: OutlinedButton(
                            onPressed: _search,
                            child: const Text('Tekrar dene'),
                          ),
                        );
                      }
                      final results = snapshot.data ?? const [];
                      if (results.isEmpty) {
                        return EmptyState(
                          art: AppArt.notFound,
                          title: 'Sonuç bulunamadı',
                          message:
                              'Farklı bir arama dene ya da kitabı elle ekle.',
                          action: OutlinedButton(
                            onPressed: _manualAdd,
                            child: const Text('Elle ekle'),
                          ),
                        );
                      }
                      return ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                        itemCount: results.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, i) => _ResultTile(
                          result: results[i],
                          tooltip: widget.addTooltip,
                          statusLabel: widget.statusLabel,
                          onAdd: (status) => _add(results[i], status),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _ResultTile extends StatelessWidget {
  const _ResultTile({
    required this.result,
    required this.tooltip,
    required this.statusLabel,
    required this.onAdd,
  });

  final BookSearchResult result;
  final String tooltip;
  final String Function(BookStatus status) statusLabel;
  final void Function(BookStatus status) onAdd;

  @override
  Widget build(BuildContext context) {
    final meta = [
      if (result.publishedDate != null) result.publishedDate!.split('-').first,
      if (result.pageCount > 0) '${result.pageCount} sayfa',
    ].join(' · ');
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          BookCover(url: result.thumbnailUrl, title: result.title, width: 48),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  result.title,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                Text(
                  result.authors.isEmpty
                      ? 'Yazar bilinmiyor'
                      : result.authors.join(', '),
                  style: const TextStyle(color: AppColors.muted, fontSize: 13),
                ),
                if (meta.isNotEmpty)
                  Text(
                    meta,
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 12,
                    ),
                  ),
              ],
            ),
          ),
          PopupMenuButton<BookStatus>(
            tooltip: tooltip,
            icon: const Icon(
              Icons.add_circle_outline,
              color: AppColors.espresso,
            ),
            onSelected: onAdd,
            itemBuilder: (_) => [
              for (final s in const [
                BookStatus.reading,
                BookStatus.toRead,
                BookStatus.finished,
              ])
                PopupMenuItem(value: s, child: Text(statusLabel(s))),
            ],
          ),
        ],
      ),
    );
  }
}
