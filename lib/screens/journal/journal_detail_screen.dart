import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/date_utils.dart';
import '../../core/theme.dart';
import '../../models/daily_plan.dart';
import '../../models/journal_entry.dart';
import '../../state/journal_provider.dart';
import 'entry_card.dart';
import 'journal_editor_screen.dart';
import 'journal_lock.dart';
import 'journal_photo.dart';
import 'notebook.dart';

/// Bir günlük sayfasının tamamı.
class JournalDetailScreen extends StatelessWidget {
  const JournalDetailScreen({super.key, required this.entryId});

  final String entryId;

  Future<void> _delete(BuildContext context, JournalEntry entry) async {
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
    if (ok != true || !context.mounted) return;
    final journal = context.read<JournalProvider>();
    Navigator.pop(context);
    await journal.remove(entry.id);
  }

  @override
  Widget build(BuildContext context) {
    final entry = context.watch<JournalProvider>().byId(entryId);
    // Silinirken, sayfa kapanma animasyonu sürer.
    if (entry == null) return const Scaffold();
    return JournalGate(
      child: Scaffold(
        appBar: AppBar(
          actions: [
            FavoriteButton(entry: entry),
            IconButton(
              tooltip: 'Düzenle',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => JournalEditorScreen(entry: entry),
                ),
              ),
            ),
            IconButton(
              tooltip: 'Sayfayı sil',
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _delete(context, entry),
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(10, 4, 10, 32),
          children: [
            NotebookPage(
              hasCover: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${entryDateLabel(entry.createdAt)}\n${entry.sourceLabel}',
                    style: const TextStyle(color: AppColors.muted),
                  ),
                  if (entry.moodLabels.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    MoodSlip(entry: entry, taped: true),
                  ],
                  if (entry.title.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Text(
                      entry.title,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                  ],
                  if (entry.prompt != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      entry.prompt!,
                      style: const TextStyle(
                        fontFamily: AppFonts.serif,
                        fontStyle: FontStyle.italic,
                        color: AppColors.coffee,
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Ruled.lines(
                    context,
                    minLines: 8,
                    child: SelectableText(
                      entry.text,
                      strutStyle: Ruled.strut,
                      style: Ruled.style,
                    ),
                  ),
                  if (entry.photos.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    Wrap(
                      spacing: 14,
                      runSpacing: 14,
                      children: [
                        for (final (i, p) in entry.photos.indexed)
                          JournalPhoto(
                            p,
                            size: 116,
                            angle: i.isEven ? -0.03 : 0.03,
                            openable: true,
                          ),
                      ],
                    ),
                  ],
                  if (entry.tags.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [for (final t in entry.tags) TagPill(t)],
                    ),
                  ],
                  const SizedBox(height: 12),
                  Text(
                    '${entry.wordCount} kelime',
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            DayAnswer(day: dayKey(entry.createdAt)),
          ],
        ),
      ),
    );
  }
}

/// O gün seansta cevaplanan "günün sorusu"; cevap yoksa yer kaplamaz.
class DayAnswer extends StatefulWidget {
  const DayAnswer({super.key, required this.day});

  final String day;

  @override
  State<DayAnswer> createState() => _DayAnswerState();
}

class _DayAnswerState extends State<DayAnswer> {
  late Future<DailyPlan?> _plan = _load();

  Future<DailyPlan?> _load() =>
      context.read<JournalProvider>().answeredPlan(widget.day);

  @override
  void didUpdateWidget(DayAnswer old) {
    super.didUpdateWidget(old);
    // Aynı günün cevabı da seansta değişmiş olabilir.
    _plan = _load();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<DailyPlan?>(
      future: _plan,
      builder: (context, snapshot) {
        final plan = snapshot.data;
        if (plan == null) return const SizedBox.shrink();
        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 10),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Paper.slip,
            borderRadius: BorderRadius.circular(4),
            boxShadow: [
              BoxShadow(
                color: Paper.shadow.withValues(alpha: 0.18),
                blurRadius: 5,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Günün sorusu',
                style: TextStyle(color: AppColors.coffee, fontSize: 12),
              ),
              const SizedBox(height: 4),
              Text(
                plan.question,
                style: const TextStyle(
                  fontFamily: AppFonts.serif,
                  fontStyle: FontStyle.italic,
                ),
              ),
              const SizedBox(height: 8),
              Text(plan.answer, style: const TextStyle(height: 1.5)),
            ],
          ),
        );
      },
    );
  }
}
