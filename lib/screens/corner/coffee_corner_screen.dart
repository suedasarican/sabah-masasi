import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/date_utils.dart';
import '../../core/theme.dart';
import '../../data/cups.dart';
import '../../data/morning_map.dart';
import '../../models/book.dart';
import '../../state/cup_provider.dart';
import '../../state/journal_provider.dart';
import '../../state/library_provider.dart';
import '../../state/routine_provider.dart';
import '../../widgets/cup_art.dart';
import '../../widgets/dot_paper.dart';
import 'day_sheet.dart';

enum _View { month, year }

const _weekdays = ['Pt', 'Sa', 'Ça', 'Pe', 'Cu', 'Ct', 'Pz'];

/// Kahve köşesi: her sabahın fincanı bir defter sayfasında birikir.
/// Ay ve yıl görünümüyle sabah haritası, altında fincan rafı.
class CoffeeCornerScreen extends StatefulWidget {
  const CoffeeCornerScreen({super.key});

  @override
  State<CoffeeCornerScreen> createState() => _CoffeeCornerScreenState();
}

class _CoffeeCornerScreenState extends State<CoffeeCornerScreen> {
  _View _view = _View.month;
  late DateTime _month;
  late int _year;

  @override
  void initState() {
    super.initState();
    final now = context.read<RoutineProvider>().now;
    _month = DateTime(now.year, now.month);
    _year = now.year;
  }

  @override
  Widget build(BuildContext context) {
    final routine = context.watch<RoutineProvider>();
    final today = dateOnly(routine.now);
    final finished = context
        .watch<LibraryProvider>()
        .byStatus(BookStatus.finished)
        .length;
    final cups = context.watch<CupProvider>();
    final progress = CupProgress.from(
      routine.sessions,
      finishedBooks: finished,
    );
    final cup = cups.effective(progress);
    final map = MorningMap(routine.sessions);
    final stats = routine.stats;

    return Scaffold(
      appBar: AppBar(title: const Text('Kahve köşesi')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 40),
        children: [
          _Header(
            cup: cup,
            coffee: coffeeForMood(map.of(today)?.mood),
            steaming: stats.doneToday,
            mornings: _allMornings(routine),
            bestStreak: stats.bestStreak,
          ),
          const SizedBox(height: 18),
          Center(
            child: SegmentedButton<_View>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: _View.month, label: Text('Ay')),
                ButtonSegment(value: _View.year, label: Text('Yıl')),
              ],
              selected: {_view},
              onSelectionChanged: (s) => setState(() => _view = s.first),
            ),
          ),
          const SizedBox(height: 14),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: _view == _View.month
                ? _MonthPage(
                    key: const ValueKey('month'),
                    month: _month,
                    today: today,
                    map: map,
                    cup: cup,
                    onShift: (delta) => setState(
                      () =>
                          _month = DateTime(_month.year, _month.month + delta),
                    ),
                    onDay: (mark) => _openDay(mark, cup),
                  )
                : _YearPage(
                    key: const ValueKey('year'),
                    year: _year,
                    today: today,
                    map: map,
                    onShift: (delta) => setState(() => _year += delta),
                  ),
          ),
          const SizedBox(height: 28),
          _Shelf(progress: progress, selected: cup),
        ],
      ),
    );
  }

  int _allMornings(RoutineProvider routine) =>
      routine.sessions.map((s) => dayKey(s.startedAt)).toSet().length;

  void _openDay(DayMark mark, CupStyle cup) {
    final key = dayKey(mark.day);
    final entries = context
        .read<JournalProvider>()
        .entries
        .where((e) => dayKey(e.createdAt) == key && e.text.isNotEmpty)
        .toList();
    showDaySheet(
      context,
      mark: mark,
      cup: cup,
      // Günün ilk yazısı (liste yeniden eskiye sıralı).
      journalLine: entries.isEmpty ? null : entries.last.text.trim(),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.cup,
    required this.coffee,
    required this.steaming,
    required this.mornings,
    required this.bestStreak,
  });

  final CupStyle cup;
  final Color coffee;
  final bool steaming;
  final int mornings;
  final int bestStreak;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        children: [
          CupArt(style: cup, size: 84, coffee: coffee, steam: steaming),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'MASADAKİ FİNCAN',
                  style: TextStyle(
                    fontSize: 11,
                    letterSpacing: 1.6,
                    fontWeight: FontWeight.w700,
                    color: AppColors.muted,
                  ),
                ),
                const SizedBox(height: 2),
                Text(cup.title, style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 4),
                Text(
                  mornings == 0
                      ? 'İlk fincanın ilk seansınla rafa gelecek.'
                      : '$mornings sabah biriktirdin · en uzun seri $bestStreak gün',
                  style: const TextStyle(color: AppColors.muted, fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Ay ve yıl sayfalarının üstündeki ‹ başlık › satırı.
class _PageNav extends StatelessWidget {
  const _PageNav({
    required this.title,
    required this.prevKey,
    required this.nextKey,
    required this.onPrev,
    required this.onNext,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final Key prevKey, nextKey;
  final VoidCallback onPrev;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(
          key: prevKey,
          tooltip: 'Önceki',
          onPressed: onPrev,
          icon: const Icon(Icons.chevron_left),
        ),
        Expanded(
          child: Column(
            children: [
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: AppFonts.serif,
                  fontSize: 21,
                  fontWeight: FontWeight.w600,
                  color: AppColors.ink,
                ),
              ),
              if (subtitle != null)
                Text(
                  subtitle!,
                  style: const TextStyle(color: AppColors.muted, fontSize: 12),
                ),
            ],
          ),
        ),
        IconButton(
          key: nextKey,
          tooltip: 'Sonraki',
          onPressed: onNext,
          icon: const Icon(Icons.chevron_right),
        ),
      ],
    );
  }
}

