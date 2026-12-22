import '../core/date_utils.dart';
import '../models/journal_entry.dart';
import '../models/session.dart';

/// Seans kayıtlarından istatistik ve seri (streak) hesaplar.
/// Saf mantık olduğu için birim testleriyle doğrulanır.
class SessionStats {
  SessionStats(
    List<SessionRecord> sessions, {
    DateTime? today,
    List<JournalEntry> journal = const [],
  }) : _sessions = sessions,
       _extraPages = [
         for (final e in journal)
           if (!sessions.any((s) => _writtenIn(e, s))) e,
       ],
       _today = dateOnly(today ?? DateTime.now()),
       _days = sessions.map((s) => dayKey(s.startedAt)).toSet();

  final List<SessionRecord> _sessions;

  /// Seans dışında, Günlük sekmesinden yazılan sayfalar. Seansta yazılanlar
  /// zaten seans kaydında sayılır.
  final List<JournalEntry> _extraPages;

  static bool _writtenIn(JournalEntry e, SessionRecord s) =>
      !s.onPaper &&
      !e.createdAt.isBefore(s.startedAt) &&
      !e.createdAt.isAfter(s.finishedAt);

  final DateTime _today;
  final Set<String> _days;

  int get totalSessions => _sessions.length;
  int get totalSeconds => _sessions.fold(0, (sum, s) => sum + s.activeSeconds);
  int get totalMinutes => (totalSeconds / 60).round();
  int get sudokusSolved => _sessions.where((s) => s.sudokuSolved).length;
  int get puzzlesSolved => _sessions.fold(0, (sum, s) => sum + s.puzzlesSolved);
  int get paperSessions => _sessions.where((s) => s.onPaper).length;
  int get wordsFound => _sessions.fold(0, (sum, s) => sum + s.wordsFound);
  int get pagesRead => _sessions.fold(0, (sum, s) => sum + s.pagesRead);
  int get journalWords =>
      _sessions.fold(0, (sum, s) => sum + s.journalWords) +
      _extraPages.fold(0, (sum, e) => sum + e.wordCount);

  bool get doneToday => _days.contains(dayKey(_today));

  /// Bugün ya da dün biten ardışık seans günleri. Bugün henüz seans
  /// yapılmadıysa seri dünden itibaren sayılır; böylece sabah uygulamayı
  /// açan kullanıcı serisini "kaybolmuş" görmez.
  int get currentStreak {
    var cursor = doneToday ? _today : _today.subtract(const Duration(days: 1));
    var streak = 0;
    while (_days.contains(dayKey(cursor))) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }

  int get bestStreak {
    if (_days.isEmpty) return 0;
    final sorted = _days.map(dateFromKey).toList()..sort();
    var best = 1, run = 1;
    for (var i = 1; i < sorted.length; i++) {
      final gap = sorted[i].difference(sorted[i - 1]).inDays;
      run = gap == 1 ? run + 1 : 1;
      if (run > best) best = run;
    }
    return best;
  }

  /// Son 7 günün (bugün dahil) seans sayısı ve dakika toplamı, eskiden
  /// yeniye. Bir günün "aktif" sayılması için seans sayısına bakılır;
  /// 1 dakikadan kısa süren bir seans da o günü aktif yapar.
  List<({DateTime day, int sessions, int minutes})> lastSevenDays() {
    return [
      for (var i = 6; i >= 0; i--)
        () {
          final day = _today.subtract(Duration(days: i));
          final key = dayKey(day);
          final ofDay = _sessions.where((s) => dayKey(s.startedAt) == key);
          return (
            day: day,
            sessions: ofDay.length,
            minutes: ofDay.fold(0, (sum, s) => sum + s.activeMinutes),
          );
        }(),
    ];
  }

  /// Ortalama ruh hâli puanı (1-5), kayıt yoksa null.
  double? get averageMood {
    final moods = [
      ..._sessions.map((s) => s.moodScore).whereType<int>(),
      ..._extraPages.map((e) => e.moodScore).whereType<double>(),
    ];
    if (moods.isEmpty) return null;
    return moods.reduce((a, b) => a + b) / moods.length;
  }
}
