import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/date_utils.dart';
import '../../core/theme.dart';
import '../../models/daily_plan.dart';
import '../../models/journal_entry.dart';
import '../../state/journal_provider.dart';
import '../../state/routine_provider.dart';
import 'entry_card.dart';
import 'feeling_picker.dart';
import 'journal_detail_screen.dart';
import 'journal_photo.dart';
import 'notebook.dart';

/// Tek defter: her gün bir sayfadır. Sayfada günün sorusu ve cevabı,
/// altında o gün yazılanlar bulunur. Defter bugünün sayfasında açılır,
/// sağa kaydırdıkça eski günlere dönülür.
class DiaryBook extends StatefulWidget {
  const DiaryBook({
    super.key,
    required this.day,
    required this.onDay,
    required this.onPick,
    required this.onTag,
  });

  /// Açık sayfanın günü ("yyyy-MM-dd"); null ise bugün.
  final String? day;
  final void Function(String? day) onDay;

  /// Bugünün sayfasında bir duygu seçildi.
  final void Function(Feeling feeling) onPick;
  final void Function(String tag) onTag;

  /// Defterdeki günler, en yeniden eskiye. Bugünün sayfası hep vardır.
  static List<String> daysOf(JournalProvider journal, String today) => {
    today,
    ...journal.answers.keys,
    for (final e in journal.entries) dayKey(e.createdAt),
  }.toList()..sort((a, b) => b.compareTo(a));

  @override
  State<DiaryBook> createState() => _DiaryBookState();
}

class _DiaryBookState extends State<DiaryBook> {
  PageController? _pages;
  List<String> _days = const [];
  int _index = 0;

  @override
  void dispose() {
    _pages?.dispose();
    super.dispose();
  }

  /// Açık günün sırası; o günün sayfası kalmadıysa ondan önceki gün.
  int _indexOf(String? day) {
    if (day == null) return 0;
    final i = _days.indexWhere((d) => d.compareTo(day) <= 0);
    return i < 0 ? _days.length - 1 : i;
  }

