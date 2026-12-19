import 'package:material_ui/material_ui.dart';

import '../../models/book.dart';

/// İnternetsiz ya da aramada bulunamayan kitaplar için elle ekleme penceresi.
/// Metin denetleyicileri pencerenin kendi State'inde yaşar; böylece pencere
/// kapanırken (animasyon sürerken) erken serbest bırakılmazlar.
class ManualBookDialog extends StatefulWidget {
  const ManualBookDialog({super.key, this.title = 'Kitabı elle ekle'});

  final String title;

  @override
  State<ManualBookDialog> createState() => _ManualBookDialogState();
}

class _ManualBookDialogState extends State<ManualBookDialog> {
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
      title: Text(widget.title),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _title,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Kitap adı'),
              validator: (v) =>
                  (v ?? '').trim().isEmpty ? 'Kitap adını yaz.' : null,
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _author,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Yazar (isteğe bağlı)',
              ),
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _pages,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Sayfa sayısı (isteğe bağlı)',
              ),
              validator: (v) {
                if ((v ?? '').trim().isEmpty) return null;
                final n = int.tryParse(v!.trim());
                return n == null || n <= 0 || n > 10000
                    ? 'Geçerli bir sayı gir.'
                    : null;
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Vazgeç'),
        ),
        TextButton(
          onPressed: () {
            if (!_formKey.currentState!.validate()) return;
            Navigator.pop(
              context,
              BookSearchResult(
                title: _title.text.trim(),
                authors: _author.text.trim().isEmpty
                    ? const []
                    : [_author.text.trim()],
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
