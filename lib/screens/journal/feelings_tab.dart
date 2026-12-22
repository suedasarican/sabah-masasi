import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/date_utils.dart';
import '../../core/theme.dart';
import '../../models/journal_entry.dart';
import '../../state/journal_provider.dart';
import '../../widgets/app_art.dart';
import '../../widgets/common.dart';
import 'entry_card.dart';
import 'journal_detail_screen.dart';

/// Duygu takvimi: her günün duygusu, seçilen günün sayfaları ve ayın dağılımı.
class FeelingsTab extends StatefulWidget {
  const FeelingsTab({super.key, required this.onMood, required this.onOpenDay});

  /// Dağılımdaki bir duyguya dokununca o duygunun sayfaları listelenir.
  final void Function(String label) onMood;

  /// Seçilen günün defterdeki sayfasını açar.
  final void Function(String day) onOpenDay;

  @override
  State<FeelingsTab> createState() => _FeelingsTabState();
}

class _FeelingsTabState extends State<FeelingsTab>
    with AutomaticKeepAliveClientMixin {
  DateTime _selected = dateOnly(DateTime.now());
  late DateTime _month = DateTime(_selected.year, _selected.month);

  @override
  bool get wantKeepAlive => true;

  void _move(int months) =>
      setState(() => _month = DateTime(_month.year, _month.month + months));

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final journal = context.watch<JournalProvider>();
    final byDay = <String, List<JournalEntry>>{};
    for (final e in journal.entries) {
      byDay.putIfAbsent(dayKey(e.createdAt), () => []).add(e);
    }
    final today = dateOnly(DateTime.now());
    final counts = <String, ({AppArt art, int count})>{};
    for (final e in byDay.values.expand((l) => l)) {
      if (e.createdAt.year != _month.year ||
          e.createdAt.month != _month.month) {
        continue;
      }
      for (final m in e.moodLabels) {
        counts[m.label] = (
          art: m.art,
          count: (counts[m.label]?.count ?? 0) + 1,
        );
      }
    }
    final ranked = counts.entries.toList()
      ..sort((a, b) => b.value.count.compareTo(a.value.count));
    final ofDay = byDay[dayKey(_selected)] ?? const [];
    final hasPage =
        ofDay.isNotEmpty ||
        _selected == today ||
        journal.answers.containsKey(dayKey(_selected));

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      children: [
        SectionCard(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 14),
          child: Column(
            children: [
              Row(
                children: [
                  IconButton(
                    tooltip: 'Önceki ay',
                    icon: const Icon(Icons.chevron_left),
                    onPressed: () => _move(-1),
                  ),
                  Expanded(
                    child: Text(
                      DateFormat('MMMM y', 'tr_TR').format(_month),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Sonraki ay',
                    icon: const Icon(Icons.chevron_right),
                    onPressed:
                        _month.isBefore(DateTime(today.year, today.month))
                        ? () => _move(1)
                        : null,
                  ),
                ],
              ),
              _calendar(byDay, today),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: Text(
                DateFormat('d MMMM EEEE', 'tr_TR').format(_selected),
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            if (hasPage)
              TextButton(
                key: const Key('open-day'),
                onPressed: () => widget.onOpenDay(dayKey(_selected)),
                child: const Text('Defterde aç'),
              ),
          ],
        ),
        const SizedBox(height: 10),
        DayAnswer(day: dayKey(_selected)),
        if (ofDay.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text(
              'Bu gün için yazılmış sayfa yok.',
              style: TextStyle(color: AppColors.muted),
            ),
          ),
        for (final e in ofDay)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: EntryCard(key: ValueKey('day-${e.id}'), entry: e),
          ),
        const SizedBox(height: 18),
        SectionCard(
          title: 'Bu ayın duyguları',
          child: ranked.isEmpty
              ? const Text(
                  'Sayfalarına duygu ekledikçe burada bir dağılım oluşur.',
                  style: TextStyle(color: AppColors.muted),
                )
              : Column(
                  children: [
                    for (final e in ranked)
                      _MoodBar(
                        label: e.key,
                        art: e.value.art,
                        count: e.value.count,
                        max: ranked.first.value.count,
                        onTap: () => widget.onMood(e.key),
                      ),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _calendar(Map<String, List<JournalEntry>> byDay, DateTime today) {
    final offset = _month.weekday - 1;
    final days = DateTime(_month.year, _month.month + 1, 0).day;
    final weeks = ((offset + days) / 7).ceil();
    const header = ['Pt', 'Sa', 'Ça', 'Pe', 'Cu', 'Ct', 'Pz'];
    return Column(
      children: [
        Row(
          children: [
            for (final d in header)
              Expanded(
                child: Text(
                  d,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.muted, fontSize: 12),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        for (var w = 0; w < weeks; w++)
          Row(
            children: [
              for (var d = 0; d < 7; d++)
                Expanded(
                  child: _day(w * 7 + d - offset + 1, days, byDay, today),
                ),
            ],
          ),
      ],
    );
  }

  Widget _day(
    int day,
    int days,
    Map<String, List<JournalEntry>> byDay,
    DateTime today,
  ) {
    if (day < 1 || day > days) return const SizedBox(height: 48);
    final date = DateTime(_month.year, _month.month, day);
    final entries = byDay[dayKey(date)] ?? const <JournalEntry>[];
    final moods = entries.expand((e) => e.moodLabels);
    final selected = date == _selected;
    final future = date.isAfter(today);
    return Semantics(
      button: !future,
      selected: selected,
      label:
          '${DateFormat('d MMMM', 'tr_TR').format(date)}, '
          '${entries.length} sayfa'
          '${moods.isEmpty ? '' : ', ${moods.first.label}'}',
      excludeSemantics: true,
      child: InkWell(
        key: ValueKey('day-$day'),
        borderRadius: BorderRadius.circular(12),
        onTap: future ? null : () => setState(() => _selected = date),
        child: Container(
          height: 48,
          margin: const EdgeInsets.all(1),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: selected
                ? AppColors.sageLight
                : entries.isEmpty
                ? null
                : AppColors.cream,
            border: date == today ? Border.all(color: AppColors.sage) : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '$day',
                textScaler: TextScaler.noScaling,
                style: TextStyle(
                  fontSize: 11,
                  color: future ? AppColors.latte : AppColors.coffee,
                ),
              ),
              if (entries.isNotEmpty)
                ArtIcon(
                  moods.isEmpty ? AppArt.pageNote : moods.first.art,
                  size: 22,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MoodBar extends StatelessWidget {
  const _MoodBar({
    required this.label,
    required this.art,
    required this.count,
    required this.max,
    required this.onTap,
  });

  final String label;
  final AppArt art;
  final int count;
  final int max;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      key: ValueKey('mood-bar-$label'),
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(
          children: [
            SizedBox(
              width: MediaQuery.textScalerOf(context).scale(112),
              child: Row(
                children: [
                  ArtIcon(art, size: 24),
                  const SizedBox(width: 6),
                  Expanded(child: Text(label, overflow: TextOverflow.ellipsis)),
                ],
              ),
            ),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(5),
                child: LinearProgressIndicator(
                  value: count / max,
                  minHeight: 10,
                  backgroundColor: AppColors.foam,
                  color: AppColors.sage,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Text('$count'),
          ],
        ),
      ),
    );
  }
}
