import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../models/book.dart';
import '../../state/library_provider.dart';
import '../../state/quote_provider.dart';
import '../quotes/quote_editor.dart';
import 'book_cover.dart';

Future<void> showBookDetail(BuildContext context, String bookId) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: AppColors.paper,
    builder: (_) => ChangeNotifierProvider.value(
      value: context.read<LibraryProvider>(),
      child: _BookDetail(bookId: bookId),
    ),
  );
}

class _BookDetail extends StatefulWidget {
  const _BookDetail({required this.bookId});

  final String bookId;

  @override
  State<_BookDetail> createState() => _BookDetailState();
}

class _BookDetailState extends State<_BookDetail> {
  final _page = TextEditingController();
  final _pageCount = TextEditingController();

  /// Kaydırıcı sürüklenirken gösterilen değer; parmak kalkınca kaydedilir.
  double? _dragPage;

  /// Kayıtlı toplam sayfa sayısı düzeltiliyor mu?
  bool _editingCount = false;

  @override
  void dispose() {
    _page.dispose();
    _pageCount.dispose();
    super.dispose();
  }

  Future<void> _delete(Book book) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Kitap silinsin mi?'),
        content: Text('"${book.title}" kitaplığından kaldırılacak.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Vazgeç'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sil'),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      final library = context.read<LibraryProvider>();
      Navigator.pop(context);
      await library.remove(book.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final library = context.watch<LibraryProvider>();
    final book = library.byId(widget.bookId);
    if (book == null) return const SizedBox.shrink();

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        20 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                BookCover(book: book, width: 80),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        book.title,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        book.authorLine,
                        style: const TextStyle(color: AppColors.muted),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Eklendi: ${DateFormat('d MMM y', 'tr_TR').format(book.addedAt)}'
                        '${book.finishedAt != null ? '\nBitirildi: ${DateFormat('d MMM y', 'tr_TR').format(book.finishedAt!)}' : ''}',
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
            const SizedBox(height: 20),
            SegmentedButton<BookStatus>(
              segments: [
                for (final s in BookStatus.values)
                  ButtonSegment(value: s, label: Text(s.label)),
              ],
              selected: {book.status},
              onSelectionChanged: (s) => library.setStatus(book.id, s.first),
            ),
            const SizedBox(height: 20),
            if (book.pageCount > 0) ...[
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${_dragPage?.round() ?? book.currentPage} / ${book.pageCount} sayfa',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  IconButton(
                    key: const Key('edit-page-count'),
                    tooltip: 'Toplam sayfayı düzelt',
                    icon: Icon(
                      _editingCount ? Icons.close : Icons.edit_outlined,
                      size: 20,
                      color: AppColors.coffee,
                    ),
                    onPressed: () => setState(() {
                      _editingCount = !_editingCount;
                      _pageCount.text = '${book.pageCount}';
                    }),
                  ),
                ],
              ),
              Slider(
                value: (_dragPage ?? book.currentPage.toDouble()).clamp(
                  0,
                  book.pageCount.toDouble(),
                ),
                max: book.pageCount.toDouble(),
                divisions: book.pageCount,
                label: '${_dragPage?.round() ?? book.currentPage}',
                activeColor: AppColors.sageDark,
                onChanged: (v) => setState(() => _dragPage = v),
                onChangeEnd: (v) async {
                  await library.updateProgress(book.id, v.round());
                  if (mounted) setState(() => _dragPage = null);
                },
              ),
            ] else
              const Text(
                'Sayfa sayısını girersen ilerlemeni yüzde olarak görebilirsin.',
                style: TextStyle(color: AppColors.muted),
              ),
            if (book.pageCount == 0 || _editingCount) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      key: const Key('page-count-field'),
                      controller: _pageCount,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Toplam sayfa',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: () {
                      final n = int.tryParse(_pageCount.text.trim());
                      if (n == null || n <= 0 || n > 10000) return;
                      library.updateDetails(book.id, pageCount: n);
                      setState(() => _editingCount = false);
                      FocusScope.of(context).unfocus();
                    },
                    child: const Text('Kaydet'),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _page,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Kaldığın sayfa',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: () {
                    final n = int.tryParse(_page.text.trim());
                    if (n == null) return;
                    library.updateProgress(book.id, n);
                    _page.clear();
                    FocusScope.of(context).unfocus();
                  },
                  child: const Text('Güncelle'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Builder(
              builder: (context) {
                final count = context
                    .watch<QuoteProvider>()
                    .forBook(book.title)
                    .length;
                return OutlinedButton.icon(
                  key: const Key('book-add-quote'),
                  onPressed: () => showQuoteEditor(context, book: book),
                  icon: const Icon(Icons.format_quote_outlined),
                  label: Text(
                    count == 0 ? 'Alıntı ekle' : 'Alıntı ekle · $count kayıtlı',
                  ),
                );
              },
            ),
            const SizedBox(height: 12),
            TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: AppColors.error),
              onPressed: () => _delete(book),
              icon: const Icon(Icons.delete_outline),
              label: const Text('Kitaplıktan kaldır'),
            ),
          ],
        ),
      ),
    );
  }
}
