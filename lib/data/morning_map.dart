import '../core/date_utils.dart';
import '../models/session.dart';

/// Bir sabahın özeti: o günkü tüm seansların toplamı.
class DayMark {
  const DayMark({
    required this.day,
    required this.sessions,
    required this.seconds,
    required this.puzzles,
    required this.pages,
    this.mood,
    this.onPaper = false,
  });

  final DateTime day;
  final int sessions;
  final int seconds;
  final int puzzles;
  final int pages;

  /// Ruh hâli ortalaması (1-5); seçilmediyse null.
  final double? mood;
  final bool onPaper;
}

/// Bir yılın sabah özeti.
class YearSummary {
  const YearSummary({
    required this.mornings,
    required this.bestStreak,
    this.busiestWeekday,
  });

  final int mornings;
  final int bestStreak;

  /// En çok oturulan haftanın günü (DateTime.monday..sunday), yoksa null.
  final int? busiestWeekday;
}

/// Seans kayıtlarını takvim günlerine döker (saf mantık).
class MorningMap {
  MorningMap(List<SessionRecord> sessions) : _days = _group(sessions);

  final Map<String, DayMark> _days;

  static Map<String, DayMark> _group(List<SessionRecord> sessions) {
    final byDay = <String, List<SessionRecord>>{};
    for (final s in sessions) {
      byDay.putIfAbsent(dayKey(s.startedAt), () => []).add(s);
    }
    return byDay.map((key, list) {
      final moods = list.map((s) => s.moodScore).whereType<int>().toList();
      return MapEntry(
        key,
        DayMark(
          day: dateFromKey(key),
          sessions: list.length,
          seconds: list.fold(0, (a, s) => a + s.activeSeconds),
          puzzles: list.fold(0, (a, s) => a + s.puzzlesSolved),
          pages: list.fold(0, (a, s) => a + s.pagesRead),
          mood: moods.isEmpty
              ? null
              : moods.reduce((a, b) => a + b) / moods.length,
          onPaper: list.any((s) => s.onPaper),
        ),
      );
    });
  }

  DayMark? of(DateTime day) => _days[dayKey(day)];

  /// Pazartesi ile başlayan ay ızgarası: ayın başındaki ve sonundaki boş
  /// hücreler null; uzunluk 7'nin katıdır.
  List<DateTime?> monthGrid(int year, int month) {
    final first = DateTime(year, month, 1);
    final count = DateTime(year, month + 1, 0).day;
    final lead = first.weekday - DateTime.monday;
    final cells = <DateTime?>[
      for (var i = 0; i < lead; i++) null,
      for (var d = 1; d <= count; d++) DateTime(year, month, d),
    ];
    while (cells.length % 7 != 0) {
      cells.add(null);
    }
    return cells;
  }

  YearSummary year(int y) {
    final days = _days.values.where((d) => d.day.year == y).toList()
      ..sort((a, b) => a.day.compareTo(b.day));
    if (days.isEmpty) return const YearSummary(mornings: 0, bestStreak: 0);

    var best = 1, run = 1;
    for (var i = 1; i < days.length; i++) {
      final gap = dateOnly(days[i].day).difference(dateOnly(days[i - 1].day));
      // Yaz saati geçişlerinde gün 23/25 saat olabilir: saate bölüp yuvarla.
      run = (gap.inHours / 24).round() == 1 ? run + 1 : 1;
      if (run > best) best = run;
    }

    final perWeekday = <int, int>{};
    for (final d in days) {
      perWeekday[d.day.weekday] = (perWeekday[d.day.weekday] ?? 0) + 1;
    }
    final busiest = perWeekday.entries.reduce(
      (a, b) => b.value > a.value || (b.value == a.value && b.key < a.key)
          ? b
          : a,
    );
    return YearSummary(
      mornings: days.length,
      bestStreak: best,
      busiestWeekday: busiest.key,
    );
  }
}