  void _sync(List<String> days, String today) {
    final changed = !listEquals(days, _days);
    _days = days;
    final target = _indexOf(widget.day ?? today);
    if (_pages == null) {
      _index = target;
      _pages = PageController(initialPage: target);
    } else if (target != _index || changed) {
      _index = target;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _pages!.hasClients && _pages!.page != _index) {
          _pages!.jumpToPage(_index);
        }
      });
    }
  }

  void _turnTo(int index) {
    if (MediaQuery.disableAnimationsOf(context)) {
      _pages!.jumpToPage(index);
    } else {
      _pages!.animateToPage(
        index,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeInOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final journal = context.watch<JournalProvider>();
    final routine = context.watch<RoutineProvider>();
    final today = dayKey(routine.now);
    _sync(DiaryBook.daysOf(journal, today), today);
    final byDay = <String, List<JournalEntry>>{};
    // Gün içinde yazılanlar sayfada yazılış sırasıyla durur.
    for (final e in journal.entries.reversed) {
      byDay.putIfAbsent(dayKey(e.createdAt), () => []).add(e);
    }

    return Column(
      children: [
        _pageBar(),
        Expanded(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    const RepaintBoundary(
                      child: CustomPaint(
                        painter: NotebookPainter(
                          hasCover: true,
                          layers: {NotebookLayer.back},
                        ),
                      ),
                    ),
                    // Liste yeniden eskiye gider ve ters dizilir: eski sayfa
                    // solda kalır, çevrilirken yeni sayfanın üstüne iner.
                    PageView.builder(
                      key: const Key('diary-pages'),
                      controller: _pages,
                      reverse: true,
                      itemCount: _days.length,
                      onPageChanged: (i) {
                        setState(() => _index = i);
                        widget.onDay(_days[i] == today ? null : _days[i]);
                      },
                      itemBuilder: (context, i) => _TurningPage(
                        controller: _pages!,
                        index: i,
                        child: _DayPage(
                          key: ValueKey('page-${_days[i]}'),
                          day: _days[i],
                          entries: byDay[_days[i]] ?? const [],
                          plan: _days[i] == today
                              ? routine.todayPlan
                              : journal.answers[_days[i]],
                          isToday: _days[i] == today,
                          onPick: widget.onPick,
                          onTag: widget.onTag,
                        ),
                      ),
                    ),
                    const IgnorePointer(
                      child: RepaintBoundary(
                        child: CustomPaint(
                          painter: NotebookPainter(
                            hasCover: true,
                            layers: {NotebookLayer.rings},
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _pageBar() {
    final count = _days.length;
    return Row(
      children: [
        IconButton(
          tooltip: 'Önceki sayfa',
          icon: const Icon(Icons.chevron_left),
          onPressed: _index < count - 1 ? () => _turnTo(_index + 1) : null,
        ),
        Expanded(
          child: Text(
            'Sayfa ${count - _index} / $count',
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.muted, fontSize: 13),
          ),
        ),
        if (_index > 0)
          TextButton(
            onPressed: () => _turnTo(0),
            child: const Text('Bugüne dön'),
          ),
        IconButton(
          tooltip: 'Sonraki sayfa',
          icon: const Icon(Icons.chevron_right),
          onPressed: _index > 0 ? () => _turnTo(_index - 1) : null,
        ),
      ],
    );
  }
}

/// Sayfayı kaydırmak yerine cilt kenarından çevirir.
class _TurningPage extends StatelessWidget {
  const _TurningPage({
    required this.controller,
    required this.index,
    required this.child,
  });

  final PageController controller;
  final int index;
  final Widget child;

  /// Halkaların deliklerden geçtiği çizgi.
  static const _spine = 31.0;

  @override
  Widget build(BuildContext context) {
    final sheet = RepaintBoundary(
      child: CustomPaint(
        painter: const NotebookPainter(
          hasCover: true,
          layers: {NotebookLayer.sheet},
        ),
        child: child,
      ),
    );
    if (MediaQuery.disableAnimationsOf(context)) return sheet;
    return LayoutBuilder(
      builder: (context, constraints) => AnimatedBuilder(
        animation: controller,
        child: sheet,
        builder: (context, child) {
          var page = index.toDouble();
          if (controller.hasClients && controller.position.haveDimensions) {
            page = controller.page ?? page;
          }
          // 0: açık; 0-1: sola doğru çevriliyor; eksi: alttaki sayfa.
          final turn = (index - page).clamp(-1.0, 1.0);
          if (turn == 0) return child!;
          return Transform.translate(
            // Kaydırma etkisi geri alınır; sayfa yerinde kalır.
            offset: Offset(turn * constraints.maxWidth, 0),
            child: turn < 0
                ? child
                : Transform(
                    origin: const Offset(_spine, 0),
                    alignment: Alignment.centerLeft,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 0.0009)
                      ..rotateY(turn * math.pi / 2),
                    child: child,
                  ),
          );
        },
      ),
    );
  }
}

class _DayPage extends StatelessWidget {
  const _DayPage({
    super.key,
    required this.day,
    required this.entries,
    required this.plan,
    required this.isToday,
    required this.onPick,
    required this.onTag,
  });

  final String day;
  final List<JournalEntry> entries;
  final DailyPlan? plan;
  final bool isToday;
  final void Function(Feeling feeling) onPick;
  final void Function(String tag) onTag;

  @override
  Widget build(BuildContext context) {
    final date = dateFromKey(day);
    return Padding(
      padding: const EdgeInsets.fromLTRB(46, 18, 22, 16),
      child: SingleChildScrollView(
        // "Günlük yaz" düğmesi son satırları kapatmasın.
        padding: const EdgeInsets.only(top: 6, bottom: 76),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              DateFormat('d MMMM', 'tr_TR').format(date),
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            Text(
              '${isToday ? 'Bugün • ' : ''}'
              '${DateFormat('EEEE, y', 'tr_TR').format(date)}',
              style: const TextStyle(color: AppColors.muted, fontSize: 13),
            ),
            const SizedBox(height: 12),
            if (plan != null) _question(plan!),
            if (isToday) ...[
              const SizedBox(height: 14),
              const Text(
                'Bugün nasıl hissediyorsun?',
                style: TextStyle(
                  fontFamily: AppFonts.serif,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final f in Feeling.main)
                    Expanded(
                      child: FeelingButton(
                        key: ValueKey('today-${f.name}'),
                        feeling: f,
                        selected: entries.any((e) => e.feelings.contains(f)),
                        onTap: () => onPick(f),
                      ),
                    ),
                ],
              ),
            ],
            if (entries.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Ruled.lines(
                  context,
                  minLines: 6,
                  child: Text(
                    isToday
                        ? 'Bugünün sayfası henüz boş. Seansın sonunda yazdığın '
                              'ya da "Günlük yaz" ile eklediğin yazılar buraya '
                              'gelir.'
                        : 'Bu gün başka bir şey yazmamışsın.',
                    strutStyle: Ruled.strut,
                    style: Ruled.style.copyWith(color: AppColors.muted),
                  ),
                ),
              ),
            for (final (i, e) in entries.indexed) ...[
              SizedBox(height: i == 0 ? 12 : 4),
              if (i > 0) const Divider(color: Paper.outline, height: 20),
              _DayEntry(entry: e, onTag: onTag),
            ],
          ],
        ),
      ),
    );
  }

  Widget _question(DailyPlan plan) {
    final answered = plan.answer.trim().isNotEmpty;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: Paper.slip.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Günün sorusu',
            style: TextStyle(color: AppColors.coffee, fontSize: 12),
          ),
          const SizedBox(height: 2),
          Text(
            plan.question,
            style: const TextStyle(
              fontFamily: AppFonts.serif,
              fontStyle: FontStyle.italic,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            answered
                ? plan.answer
                : 'Sabah seansının Odaklanma aşamasında cevaplayabilirsin.',
            style: TextStyle(
              height: 1.5,
              fontSize: answered ? 15 : 13,
              color: answered ? AppColors.ink : AppColors.muted,
            ),
          ),
        ],
      ),
    );
  }
}

/// Günün sayfasındaki tek bir yazı. Dokununca düzenlemek için açılır.
class _DayEntry extends StatelessWidget {
  const _DayEntry({required this.entry, required this.onTag});

  final JournalEntry entry;
  final void Function(String tag) onTag;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: ValueKey('entry-${entry.id}'),
      behavior: HitTestBehavior.opaque,
      onTap: () => openEntry(context, entry),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 10,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      '${DateFormat('HH:mm').format(entry.createdAt)} · '
                      '${entry.sourceLabel}',
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 13,
                      ),
                    ),
                    MoodSlip(entry: entry),
                  ],
                ),
              ),
              FavoriteButton(entry: entry),
            ],
          ),
          if (entry.title.isNotEmpty)
            Text(
              entry.title,
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontSize: 19),
            ),
          if (entry.text.isNotEmpty)
            Ruled.lines(
              context,
              child: Text(
                entry.text,
                strutStyle: Ruled.strut,
                style: Ruled.style,
              ),
            ),
          if (entry.photos.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final (i, p) in entry.photos.indexed)
                    JournalPhoto(p, size: 96, angle: i.isEven ? -0.03 : 0.03),
                ],
              ),
            ),
          if (entry.tags.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final t in entry.tags) TagPill(t, onTap: () => onTag(t)),
                ],
              ),
            ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

void openEntry(BuildContext context, JournalEntry entry) =>
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => JournalDetailScreen(entryId: entry.id),
      ),
    );
