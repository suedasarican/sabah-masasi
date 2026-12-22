import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../models/quote.dart';
import '../../state/quote_provider.dart';
import 'quote_editor.dart';

/// Alıntı defteri: okunan kitaplardan saklanan cümleler.
class QuotesScreen extends StatefulWidget {
  const QuotesScreen({super.key});

  @override
  State<QuotesScreen> createState() => _QuotesScreenState();
}

class _QuotesScreenState extends State<QuotesScreen> {
  /// Süzülen kitap adı; null ise tüm alıntılar.
  String? _book;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<QuoteProvider>();
    final titles = provider.bookTitles;
    // Süzülen kitabın alıntısı kalmadıysa tümüne dön.
    final book = titles.contains(_book) ? _book : null;
    final quotes = book == null ? provider.quotes : provider.forBook(book);

    return Scaffold(
      appBar: AppBar(title: const Text('Alıntı defteri')),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('quotes-add'),
        heroTag: 'quotes-fab',
        backgroundColor: AppColors.espresso,
        foregroundColor: AppColors.paper,
        onPressed: () => showQuoteEditor(context),
        icon: const Icon(Icons.edit_outlined),
        label: const Text('Alıntı ekle'),
      ),
      body: provider.quotes.isEmpty
          ? const _Empty()
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 104),
              children: [
                if (titles.length > 1) ...[
                  SizedBox(
                    height: 40,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        _filter('Tümü', book == null, () {
                          setState(() => _book = null);
                        }),
                        for (final t in titles)
                          _filter(t, book == t, () {
                            setState(() => _book = t);
                          }),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                Padding(
                  padding: const EdgeInsets.only(left: 4, bottom: 10),
                  child: Text(
                    '${quotes.length} alıntı',
                    style: const TextStyle(
                      fontSize: 12,
                      letterSpacing: 0.4,
                      fontWeight: FontWeight.w700,
                      color: AppColors.muted,
                    ),
                  ),
                ),
                for (final q in quotes) ...[
                  _QuoteCard(quote: q, onDelete: () => _confirmDelete(q)),
                  const SizedBox(height: 12),
                ],
              ],
            ),
    );
  }

  Widget _filter(String label, bool selected, VoidCallback onTap) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: ChoiceChip(
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      onSelected: (_) => onTap(),
    ),
  );

  Future<void> _confirmDelete(Quote q) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Alıntı silinsin mi?'),
        content: Text(
          q.text,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontStyle: FontStyle.italic),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Vazgeç'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sil'),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      await context.read<QuoteProvider>().remove(q.id);
    }
  }
}

class _QuoteCard extends StatelessWidget {
  const _QuoteCard({required this.quote, required this.onDelete});

  final Quote quote;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onLongPress: onDelete,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Tipografik açılış tırnağı
              const Text(
                '\u201C',
                style: TextStyle(
                  fontFamily: AppFonts.serif,
                  fontSize: 48,
                  height: 0.9,
                  color: AppColors.latte,
                ),
              ),
              Text(
                quote.text,
                style: const TextStyle(
                  fontFamily: AppFonts.serif,
                  fontStyle: FontStyle.italic,
                  fontSize: 18,
                  height: 1.5,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 14),
              Container(width: 28, height: 1.5, color: AppColors.latte),
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          quote.bookTitle,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                            color: AppColors.espresso,
                          ),
                        ),
                        if (quote.author.isNotEmpty)
                          Text(
                            quote.author,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.muted,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if (quote.page != null)
                        Text(
                          's. ${quote.page}',
                          style: const TextStyle(
                            fontFamily: AppFonts.serif,
                            fontSize: 13,
                            color: AppColors.coffee,
                          ),
                        ),
                      Text(
                        DateFormat('d MMM y', 'tr_TR').format(quote.createdAt),
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(36),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              '\u201C',
              style: TextStyle(
                fontFamily: AppFonts.serif,
                fontSize: 96,
                height: 0.8,
                color: AppColors.latte,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Defterin henüz boş',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            const Text(
              'Okurken seni durduran bir cümle olursa buraya yaz. '
              'Okuma bloğunun sonunda ya da kitabın sayfasından da ekleyebilirsin.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.muted, height: 1.45),
            ),
          ],
        ),
      ),
    );
  }
}
