import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../models/book.dart';
import '../../models/quote.dart';
import '../../state/library_provider.dart';
import '../../state/quote_provider.dart';

/// Yeni alıntı yazma sayfası. [book] verilirse kitap sabittir; verilmezse
/// kitaplıktan seçilir (kitaplık boşsa kitap adı elle yazılır).
Future<Quote?> showQuoteEditor(BuildContext context, {Book? book}) {
  return showModalBottomSheet<Quote>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: AppColors.paper,
    builder: (_) => _QuoteEditor(book: book),
  );
}

class _QuoteEditor extends StatefulWidget {
  const _QuoteEditor({this.book});

  final Book? book;

  @override
  State<_QuoteEditor> createState() => _QuoteEditorState();
}

class _QuoteEditorState extends State<_QuoteEditor> {
  final _text = TextEditingController();
  final _page = TextEditingController();
  bool _saving = false;
  final _title = TextEditingController();
  String? _bookId;
  String? _textError;
  String? _titleError;

  @override
  void initState() {
    super.initState();
    final library = context.read<LibraryProvider>();
    final books = _choices(library);
    _bookId = widget.book?.id ?? (books.isEmpty ? null : books.first.id);
  }

  @override
  void dispose() {
    _text.dispose();
    _page.dispose();
    _title.dispose();
    super.dispose();
  }

  /// Önce okunanlar, sonra bitenler, en son okunacaklar.
  List<Book> _choices(LibraryProvider library) => [
    ...library.byStatus(BookStatus.reading),
    ...library.byStatus(BookStatus.finished),
    ...library.byStatus(BookStatus.toRead),
  ];

  Future<void> _save() async {
    if (_saving) return;
    final library = context.read<LibraryProvider>();
    final book =
        widget.book ?? (_bookId == null ? null : library.byId(_bookId!));
    final title = book?.title ?? _title.text.trim();
    setState(() {
      _textError = _text.text.trim().isEmpty ? 'Alıntıyı yaz' : null;
      _titleError = title.isEmpty ? 'Kitabın adını yaz' : null;
    });
    if (_textError != null || _titleError != null) return;
    setState(() => _saving = true);

    final quote = await context.read<QuoteProvider>().add(
      text: _text.text,
      bookTitle: title,
      author: book == null ? '' : book.authors.join(', '),
      bookId: book?.id,
      page: int.tryParse(_page.text.trim()),
    );
    if (mounted) Navigator.pop(context, quote);
  }

  @override
  Widget build(BuildContext context) {
    final books = widget.book == null
        ? _choices(context.watch<LibraryProvider>())
        : const <Book>[];
    return Padding(
      padding: EdgeInsets.fromLTRB(
        24,
        0,
        24,
        24 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Alıntı ekle', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              widget.book == null
                  ? 'Seni durduran bir cümleyi defterine yaz.'
                  : widget.book!.title,
              style: const TextStyle(color: AppColors.muted),
            ),
            const SizedBox(height: 16),
            if (widget.book == null && books.isNotEmpty) ...[
              const Text(
                'Hangi kitaptan?',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.coffee,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final b in books)
                    ChoiceChip(
                      label: Text(b.title),
                      selected: b.id == _bookId,
                      showCheckmark: false,
                      onSelected: (_) => setState(() => _bookId = b.id),
                    ),
                ],
              ),
              const SizedBox(height: 16),
            ],
            if (widget.book == null && books.isEmpty) ...[
              TextField(
                key: const Key('quote-book'),
                controller: _title,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: 'Kitap adı',
                  errorText: _titleError,
                ),
              ),
              const SizedBox(height: 12),
            ],
            TextField(
              key: const Key('quote-text'),
              controller: _text,
              minLines: 3,
              maxLines: 6,
              textCapitalization: TextCapitalization.sentences,
              style: const TextStyle(
                fontFamily: AppFonts.serif,
                fontStyle: FontStyle.italic,
                fontSize: 17,
                height: 1.45,
              ),
              decoration: InputDecoration(
                hintText: 'Alıntı',
                errorText: _textError,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('quote-page'),
              controller: _page,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Sayfa (isteğe bağlı)',
              ),
            ),
            const SizedBox(height: 20),
            FilledButton(
              key: const Key('quote-save'),
              onPressed: _saving ? null : _save,
              child: const Text('Deftere ekle'),
            ),
          ],
        ),
      ),
    );
  }
}
