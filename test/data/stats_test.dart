import 'package:flutter_test/flutter_test.dart';
import 'package:sabah_masasi/core/date_utils.dart';
import 'package:sabah_masasi/data/stats.dart';
import 'package:sabah_masasi/models/session.dart';

SessionRecord _session(
  DateTime start, {
  int minutes = 15,
  int pages = 0,
  int? mood,
}) => SessionRecord(
  id: start.toIso8601String(),
  startedAt: start,
  finishedAt: start.add(Duration(minutes: minutes)),
  length: SessionLength.short,
  pagesRead: pages,
  moodScore: mood,
);

void main() {
  final today = DateTime(2026, 12, 19, 9);

  test('hiç seans yokken her şey sıfır', () {
    final s = SessionStats([], today: today);
    expect(s.currentStreak, 0);
    expect(s.bestStreak, 0);
    expect(s.doneToday, isFalse);
    expect(s.averageMood, isNull);
  });

  test('bugün dahil ardışık günler seriyi oluşturur', () {
    final s = SessionStats([
      _session(DateTime(2026, 12, 19, 7)),
      _session(DateTime(2026, 12, 18, 8)),
      _session(DateTime(2026, 12, 17, 8)),
      _session(DateTime(2026, 12, 15, 8)), // boşluk
    ], today: today);
    expect(s.doneToday, isTrue);
    expect(s.currentStreak, 3);
  });

  test('bugün henüz seans yapılmadıysa seri dünden sayılır', () {
    final s = SessionStats([
      _session(DateTime(2026, 12, 18, 8)),
      _session(DateTime(2026, 12, 17, 8)),
    ], today: today);
    expect(s.doneToday, isFalse);
    expect(s.currentStreak, 2);
  });

  test('dün de yapılmadıysa seri sıfırlanır', () {
    final s = SessionStats([_session(DateTime(2026, 12, 16, 8))], today: today);
    expect(s.currentStreak, 0);
  });

  test('en uzun seri ve aynı güne iki seans', () {
    final s = SessionStats([
      _session(DateTime(2026, 12, 1, 8)),
      _session(DateTime(2026, 12, 2, 8)),
      _session(DateTime(2026, 12, 2, 20)), // aynı gün ikinci seans
      _session(DateTime(2026, 12, 3, 8)),
      _session(DateTime(2026, 12, 4, 8)),
      _session(DateTime(2026, 12, 10, 8)),
    ], today: today);
    expect(s.bestStreak, 4);
    expect(s.totalSessions, 6);
  });

  test('toplamlar, son 7 gün ve ortalama ruh hâli', () {
    final s = SessionStats([
      _session(DateTime(2026, 12, 19, 7), minutes: 30, pages: 12, mood: 5),
      _session(DateTime(2026, 12, 17, 7), minutes: 15, pages: 8, mood: 3),
      _session(DateTime(2026, 12, 1, 7), minutes: 60), // 7 günün dışında
    ], today: today);
    expect(s.totalMinutes, 105);
    expect(s.pagesRead, 20);
    expect(s.averageMood, 4);

    final week = s.lastSevenDays();
    expect(week.length, 7);
    expect(week.last.day, DateTime(2026, 12, 19));
    expect(week.last.minutes, 30);
    expect(week[4].minutes, 15); // 17 Aralık
    expect(week.first.day, DateTime(2026, 12, 13));
    expect(week.where((d) => d.sessions > 0).length, 2);
  });

  test('1 dakikadan kısa seans da günü aktif yapar', () {
    final s = SessionStats([
      _session(DateTime(2026, 12, 19, 7), minutes: 0),
    ], today: today);
    expect(s.lastSevenDays().last.sessions, 1);
    expect(s.lastSevenDays().last.minutes, 0);
  });

  test('süre biçimi: kısa seans "0 dk" görünmez, uzun süre saatle yazılır', () {
    expect(formatDuration(0), '0 dk');
    expect(formatDuration(25), '<1 dk');
    expect(formatDuration(90), '2 dk');
    expect(formatDuration(59 * 60), '59 dk');
    expect(formatDuration(60 * 60), '1 sa');
    expect(formatDuration(125 * 60), '2 sa 5 dk');
  });
}
