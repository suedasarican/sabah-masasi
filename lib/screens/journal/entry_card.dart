import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/date_utils.dart';
import '../../core/theme.dart';
import '../../models/journal_entry.dart';
import '../../state/journal_provider.dart';
import '../../widgets/app_art.dart';
import 'journal_detail_screen.dart';
import 'journal_photo.dart';
import 'notebook.dart';

/// "Bugün • 22 Aralık Salı, 21:05"
String entryDateLabel(DateTime at, {DateTime? now}) {
  final today = dateOnly(now ?? DateTime.now());
  final day = dateOnly(at);
  final date = DateFormat(
    day.year == today.year ? 'd MMMM EEEE, HH:mm' : 'd MMMM y EEEE, HH:mm',
    'tr_TR',
  ).format(at);
  if (day == today) return 'Bugün • $date';
  if (day == DateTime(today.year, today.month, today.day - 1)) {
    return 'Dün • $date';
  }
  return date;
}

/// Sayfaya özgü ama değişmeyen süsleme seçimi.
int entrySeed(JournalEntry e) =>
    e.id.codeUnits.fold(7, (h, c) => (h * 31 + c) & 0xffffff);

/// Arama, favori ve takvim listelerinde yazının özeti: defterden ayrı
/// duran, bantlanmış bir kâğıt.
class EntryCard extends StatelessWidget {
  const EntryCard({super.key, required this.entry, this.onTag});

  final JournalEntry entry;

  final void Function(String tag)? onTag;

  @override
  Widget build(BuildContext context) {
    final seed = entrySeed(entry);
    final dotted = seed.isEven;
    return NotebookPage(
      pattern: dotted ? PagePattern.dotted : PagePattern.plain,
      bound: false,
      tape: seed % 3 != 0 ? Paper.tapes[seed % Paper.tapes.length] : null,
      tapeAlignment: 0.05,
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => JournalDetailScreen(entryId: entry.id),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 10,
                    runSpacing: 6,
                    children: [
                      Text(
                        '${entryDateLabel(entry.createdAt)}\n${entry.sourceLabel}',
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 13,
                        ),
                      ),
                      if (entry.moodLabels.isNotEmpty) MoodSlip(entry: entry),
                    ],
                  ),
                ),
              ),
              FavoriteButton(entry: entry),
            ],
          ),
          if (entry.title.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              entry.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontSize: 20),
            ),
          ],
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: entry.text.isEmpty
                    ? const SizedBox.shrink()
                    : Ruled.lines(
                        context,
                        visible: !dotted,
                        child: Text(
                          entry.text,
                          maxLines: 4,
                          overflow: TextOverflow.ellipsis,
                          strutStyle: Ruled.strut,
                          style: Ruled.style,
                        ),
                      ),
              ),
              if (entry.photos.isNotEmpty) ...[
                const SizedBox(width: 12),
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: JournalPhoto(
                    entry.photos.first,
                    size: 78,
                    angle: 0.05,
                  ),
                ),
              ],
            ],
          ),
          if (entry.tags.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final t in entry.tags)
                    TagPill(t, onTap: onTag == null ? null : () => onTag!(t)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class FavoriteButton extends StatelessWidget {
  const FavoriteButton({super.key, required this.entry});

  final JournalEntry entry;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      key: ValueKey('favorite-${entry.id}'),
      tooltip: entry.favorite ? 'Favorilerden çıkar' : 'Favorilere ekle',
      icon: Icon(
        entry.favorite ? Icons.favorite : Icons.favorite_border,
        color: entry.favorite ? AppColors.terracotta : AppColors.coffee,
      ),
      onPressed: () => context.read<JournalProvider>().toggleFavorite(entry.id),
    );
  }
}

/// Sayfanın duyguları; [taped] ise hafif eğik bir kâğıt parçasında.
class MoodSlip extends StatelessWidget {
  const MoodSlip({super.key, required this.entry, this.taped = false});

  final JournalEntry entry;
  final bool taped;

  @override
  Widget build(BuildContext context) {
    final moods = entry.moodLabels;
    if (moods.isEmpty) return const SizedBox.shrink();
    final text = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ArtIcon(moods.first.art, size: 22),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            moods.map((m) => m.label).join(' & '),
            style: const TextStyle(fontSize: 13, color: AppColors.espresso),
          ),
        ),
      ],
    );
    if (!taped) return text;
    return Transform.rotate(
      angle: 0.035,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: Paper.slip,
          borderRadius: BorderRadius.circular(2),
          boxShadow: [
            BoxShadow(
              color: Paper.shadow.withValues(alpha: 0.2),
              blurRadius: 3,
              offset: const Offset(0, 1.5),
            ),
          ],
        ),
        child: text,
      ),
    );
  }
}
