import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sabah_masasi/data/journal_photos.dart';
import 'package:sabah_masasi/data/local_store.dart';
import 'package:sabah_masasi/data/stats.dart';
import 'package:sabah_masasi/data/user_data_repository.dart';
import 'package:sabah_masasi/models/journal_entry.dart';
import 'package:sabah_masasi/models/session.dart';
import 'package:sabah_masasi/state/journal_lock_provider.dart';
import 'package:sabah_masasi/state/journal_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late LocalStore store;

  JournalProvider open(String user) => JournalProvider(
    LocalUserDataRepository(store, user),
    PrefsPhotoStore(store, user),
  );

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    store = await LocalStore.open();
  });

  group('JournalProvider', () {
    test('eski sürümün kaydı okunur, yeni alanlar kalıcıdır', () async {
      await store.writeJson('u.u1.journal', [
        {
          'id': 'eski',
          'createdAt': '2026-12-01T08:00:00.000',
          'text': 'Eski sayfa',
          'mood': 4,
          'prompt': null,
        },
      ]);
      final j = open('u1');
      await j.load();
      expect(j.entries.single.mood, Mood.good);
      expect(j.entries.single.moodLabels.single.label, 'İyi');

      final e = await j.add(
        text: 'Yeni',
        title: 'Başlık',
        feelings: [Feeling.peaceful, Feeling.calm],
        tags: ['huzur'],
      );
      await j.toggleFavorite(e.id);
      final again = open('u1');
      await again.load();
      final r = again.byId(e.id)!;
      expect(r.title, 'Başlık');
      expect(r.feelings, [Feeling.peaceful, Feeling.calm]);
      expect(r.tags, ['huzur']);
      expect(r.favorite, isTrue);
      expect(r.mood, isNull);
    });

    test('seansta yarım kalan yazı açılışta günlüğe eklenir', () async {
      final j = open('u1');
      await j.load();
      await j.saveDraft(
        JournalProvider.sessionDraft,
        JournalEntry(
          id: 'x',
          createdAt: DateTime(2026, 12, 20, 8),
          text: 'Yarım kaldı',
        ),
      );
      final again = open('u1');
      await again.load();
      expect(again.entries.single.text, 'Yarım kaldı');
      expect(again.entries.single.createdAt, DateTime(2026, 12, 20, 8));
      final third = open('u1');
      await third.load();
      expect(third.entries, hasLength(1));
    });

    test('arama Türkçe harfleri, etiketi ve duyguyu tanır', () async {
      final j = open('u1');
      await j.load();
      await j.add(text: 'IŞIK çok güzeldi', tags: ['sabah']);
      await j.add(text: 'Yağmur', feelings: [Feeling.sad]);
      expect(j.search(query: 'ışık').single.text, 'IŞIK çok güzeldi');
      expect(j.search(query: '#sabah'), hasLength(1));
      expect(j.search(mood: 'Hüzünlü').single.text, 'Yağmur');
      expect(j.search(query: 'yok'), isEmpty);
    });

    test(
      'silinen ve sayfadan çıkarılan fotoğraflar depodan da silinir',
      () async {
        final j = open('u1');
        await j.load();
        final a = await j.photos.save(Uint8List.fromList([1]));
        final b = await j.photos.save(Uint8List.fromList([2]));
        final e = await j.add(text: 'x', photos: [a, b]);
        await j.update(e.copyWith(photos: [b]));
        expect(await j.photos.read(a), isNull);
        expect(await j.photos.read(b), isNotNull);
        await j.remove(e.id);
        expect(await j.photos.read(b), isNull);
      },
    );

    test('yedek başka cihazda fotoğraflarla açılır, tekrar eklenmez', () async {
      final j = open('u1');
      await j.load();
      final photo = await j.photos.save(Uint8List.fromList([7, 8, 9]));
      await j.add(text: 'Yedekli', photos: [photo], tags: ['a']);
      final backup = await j.exportBackup();

      final other = open('u2');
      await other.load();
      await other.add(text: 'Zaten burada');
      expect(await other.importBackup(backup), 1);
      expect(await other.importBackup(backup), 0);
      final e = other.search(query: 'yedekli').single;
      expect(await other.photos.read(e.photos.single), [7, 8, 9]);
      expect(other.entries, hasLength(2));

      for (final bad in ['merhaba', '{}', '[1]']) {
        await expectLater(
          other.importBackup(utf8.encode(bad)),
          throwsFormatException,
        );
      }
      expect(other.entries, hasLength(2));
    });
  });

  group('JournalLockProvider', () {
    test('PIN sorar, arka planda kilitler, yanlış denemeyi bekletir', () async {
      var now = DateTime(2026, 12, 22, 9);
      final repo = LocalUserDataRepository(store, 'u1');
      final lock = JournalLockProvider(repo, clock: () => now);
      expect(lock.locked, isTrue); // ayar okunmadan içerik görünmez
      await lock.load();
      expect(lock.locked, isFalse);

      await lock.setPin('1234');
      expect(lock.locked, isFalse);
      expect(store.readString('u.u1.journalLock'), isNot(contains('1234')));
      await lock.whileUnlocked(() async => lock.lock());
      expect(lock.locked, isFalse);
      lock.lock();
      expect(lock.locked, isTrue);

      for (var i = 0; i < JournalLockProvider.maxAttempts; i++) {
        expect(await lock.unlock('0000'), isFalse);
      }
      // Uygulamayı yeniden başlatmak beklemeyi sıfırlamaz.
      final again = JournalLockProvider(repo, clock: () => now);
      await again.load();
      expect(again.locked, isTrue);
      expect(await again.unlock('1234'), isFalse);
      now = now.add(const Duration(seconds: 31));
      expect(await again.unlock('1234'), isTrue);
      expect(again.locked, isFalse);
    });
  });

  test('istatistik seans dışı sayfaları sayar, seanstakini iki kez saymaz', () {
    final start = DateTime(2026, 12, 22, 8);
    final session = SessionRecord(
      id: 's',
      startedAt: start,
      finishedAt: start.add(const Duration(minutes: 15)),
      length: SessionLength.short,
      journalWords: 3,
      moodScore: 5,
    );
    final stats = SessionStats(
      [session],
      today: start,
      journal: [
        JournalEntry(
          id: 'a',
          createdAt: start.add(const Duration(minutes: 14)),
          text: 'bir iki üç',
          mood: Mood.great,
        ),
        JournalEntry(
          id: 'b',
          createdAt: start.add(const Duration(hours: 5)),
          text: 'dört beş',
          feelings: const [Feeling.sad],
        ),
        JournalEntry(
          id: 'c',
          createdAt: start.add(const Duration(hours: 6)),
          text: 'altı',
        ),
      ],
    );
    expect(stats.journalWords, 6);
    expect(stats.averageMood, 3); // (5 + 1) / 2; duygusuz sayfa sayılmaz
  });
}
