import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../models/journal_entry.dart';
import '../../state/journal_provider.dart';
import '../../widgets/common.dart';
import '../../widgets/app_art.dart';

/// Serbest yazım günlüğü: sabah seanslarında yazılan sayfalar.
class JournalScreen extends StatelessWidget {
  const JournalScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final entries = context.watch<JournalProvider>().entries;
    return Scaffold(
      appBar: AppBar(title: const Text('Günlük')),
      floatingActionButton: FloatingActionButton(
        heroTag: 'journal-fab',
        tooltip: 'Yeni sayfa',
        backgroundColor: AppColors.espresso,
        foregroundColor: AppColors.paper,
        onPressed: () => Navigator.of(context)
            .push(MaterialPageRoute(builder: (_) => const _NewEntryScreen())),
        child: const Icon(Icons.edit),
      ),
      body: entries.isEmpty
          ? const EmptyState(
              art: AppArt.cooldown,
              title: 'Günlüğün henüz boş',
              message:
                  'Sabah seansının Soğuma aşamasında yazdıkların burada birikir. '
                  'İstersen şimdi de bir sayfa yazabilirsin.',
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              itemCount: entries.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, i) => _EntryCard(entry: entries[i]),
            ),
    );
  }
}

class _EntryCard extends StatelessWidget {
  const _EntryCard({required this.entry});

  final JournalEntry entry;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => _EntryDetailScreen(entry: entry)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ArtIcon(entry.mood.art, size: 30, label: entry.mood.label),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      DateFormat(
                        'd MMMM y, EEEE',
                        'tr_TR',
                      ).format(entry.createdAt),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  Text(
                    '${entry.wordCount} kelime',
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                entry.text,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontFamily: AppFonts.serif, height: 1.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EntryDetailScreen extends StatelessWidget {
  const _EntryDetailScreen({required this.entry});

  final JournalEntry entry;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(DateFormat('d MMMM y', 'tr_TR').format(entry.createdAt)),
        actions: [
          IconButton(
            tooltip: 'Sayfayı sil',
            icon: const Icon(Icons.delete_outline),
            onPressed: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Bu sayfa silinsin mi?'),
                  content: const Text('Silinen sayfa geri getirilemez.'),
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
              if (ok == true && context.mounted) {
                await context.read<JournalProvider>().remove(entry.id);
                if (context.mounted) Navigator.pop(context);
              }
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          ArtLine(
            art: entry.mood.art,
            size: 32,
            alignment: MainAxisAlignment.start,
            text:
                '${entry.mood.label} · '
                '${DateFormat('HH:mm', 'tr_TR').format(entry.createdAt)}',
            style: const TextStyle(color: AppColors.muted),
          ),
          if (entry.prompt != null) ...[
            const SizedBox(height: 12),
            Text(
              entry.prompt!,
              style: const TextStyle(
                fontFamily: AppFonts.serif,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
          const SizedBox(height: 16),
          SelectableText(
            entry.text,
            style: const TextStyle(
              fontFamily: AppFonts.serif,
              fontSize: 17,
              height: 1.7,
            ),
          ),
        ],
      ),
    );
  }
}

class _NewEntryScreen extends StatefulWidget {
  const _NewEntryScreen();

  @override
  State<_NewEntryScreen> createState() => _NewEntryScreenState();
}

class _NewEntryScreenState extends State<_NewEntryScreen> {
  final _text = TextEditingController();
  Mood _mood = Mood.ok;
  bool _saved = false;

  @override
  void initState() {
    super.initState();
    // canPop metne bağlı olduğu için yazdıkça yeniden çizilir.
    _text.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_text.text.trim().isEmpty) {
      showSnack(context, 'Boş sayfa kaydedilmez. Birkaç kelime yaz.');
      return;
    }
    await context.read<JournalProvider>().add(text: _text.text, mood: _mood);
    _saved = true;
    if (mounted) Navigator.pop(context);
  }

  Future<void> _confirmDiscard() async {
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sayfa kaydedilmedi'),
        content: const Text('Yazdıkların silinecek. Çıkmak istiyor musun?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Yazmaya devam'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sil ve çık'),
          ),
        ],
      ),
    );
    if (discard == true && mounted) {
      _saved = true;
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Yazılmış ama kaydedilmemiş bir sayfa yanlışlıkla kaybolmasın.
    return PopScope(
      canPop: _saved || _text.text.trim().isEmpty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmDiscard();
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Yeni sayfa'),
          actions: [TextButton(onPressed: _save, child: const Text('Kaydet'))],
        ),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Wrap(
              spacing: 8,
              children: [
                for (final m in Mood.values)
                  ChoiceChip(
                    avatar: ArtIcon(m.art, size: 24),
                    showCheckmark: false,
                    label: Text(m.label),
                    selected: _mood == m,
                    onSelected: (_) => setState(() => _mood = m),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _text,
              autofocus: true,
              minLines: 12,
              maxLines: null,
              textCapitalization: TextCapitalization.sentences,
              style: const TextStyle(
                fontFamily: AppFonts.serif,
                fontSize: 16,
                height: 1.6,
              ),
              decoration: const InputDecoration(
                hintText: 'Aklından geçenleri yaz…',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
