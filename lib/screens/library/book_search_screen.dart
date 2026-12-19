import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../data/book_search_service.dart';
import '../../models/book.dart';
import '../../state/library_provider.dart';
import '../../widgets/common.dart';
import 'book_cover.dart';

/// Kitap arama ekranı. API isteği asenkron yapılır ve sonuç
/// FutureBuilder ile yükleniyor / hata / sonuç durumlarına göre çizilir.
class BookSearchScreen extends StatefulWidget {
  const BookSearchScreen({super.key});

  @override
  State<BookSearchScreen> createState() => _BookSearchScreenState();
}

class _BookSearchScreenState extends State<BookSearchScreen> {
  final _query = TextEditingController();
  Future<List<BookSearchResult>>? _results;
  Timer? _debounce;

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
    setState(() => _results = context.read<BookSearchService>().search(q));
  }

  /// Kullanıcı yazmayı bıraktıktan kısa süre sonra otomatik ara
  /// (her tuşta istek atmamak için "debounce").
  void _onChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 600), _search);
  }

  Future<void> _add(BookSearchResult r, BookStatus status) async {
    final library = context.read<LibraryProvider>();
    if (library.contains(isbn: r.isbn, title: r.title)) {
      showSnack(context, 'Bu kitap zaten kitaplığında.');
      return;
    }
    await library.add(
      title: r.title,
      authors: r.authors,
      pageCount: r.pageCount,
      thumbnailUrl: r.thumbnailUrl,
      isbn: r.isbn,
      status: status,
    );
    if (!mounted) return;
    showSnack(context, '"${r.title}" ${status.label.toLowerCase()} listesine eklendi.');
    Navigator.of(context).pop();
  }

  Future<void> _manualAdd() async {
    final result = await showDialog<BookSearchResult>(
      context: context,
      builder: (_) => const _ManualBookDialog(),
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
                    emoji: '🔎',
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
                          emoji: '📡',
                          title: 'Arama yapılamadı',
                          message: snapshot.error.toString(),
                          action: OutlinedButton(onPressed: _search, child: const Text('Tekrar dene')),
                        );
                      }
                      final results = snapshot.data ?? const [];
                      if (results.isEmpty) {
                        return EmptyState(
                          emoji: '🤔',
                          title: 'Sonuç bulunamadı',
                          message: 'Farklı bir arama dene ya da kitabı elle ekle.',
                          action: OutlinedButton(onPressed: _manualAdd, child: const Text('Elle ekle')),
                        );
                      }
                      return ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                        itemCount: results.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, i) => _ResultTile(
                          result: results[i],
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
  const _ResultTile({required this.result, required this.onAdd});

  final BookSearchResult result;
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
                Text(result.title, style: const TextStyle(fontWeight: FontWeight.w800)),
                Text(
                  result.authors.isEmpty ? 'Yazar bilinmiyor' : result.authors.join(', '),
                  style: const TextStyle(color: AppColors.muted, fontSize: 13),
                ),
                if (meta.isNotEmpty)
                  Text(meta, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
              ],
            ),
          ),
          PopupMenuButton<BookStatus>(
            tooltip: 'Kitaplığa ekle',
            icon: const Icon(Icons.add_circle_outline, color: AppColors.espresso),
            onSelected: onAdd,
            itemBuilder: (_) => const [
              PopupMenuItem(value: BookStatus.reading, child: Text('Okuyorum')),
              PopupMenuItem(value: BookStatus.toRead, child: Text('Okuyacağım')),
              PopupMenuItem(value: BookStatus.finished, child: Text('Okudum')),
            ],
          ),
        ],
      ),
    );
  }
}

class _ManualBookDialog extends StatefulWidget {
  const _ManualBookDialog();

  @override
  State<_ManualBookDialog> createState() => _ManualBookDialogState();
}

class _ManualBookDialogState extends State<_ManualBookDialog> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _author = TextEditingController();
  final _pages = TextEditingController();

  @override
  void dispose() {
    _title.dispose();
    _author.dispose();
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Kitabı elle ekle'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _title,
              autofocus: true,
              decoration: const InputDecoration(labelText: 'Kitap adı'),
              validator: (v) => (v ?? '').trim().isEmpty ? 'Kitap adını yaz.' : null,
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _author,
              decoration: const InputDecoration(labelText: 'Yazar'),
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _pages,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Sayfa sayısı'),
              validator: (v) {
                if ((v ?? '').trim().isEmpty) return null;
                final n = int.tryParse(v!.trim());
                return n == null || n <= 0 || n > 10000 ? 'Geçerli bir sayı gir.' : null;
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Vazgeç')),
        TextButton(
          onPressed: () {
            if (!_formKey.currentState!.validate()) return;
            Navigator.pop(
              context,
              BookSearchResult(
                title: _title.text.trim(),
                authors: _author.text.trim().isEmpty ? const [] : [_author.text.trim()],
                pageCount: int.tryParse(_pages.text.trim()) ?? 0,
              ),
            );
          },
          child: const Text('Ekle'),
        ),
      ],
    );
  }
}
