import 'package:flutter_test/flutter_test.dart';
import 'package:sabah_masasi/data/cups.dart';
import 'package:sabah_masasi/data/local_store.dart';
import 'package:sabah_masasi/data/user_data_repository.dart';
import 'package:sabah_masasi/models/session.dart';
import 'package:sabah_masasi/state/cup_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

SessionRecord _s(
  DateTime day, {
  SessionLength length = SessionLength.short,
  bool onPaper = false,
  bool sudoku = false,
  bool crossword = false,
  bool seating = false,
}) => SessionRecord(
  id: '${day.toIso8601String()}-${length.name}-$onPaper',
  startedAt: day.add(const Duration(hours: 7)),
  finishedAt: day.add(const Duration(hours: 7, minutes: 15)),
  length: length,
  onPaper: onPaper,
  sudokuSolved: sudoku,
  crosswordSolved: crossword,
  seatingSolved: seating,
);

List<SessionRecord> _days(int n, {DateTime? from, bool puzzles = false}) {
  final start = from ?? DateTime(2026, 1, 1);
  return [
    for (var i = 0; i < n; i++)
      _s(
        start.add(Duration(days: i)),
        sudoku: puzzles,
        crossword: puzzles,
        seating: puzzles,
      ),
  ];
}

void main() {
  test('hiç seans yokken yalnızca beyaz porselen açıktır', () {
    final p = CupProgress.from(const [], finishedBooks: 0);
    expect(p.unlocked, [CupStyle.porcelain]);
  });

  test('ilk seans espresso fincanını açar', () {
    final p = CupProgress.from([_s(DateTime(2026, 3, 1))], finishedBooks: 0);
    expect(p.isUnlocked(CupStyle.espresso), isTrue);
    expect(p.isUnlocked(CupStyle.kraft), isFalse);
    expect(p.isUnlocked(CupStyle.breakfast), isFalse);
  });

  test('kâğıt seansı kraft, 60 dk seans kahvaltı kupasını açar', () {
    final p = CupProgress.from([
      _s(DateTime(2026, 3, 1), onPaper: true),
      _s(DateTime(2026, 3, 2), length: SessionLength.long),
    ], finishedBooks: 0);
    expect(p.isUnlocked(CupStyle.kraft), isTrue);
    expect(p.isUnlocked(CupStyle.breakfast), isTrue);
  });

  test('seri eşikleri: 7 gün çini, 30 gün yaldız', () {
    expect(
      CupProgress.from(_days(6), finishedBooks: 0).isUnlocked(CupStyle.cini),
      isFalse,
    );
    final seven = CupProgress.from(_days(7), finishedBooks: 0);
    expect(seven.isUnlocked(CupStyle.cini), isTrue);
    expect(seven.isUnlocked(CupStyle.gilded), isFalse);
    expect(
      CupProgress.from(_days(30), finishedBooks: 0).isUnlocked(CupStyle.gilded),
      isTrue,
    );
  });

  test('30 seans emaye; seri kopuk olsa da sayılır', () {
    final scattered = [
      for (var i = 0; i < 30; i++) _s(DateTime(2026, 1, 1).add(Duration(days: i * 2))),
    ];
    final p = CupProgress.from(scattered, finishedBooks: 0);
    expect(p.isUnlocked(CupStyle.enamel), isTrue);
    expect(p.isUnlocked(CupStyle.cini), isFalse);
    expect(
      CupProgress.from(scattered.take(29).toList(), finishedBooks: 0)
          .isUnlocked(CupStyle.enamel),
      isFalse,
    );
  });

  test('25 bulmaca ve ilk biten kitap', () {
    // 8 gün x 3 bulmaca = 24, 9 gün = 27
    expect(
      CupProgress.from(_days(8, puzzles: true), finishedBooks: 0)
          .isUnlocked(CupStyle.puzzle),
      isFalse,
    );
    expect(
      CupProgress.from(_days(9, puzzles: true), finishedBooks: 0)
          .isUnlocked(CupStyle.puzzle),
      isTrue,
    );
    expect(
      CupProgress.from(const [], finishedBooks: 1).isUnlocked(CupStyle.book),
      isTrue,
    );
  });

  test('her fincanın adı ve koşul metni vardır', () {
    for (final c in CupStyle.values) {
      expect(c.title, isNotEmpty);
      expect(c.condition, isNotEmpty);
    }
  });

  group('CupProvider', () {
    late UserDataRepository repo;
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      repo = LocalUserDataRepository(await LocalStore.open(), 'u1');
    });

    test('seçim kalıcıdır', () async {
      final c = CupProvider(repo);
      await c.load();
      expect(c.selected, CupStyle.porcelain);
      await c.select(CupStyle.espresso);
      final again = CupProvider(repo);
      await again.load();
      expect(again.selected, CupStyle.espresso);
    });

    test('seçili fincan kilitliyse porselene düşülür', () async {
      final c = CupProvider(repo);
      await c.load();
      await c.select(CupStyle.gilded);
      final p = CupProgress.from(const [], finishedBooks: 0);
      expect(c.effective(p), CupStyle.porcelain);
    });

    test('bilinmeyen kayıtlı değer porselene düşer', () async {
      await repo.saveCup('yok-boyle');
      final c = CupProvider(repo);
      await c.load();
      expect(c.selected, CupStyle.porcelain);
    });
  });
}