class _MonthPage extends StatelessWidget {
  const _MonthPage({
    super.key,
    required this.month,
    required this.today,
    required this.map,
    required this.cup,
    required this.onShift,
    required this.onDay,
  });

  final DateTime month;
  final DateTime today;
  final MorningMap map;
  final CupStyle cup;
  final ValueChanged<int> onShift;
  final ValueChanged<DayMark> onDay;

  @override
  Widget build(BuildContext context) {
    final grid = map.monthGrid(month.year, month.month);
    final count = grid.whereType<DateTime>().where((d) => map.of(d) != null);
    final isCurrent = month.year == today.year && month.month == today.month;
    final title = DateFormat('MMMM y', 'tr_TR').format(month);

    return DotPaper(
      padding: const EdgeInsets.fromLTRB(8, 10, 8, 18),
      child: Column(
        children: [
          _PageNav(
            title: '${title[0].toUpperCase()}${title.substring(1)}',
            subtitle: count.isEmpty
                ? 'Henüz fincan yok'
                : '${count.length} fincan',
            prevKey: const Key('month-prev'),
            nextKey: const Key('month-next'),
            onPrev: () => onShift(-1),
            onNext: isCurrent ? null : () => onShift(1),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              for (final w in _weekdays)
                Expanded(
                  child: Text(
                    w,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                      color: AppColors.muted,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          LayoutBuilder(
            builder: (context, c) {
              final cell = c.maxWidth / 7;
              return Column(
                children: [
                  for (var r = 0; r < grid.length; r += 7)
                    Row(
                      children: [
                        for (final day in grid.sublist(r, r + 7))
                          SizedBox(
                            width: cell,
                            height: cell * 1.08,
                            child: day == null
                                ? null
                                : _DayCell(
                                    day: day,
                                    mark: map.of(day),
                                    cup: cup,
                                    isToday: day == today,
                                    isFuture: day.isAfter(today),
                                    size: cell,
                                    onTap: onDay,
                                  ),
                          ),
                      ],
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 14),
          const _MoodLegend(),
        ],
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.mark,
    required this.cup,
    required this.isToday,
    required this.isFuture,
    required this.size,
    required this.onTap,
  });

  final DateTime day;
  final DayMark? mark;
  final CupStyle cup;
  final bool isToday;
  final bool isFuture;
  final double size;
  final ValueChanged<DayMark> onTap;

  @override
  Widget build(BuildContext context) {
    final number = Text(
      '${day.day}',
      style: TextStyle(
        fontSize: 10,
        fontWeight: isToday ? FontWeight.w800 : FontWeight.w600,
        color: isToday
            ? AppColors.terracotta
            : (isFuture
                  ? AppColors.latte
                  : AppColors.muted.withValues(alpha: 0.85)),
      ),
    );

    Widget center;
    if (mark != null) {
      center = CupArt(
        style: cup,
        size: size * 0.74,
        coffee: coffeeForMood(mark!.mood),
      );
    } else {
      center = Container(
        width: 5,
        height: 5,
        decoration: BoxDecoration(
          color: isFuture ? AppColors.foam : AppColors.latte,
          shape: BoxShape.circle,
        ),
      );
    }

    Widget cell = Stack(
      children: [
        Positioned(left: 5, top: 2, child: number),
        Positioned.fill(top: 8, child: Center(child: center)),
      ],
    );
    if (isToday) {
      cell = Padding(
        padding: const EdgeInsets.all(2),
        child: InkRing(child: cell),
      );
    }

    final label = DateFormat('d MMMM', 'tr_TR').format(day);
    if (mark == null) {
      return Semantics(label: label, child: cell);
    }
    return Semantics(
      button: true,
      label: '$label, sabah seansı',
      child: InkWell(
        key: Key('day-${dayKey(day)}'),
        borderRadius: BorderRadius.circular(12),
        onTap: () => onTap(mark!),
        child: cell,
      ),
    );
  }
}

class _MoodLegend extends StatelessWidget {
  const _MoodLegend();

  @override
  Widget build(BuildContext context) {
    const caption = TextStyle(fontSize: 11, color: AppColors.muted);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Column(
        children: [
          Row(
            children: [
              const Text('Yorgun', style: caption),
              const SizedBox(width: 8),
              Expanded(
                child: Container(
                  height: 6,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(3),
                    gradient: LinearGradient(
                      colors: [coffeeForMood(1), coffeeForMood(5)],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              const Text('Harika', style: caption),
            ],
          ),
          const SizedBox(height: 4),
          const Text('Kahvenin tonu o sabahki ruh hâlin', style: caption),
        ],
      ),
    );
  }
}

class _YearPage extends StatelessWidget {
  const _YearPage({
    super.key,
    required this.year,
    required this.today,
    required this.map,
    required this.onShift,
  });

  final int year;
  final DateTime today;
  final MorningMap map;
  final ValueChanged<int> onShift;

  @override
  Widget build(BuildContext context) {
    final summary = map.year(year);
    final busiest = summary.busiestWeekday;
    return DotPaper(
      padding: const EdgeInsets.fromLTRB(8, 10, 8, 18),
      child: Column(
        children: [
          _PageNav(
            title: '$year',
            prevKey: const Key('year-prev'),
            nextKey: const Key('year-next'),
            onPrev: () => onShift(-1),
            onNext: year >= today.year ? null : () => onShift(1),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: LayoutBuilder(
              builder: (context, c) {
                const gap = 14.0;
                final w = (c.maxWidth - gap * 2) / 3;
                return Wrap(
                  spacing: gap,
                  runSpacing: 16,
                  children: [
                    for (var m = 1; m <= 12; m++)
                      SizedBox(
                        width: w,
                        child: _MiniMonth(
                          year: year,
                          month: m,
                          today: today,
                          map: map,
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 18),
          const Divider(height: 1, indent: 12, endIndent: 12),
          const SizedBox(height: 14),
          Row(
            children: [
              _Figure(
                value: '${summary.mornings}',
                valueKey: const Key('year-mornings'),
                label: 'sabah',
              ),
              _Figure(
                value: '${summary.bestStreak} gün',
                label: 'en uzun seri',
              ),
              _Figure(
                value: busiest == null
                    ? '—'
                    : DateFormat(
                        'EEEE',
                        'tr_TR',
                      ).format(DateTime(2024, 1, busiest)),
                label: 'en sık gün',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniMonth extends StatelessWidget {
  const _MiniMonth({
    required this.year,
    required this.month,
    required this.today,
    required this.map,
  });

  final int year, month;
  final DateTime today;
  final MorningMap map;

  @override
  Widget build(BuildContext context) {
    final grid = map.monthGrid(year, month);
    final name = DateFormat('MMMM', 'tr_TR').format(DateTime(year, month));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          name,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: AppColors.coffee,
          ),
        ),
        const SizedBox(height: 4),
        LayoutBuilder(
          builder: (context, c) {
            final cell = c.maxWidth / 7;
            return Wrap(
              children: [
                for (final day in grid)
                  SizedBox(
                    width: cell,
                    height: cell,
                    child: day == null ? null : Center(child: _bean(day, cell)),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _bean(DateTime day, double cell) {
    final mark = map.of(day);
    final isToday = day == today;
    final d = cell * 0.66;
    return Container(
      width: d,
      height: d,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: mark != null
            ? coffeeForMood(mark.mood)
            : (day.isAfter(today)
                  ? AppColors.foam.withValues(alpha: 0.45)
                  : AppColors.foam),
        border: isToday
            ? Border.all(color: AppColors.terracotta, width: 1.2)
            : null,
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure({required this.value, required this.label, this.valueKey});

  final String value;
  final String label;
  final Key? valueKey;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            key: valueKey,
            style: const TextStyle(
              fontFamily: AppFonts.serif,
              fontSize: 19,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
          Text(
            label,
            style: const TextStyle(fontSize: 11, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}

/// Fincan rafı: üçerli raflar, kazanılmamış fincanlar silüet hâlinde.
class _Shelf extends StatelessWidget {
  const _Shelf({required this.progress, required this.selected});

  final CupProgress progress;
  final CupStyle selected;

  @override
  Widget build(BuildContext context) {
    const all = CupStyle.values;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Text(
                  'Raf',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ),
              Text(
                '${progress.unlocked.length} / ${all.length} fincan',
                style: const TextStyle(
                  color: AppColors.muted,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            'Fincanlar sabah alışkanlıklarınla kazanılır. Birine dokun, masana koy.',
            style: TextStyle(
              color: AppColors.muted,
              fontSize: 13,
              height: 1.35,
            ),
          ),
        ),
        const SizedBox(height: 18),
        for (var i = 0; i < all.length; i += 3) ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final cup in all.sublist(i, (i + 3).clamp(0, all.length)))
                Expanded(
                  child: _ShelfCup(
                    cup: cup,
                    unlocked: progress.isUnlocked(cup),
                    selected: cup == selected,
                  ),
                ),
            ],
          ),
          const _Plank(),
          const SizedBox(height: 22),
        ],
      ],
    );
  }
}

class _Plank extends StatelessWidget {
  const _Plank();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          height: 7,
          decoration: BoxDecoration(
            color: AppColors.latte,
            borderRadius: BorderRadius.circular(2),
            border: const Border(
              bottom: BorderSide(color: AppColors.coffee, width: 1.5),
            ),
          ),
        ),
        // Rafın altına düşen yumuşak gölge
        Container(
          height: 8,
          margin: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                AppColors.espresso.withValues(alpha: 0.12),
                AppColors.espresso.withValues(alpha: 0),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ShelfCup extends StatelessWidget {
  const _ShelfCup({
    required this.cup,
    required this.unlocked,
    required this.selected,
  });

  final CupStyle cup;
  final bool unlocked;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      key: Key('cup-${cup.name}'),
      borderRadius: BorderRadius.circular(14),
      onTap: () => _showCup(context),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 6, 4, 0),
        child: Column(
          children: [
            Text(
              unlocked ? cup.title : cup.condition,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                height: 1.25,
                fontWeight: unlocked ? FontWeight.w700 : FontWeight.w500,
                color: unlocked ? AppColors.ink : AppColors.muted,
              ),
            ),
            const SizedBox(height: 4),
            SizedBox(
              height: 16,
              child: selected
                  ? Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      decoration: BoxDecoration(
                        color: AppColors.sageLight,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        'Masada',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.sageDark,
                        ),
                      ),
                    )
                  : null,
            ),
            const SizedBox(height: 2),
            CupArt(style: cup, size: 70, locked: !unlocked),
          ],
        ),
      ),
    );
  }

  void _showCup(BuildContext context) {
    final provider = context.read<CupProvider>();
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: AppColors.paper,
      builder: (sheet) => SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CupArt(
                  style: cup,
                  size: 132,
                  locked: !unlocked,
                  steam: selected,
                ),
                const SizedBox(height: 12),
                Text(cup.title, style: Theme.of(sheet).textTheme.headlineSmall),
                const SizedBox(height: 4),
                Text(
                  unlocked ? 'Kazanıldı · ${cup.condition}' : cup.condition,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.muted),
                ),
                const SizedBox(height: 20),
                if (!unlocked)
                  const Text(
                    'Henüz rafta değil',
                    style: TextStyle(
                      color: AppColors.coffee,
                      fontWeight: FontWeight.w700,
                    ),
                  )
                else if (selected)
                  const Text(
                    'Şu an masanda',
                    style: TextStyle(
                      color: AppColors.sageDark,
                      fontWeight: FontWeight.w800,
                    ),
                  )
                else
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () {
                        provider.select(cup);
                        Navigator.pop(sheet);
                      },
                      child: const Text('Bunu kullan'),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
