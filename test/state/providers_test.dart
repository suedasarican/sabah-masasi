import 'package:flutter_test/flutter_test.dart';
import 'package:sabah_masasi/data/journal_photos.dart';
import 'package:sabah_masasi/data/local_store.dart';
import 'package:sabah_masasi/data/user_data_repository.dart';
import 'package:sabah_masasi/models/book.dart';
import 'package:sabah_masasi/models/journal_entry.dart';
import 'package:sabah_masasi/models/session.dart';
import 'package:sabah_masasi/state/journal_provider.dart';
import 'package:sabah_masasi/state/library_provider.dart';
import 'package:sabah_masasi/state/routine_provider.dart';
import 'package:sabah_masasi/state/session_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late LocalStore store;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    store = await LocalStore.open();
  });

  group('LibraryProvider', () {
    test('ilerleme güncellenir, son sayfada kitap biter', () async {
      final lib = LibraryProvider(LocalUserDataRepository(store, 'u1'));
      await lib.load();
      final book = await lib.add(title: 'Kürk Mantolu Madonna', pageCount: 160);

      expect(await lib.updateProgress(book.id, 40), 40);
      expect(
        await lib.updateProgress(book.id, 30),
        0,
      ); // geri gitmek "okuma" sayılmaz
      expect(lib.byId(book.id)!.currentPage, 30);

      expect(
        await lib.updateProgress(book.id, 999),
        130,
      ); // sayfa sayısıyla sınırlı
      final done = lib.byId(book.id)!;
      expect(done.status, BookStatus.finished);
      expect(done.finishedAt, isNotNull);
      expect(done.progress, 1);
    });

    test('veriler kalıcıdır ve kullanıcılar arasında karışmaz', () async {
      final lib1 = LibraryProvider(LocalUserDataRepository(store, 'u1'));
      await lib1.load();
      await lib1.add(
        title: 'Saatleri Ayarlama Enstitüsü',
        status: BookStatus.toRead,
      );

      final reloaded = LibraryProvider(LocalUserDataRepository(store, 'u1'));
      await reloaded.load();
      expect(
        reloaded.byStatus(BookStatus.toRead).single.title,
        'Saatleri Ayarlama Enstitüsü',
      );
      expect(reloaded.contains(title: 'saatleri ayarlama enstitüsü'), isTrue);

      final other = LibraryProvider(LocalUserDataRepository(store, 'u2'));
      await other.load();
      expect(other.books, isEmpty);
    });

    test('durum değişimi ve silme', () async {
      final lib = LibraryProvider(LocalUserDataRepository(store, 'u1'));
      await lib.load();
      final b = await lib.add(title: 'Tutunamayanlar', pageCount: 700);
      await lib.setStatus(b.id, BookStatus.finished);
      expect(lib.byId(b.id)!.currentPage, 700);
      await lib.setStatus(b.id, BookStatus.reading);
      expect(lib.byId(b.id)!.finishedAt, isNull);
      await lib.remove(b.id);
      expect(lib.books, isEmpty);
    });

    test(
      'ilerlemeye göre durum: okunacak → okunuyor, bitti → okunuyor',
      () async {
        final lib = LibraryProvider(LocalUserDataRepository(store, 'u1'));
        await lib.load();
        final b = await lib.add(
          title: 'Beyaz Diş',
          pageCount: 200,
          status: BookStatus.toRead,
        );

        await lib.updateProgress(b.id, 20);
        expect(lib.byId(b.id)!.status, BookStatus.reading);

        await lib.updateProgress(b.id, 200);
        final finishedAt = lib.byId(b.id)!.finishedAt;
        expect(lib.byId(b.id)!.status, BookStatus.finished);

        // Bitmiş kitapta aynı sayfayı tekrar kaydetmek bitiş tarihini değiştirmez.
        await lib.updateProgress(b.id, 200);
        expect(lib.byId(b.id)!.finishedAt, finishedAt);

        // Son sayfadan geri dönülürse kitap yeniden "okunuyor" olur.
        await lib.updateProgress(b.id, 150);
        expect(lib.byId(b.id)!.status, BookStatus.reading);
        expect(lib.byId(b.id)!.finishedAt, isNull);
      },
    );
  });

  group('RoutineProvider', () {
    test(
      'günün planı kaydedilir, en fazla 3 iş tutulur, işaretler korunur',
      () async {
        final clock = DateTime(2026, 12, 19, 8);
        final routine = RoutineProvider(
          LocalUserDataRepository(store, 'u1'),
          clock: () => clock,
        );
        await routine.load();
        expect(routine.todayPlan.question, isNotEmpty);
        expect(routine.todayPlan.tasks, isEmpty);

        await routine.savePlan(
          answer: ' Yürüyüş ',
          taskTitles: ['Rapor', '', 'Spor', 'Market', 'Fazla'],
        );
        expect(routine.todayPlan.answer, 'Yürüyüş');
        expect(routine.todayPlan.tasks.map((t) => t.title), [
          'Rapor',
          'Spor',
          'Market',
        ]);

        await routine.toggleTask(1);
        await routine.savePlan(
          answer: 'Yürüyüş',
          taskTitles: ['Rapor', 'Spor', 'Kitap'],
        );
        expect(routine.todayPlan.tasks[1].done, isTrue);
        expect(routine.todayPlan.tasks[2].title, 'Kitap');

        final reloaded = RoutineProvider(
          LocalUserDataRepository(store, 'u1'),
          clock: () => clock,
        );
        await reloaded.load();
        expect(reloaded.todayPlan.doneCount, 1);
      },
    );

    test('ertesi gün yeni ve boş bir plan gelir', () async {
      var clock = DateTime(2026, 12, 19, 8);
      final repo = LocalUserDataRepository(store, 'u1');
      final r1 = RoutineProvider(repo, clock: () => clock);
      await r1.load();
      await r1.savePlan(answer: 'x', taskTitles: ['Bir iş']);

      clock = DateTime(2026, 12, 20, 8);
      final r2 = RoutineProvider(repo, clock: () => clock);
      await r2.load();
      expect(r2.todayPlan.tasks, isEmpty);
      expect(r2.todayPlan.day, '2026-12-20');
    });

    test(
      'uygulama gece yarısını geçerek açık kalırsa dünün planı gösterilmez',
      () async {
        var clock = DateTime(2026, 12, 19, 23, 50);
        final repo = LocalUserDataRepository(store, 'u1');
        final routine = RoutineProvider(repo, clock: () => clock);
        await routine.load();
        await routine.savePlan(answer: 'dün', taskTitles: ['Dünün işi']);
        await routine.toggleTask(0);

        clock = DateTime(2026, 12, 20, 7);
        expect(routine.todayPlan.day, '2026-12-20');
        expect(routine.todayPlan.tasks, isEmpty);

        // Yeni günün planı kaydedilince dünkü kayıt bozulmaz.
        await routine.savePlan(answer: 'bugün', taskTitles: ['Bugünün işi']);
        expect(routine.todayPlan.tasks.single.done, isFalse);
        expect(
          (await repo.loadPlan('2026-12-19'))!.tasks.single.title,
          'Dünün işi',
        );

        // Gün değişimi fark edilince dinleyiciler uyarılır.
        var notified = 0;
        routine.addListener(() => notified++);
        clock = DateTime(2026, 12, 21, 7);
        await routine.refreshIfNewDay();
        expect(notified, greaterThan(0));
        await routine.refreshIfNewDay();
        expect(notified, 1);
      },
    );
  });

  group('SessionController', () {
    test('aşamalar sırayla ilerler, zamanlayıcı sıfırlanır', () {
      final c = SessionController(
        length: SessionLength.short,
        autoStartTimer: false,
      );
      expect(c.stage, SessionStage.warmup);
      expect(c.secondsLeft, 4 * 60);

      c.tick();
      c.tick();
      expect(c.secondsLeft, 4 * 60 - 2);

      c.togglePause();
      c.tick();
      expect(
        c.secondsLeft,
        4 * 60 - 2,
        reason: 'duraklatılmışken süre işlemez',
      );
      c.togglePause();

      c.nextStage();
      expect(c.stage, SessionStage.focus);
      expect(c.secondsLeft, 3 * 60);
      c.nextStage();
      c.nextStage();
      expect(c.isLastStage, isTrue);
      c.nextStage(); // son aşamadan öteye geçmez
      expect(c.stage, SessionStage.cooldown);
      c.dispose();
    });

    test('süre bitince timeUp olur ama negatife düşmez', () {
      final c = SessionController(
        length: SessionLength.short,
        autoStartTimer: false,
      );
      for (var i = 0; i < 300; i++) {
        c.tick();
      }
      expect(c.secondsLeft, 0);
      expect(c.timeUp, isTrue);
      expect(c.stageProgress, 1);
      c.dispose();
    });

    test('kayıt sonuçları içerir', () {
      final start = DateTime(2026, 12, 19, 7);
      var now = start;
      final c =
          SessionController(
              length: SessionLength.medium,
              autoStartTimer: false,
              clock: () => now,
            )
            ..sudokuSolved = true
            ..wordsFound = 5
            ..wordsTotal = 8
            ..moodScore = 4;
      now = start.add(const Duration(minutes: 27));
      final r = c.buildRecord();
      expect(r.activeMinutes, 27);
      expect(r.wordsFound, 5);
      expect(SessionRecord.fromJson(r.toJson()).moodScore, 4);
      c.dispose();
    });
  });

  test('JournalProvider en yeni kaydı üstte tutar', () async {
    final j = JournalProvider(
      LocalUserDataRepository(store, 'u1'),
      PrefsPhotoStore(store, 'u1'),
    );
    await j.load();
    await j.add(text: 'ilk', mood: Mood.ok);
    await Future<void>.delayed(const Duration(milliseconds: 5));
    final second = await j.add(text: 'iki kelime', mood: Mood.great);
    expect(j.entries.first.id, second.id);
    expect(second.wordCount, 2);
    await j.remove(second.id);
    expect(j.entries.single.text, 'ilk');
  });
}
