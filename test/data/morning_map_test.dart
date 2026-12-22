import 'package:flutter_test/flutter_test.dart';
import 'package:sabah_masasi/data/morning_map.dart';
import 'package:sabah_masasi/models/session.dart';

SessionRecord _s(DateTime start, {int minutes = 15, int? mood, int pages = 0, bool sudoku = false}) =>
    SessionRecord(
      id: start.toIso8601String(),
      startedAt: start,
      finishedAt: start.add(Duration(minutes: minutes)),
      length: SessionLength.short,
      moodScore: mood,
      pagesRead: pages,
      sudokuSolved: sudoku,
    );

void main() {
  test('aynı gündeki seanslar tek güne toplanır', () {
    final map = MorningMap([
      _s(DateTime(2026, 12, 3, 7), mood: 2, pages: 10, sudoku: true),
      _s(DateTime(2026, 12, 3, 9), minutes: 30, mood: 4, pages: 5),
      _s(DateTime(2026, 12, 4, 7)),
    ]);
    final d = map.of(DateTime(2026, 12, 3))!;
    expect(d.sessions, 2);
    expect(d.seconds, 45 * 60);
    expect(d.pages, 15);
    expect(d.puzzles, 1);
    expect(d.mood, 3);
    expect(map.of(DateTime(2026, 12, 4))!.mood, isNull);
    expect(map.of(DateTime(2026, 12, 5)), isNull);
  });

  test('Aralık 2026 ızgarası Pazartesi başlar (1 Aralık Salı)', () {
    final grid = MorningMap(const []).monthGrid(2026, 12);
    expect(grid.length % 7, 0);
    expect(grid.first, isNull);
    expect(grid[1], DateTime(2026, 12, 1));
    expect(grid.whereType<DateTime>().length, 31);
    expect(grid.whereType<DateTime>().last, DateTime(2026, 12, 31));
  });

  test('Şubat 2028 artık yıl: 29 gün', () {
    final grid = MorningMap(const []).monthGrid(2028, 2);
    expect(grid.whereType<DateTime>().length, 29);
    expect(grid.length % 7, 0);
  });

  test('Şubat 2027: 28 gün ve Pazartesi başlar', () {
    final grid = MorningMap(const []).monthGrid(2027, 2);
    expect(grid.first, DateTime(2027, 2, 1));
    expect(grid.length, 28);
  });

  test('yıl özeti', () {
    final map = MorningMap([
      _s(DateTime(2026, 12, 7, 7)), // Pazartesi
      _s(DateTime(2026, 12, 8, 7)),
      _s(DateTime(2026, 12, 9, 7)),
      _s(DateTime(2026, 12, 14, 7)), // Pazartesi
      _s(DateTime(2025, 12, 14, 7)),
    ]);
    final y = map.year(2026);
    expect(y.mornings, 4);
    expect(y.bestStreak, 3);
    expect(y.busiestWeekday, DateTime.monday);

    final empty = map.year(2024);
    expect(empty.mornings, 0);
    expect(empty.bestStreak, 0);
    expect(empty.busiestWeekday, isNull);
  });
}
