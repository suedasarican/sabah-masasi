import 'dart:math';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sabah_masasi/data/social_repository.dart';
import 'package:sabah_masasi/models/app_user.dart';
import 'package:sabah_masasi/models/book.dart';
import 'package:sabah_masasi/models/session.dart';
import 'package:sabah_masasi/models/social.dart';

AppUser user(String id, String name) => AppUser(
  id: id,
  name: name,
  email: '$id@ornek.com',
  createdAt: DateTime(2026),
);

void main() {
  late FakeFirebaseFirestore db;
  late FirestoreSocialRepository elif;
  late FirestoreSocialRepository can;

  setUp(() {
    db = FakeFirebaseFirestore();
    elif = FirestoreSocialRepository(db, user('u1', 'Elif'), random: Random(1));
    can = FirestoreSocialRepository(db, user('u2', 'Can'), random: Random(2));
  });

  test('grup kurulur, davet koduyla katılınır, iki üye de görür', () async {
    final g = await elif.createGroup('  Sabahçılar ');
    expect(g.name, 'Sabahçılar');
    expect(g.code, hasLength(6));
    expect(g.code, isNot(matches(RegExp('[01OI]'))));

    final joined = await can.joinGroup(g.code.toLowerCase());
    expect(joined.id, g.id);
    expect(joined.members, {'u1': 'Elif', 'u2': 'Can'});

    expect((await elif.watchGroups().first).single.id, g.id);
    expect((await can.watchGroups().first).single.id, g.id);
  });

  test('geçersiz kod ve boş ad anlaşılır hata verir', () async {
    expect(
      () => can.joinGroup('XXXXXX'),
      throwsA(
        isA<SocialException>().having(
          (e) => e.message,
          'mesaj',
          contains('bulunamadı'),
        ),
      ),
    );
    expect(() => elif.createGroup('  '), throwsA(isA<SocialException>()));
  });

  test(
    'kurucu ayrılınca sahiplik devredilir; son üye çıkınca grup silinir',
    () async {
      final g = await elif.createGroup('Kulüp');
      await can.joinGroup(g.code);
      await elif.leaveGroup(g.id);
      final after = await can.watchGroup(g.id).first;
      expect(after!.ownerId, 'u2');
      expect(after.members.keys, ['u2']);
      expect(await elif.watchGroups().first, isEmpty);

      await can.leaveGroup(g.id);
      expect(await can.watchGroup(g.id).first, isNull);
      expect(
        (await db.collection('invites').doc(g.code).get()).exists,
        isFalse,
      );
    },
  );

  test(
    'skor tüm gruplara yazılır ve sıralanır; aynı gün tekrar yazmak günceller',
    () async {
      final a = await elif.createGroup('A');
      final b = await elif.createGroup('B');
      await can.joinGroup(a.code);

      DailyScore score(String uid, String name, int puzzles, int sec) =>
          DailyScore(
            uid: uid,
            name: name,
            day: '2026-12-22',
            puzzles: puzzles,
            sudokuSeconds: sec,
            minutes: 30,
          );
      await elif.shareScore(score('u1', 'Elif', 2, 400));
      await can.shareScore(score('u2', 'Can', 2, 300));
      await can.shareScore(score('u2', 'Can', 3, 300)); // güncelleme

      final boardA = await elif.watchScores(a.id, '2026-12-22').first;
      expect(boardA.map((s) => '${s.name}:${s.puzzles}'), ['Can:3', 'Elif:2']);
      final boardB = await elif.watchScores(b.id, '2026-12-22').first;
      expect(boardB.map((s) => s.name), ['Elif']);
      expect(await elif.watchScores(a.id, '2026-12-21').first, isEmpty);
    },
  );

  test(
    'sıralama: eşit bulmacada hızlı Sudoku önce, çözülmemiş Sudoku sona',
    () {
      DailyScore s(String n, int p, int sec) => DailyScore(
        uid: n,
        name: n,
        day: 'd',
        puzzles: p,
        sudokuSeconds: sec,
        minutes: 0,
      );
      final list = [
        s('a', 1, 0),
        s('b', 1, 500),
        s('c', 1, 200),
        s('d', 2, 900),
      ]..sort(DailyScore.compare);
      expect(list.map((e) => e.name), ['d', 'c', 'b', 'a']);
    },
  );

  const madonna = BookSearchResult(
    title: 'Kürk Mantolu Madonna',
    authors: ['Sabahattin Ali'],
    pageCount: 160,
  );

  test('grubun rafı: kitaplar birikir, sayfa ve not kitaba özeldir', () async {
    final g = await elif.createGroup('Kitap');
    await can.joinGroup(g.code);
    final first = await elif.addBook(g.id, madonna, BookStatus.reading);
    final next = await can.addBook(
      g.id,
      const BookSearchResult(title: 'İnce Memed', authors: []),
      BookStatus.toRead,
    );
    await elif.updateProgress(g.id, first.id, 40);
    await can.updateProgress(g.id, first.id, 85);
    await can.updateProgress(g.id, next.id, 5);
    await can.addNote(g.id, first.id, text: 'Çok etkileyici.', page: 80);
    await elif.addNote(g.id, first.id, text: '   ', page: 1); // boş not yok

    // Grup listesinde okunan kitap görünür, sıradaki değil.
    expect((await can.watchGroup(g.id).first)!.book!.title, madonna.title);
    final progress = {
      for (final p in await elif.watchProgress(g.id).first) p.name: p.pages,
    };
    expect(progress, {
      'Elif': {first.id: 40},
      'Can': {first.id: 85, next.id: 5},
    });
    expect((await elif.watchNotes(g.id, first.id).first).single.page, 80);
    expect(await elif.watchNotes(g.id, next.id).first, isEmpty);

    // Biten kitap rafta kalır; sayfalar ve notlar da silinmez.
    await can.setBookStatus(g.id, first.id, BookStatus.finished);
    await can.setBookStatus(g.id, next.id, BookStatus.reading);
    final books = {
      for (final b in await elif.watchBooks(g.id).first) b.title: b,
    };
    expect(books, hasLength(2));
    expect(books[madonna.title]!.status, BookStatus.finished);
    expect(books[madonna.title]!.finishedAt, isNotNull);
    expect((await can.watchGroup(g.id).first)!.book!.title, 'İnce Memed');
    expect(await elif.watchNotes(g.id, first.id).first, hasLength(1));

    // Aynı kitap ikinci kez konmaz, adsız kitap olmaz.
    for (final title in ['kürk mantolu madonna', ' ']) {
      await expectLater(
        elif.addBook(
          g.id,
          BookSearchResult(title: title, authors: const []),
          BookStatus.toRead,
        ),
        throwsA(isA<SocialException>()),
      );
    }

    await elif.removeBook(g.id, next.id);
    expect(await elif.watchBooks(g.id).first, hasLength(1));
    expect((await can.watchGroup(g.id).first)!.book, isNull);
  });

  test('eski sürümün tek kitabı, sayfası ve notu rafa taşınır', () async {
    final g = await elif.createGroup('Eski');
    final ref = db.collection('groups').doc(g.id);
    await ref.update({
      'book': {'title': 'Eski kitap', 'author': 'Yazar', 'pageCount': 200},
    });
    await ref.collection('progress').doc('u1').set({
      'name': 'Elif',
      'page': 70,
    });
    await ref.collection('notes').add({
      'uid': 'u1',
      'name': 'Elif',
      'text': 'Eski not',
      'page': 60,
      'createdAt': '2026-12-01T08:00:00',
    });
    Future<List<Book>> shelf() async => (await elif.watchGroup(g.id).first)!
        .shelfWith(await elif.watchBooks(g.id).first);

    // Hiçbir şey yazılmadan rafta görünür.
    final old = (await shelf()).single;
    expect(old.title, 'Eski kitap');
    expect(old.authors, ['Yazar']);
    expect(old.status, BookStatus.reading);
    expect((await elif.watchProgress(g.id).first).single.pages, {old.id: 70});
    expect((await elif.watchNotes(g.id, old.id).first).single.text, 'Eski not');

    // Yeni kitap eklenince ve sayfa ilerleyince de yerinde kalır.
    await elif.addBook(g.id, madonna, BookStatus.reading);
    await elif.updateProgress(g.id, old.id, 90);
    await elif.addNote(g.id, old.id, text: 'Yeni not', page: 90);
    expect((await shelf()).map((b) => b.title).toSet(), {
      'Eski kitap',
      madonna.title,
    });
    expect((await elif.watchProgress(g.id).first).single.pages[old.id], 90);
    expect(await elif.watchNotes(g.id, old.id).first, hasLength(2));

    // Kaldırılınca geri gelmez.
    await elif.removeBook(g.id, old.id);
    expect((await shelf()).single.title, madonna.title);
  });

  test('ortak bulmaca: ilk bulan kalır, yeni tur boş başlar', () async {
    final g = await elif.createGroup('Oyun');
    await can.joinGroup(g.code);
    expect(g.gameRound, 1);
    await can.claimWord(g.id, round: 1, word: 3);
    await elif.claimWord(g.id, round: 1, word: 3);
    await elif.claimWord(g.id, round: 1, word: 0);
    expect(await can.watchFoundWords(g.id, 1).first, {3: 'u2', 0: 'u1'});

    // İkisi birden basarsa tur atlanmaz.
    await can.startNextRound(g.id, 1);
    await elif.startNextRound(g.id, 1);
    expect((await can.watchGroup(g.id).first)!.gameRound, 2);
    expect(await can.watchFoundWords(g.id, 2).first, isEmpty);

    await can.leaveAllGroups();
    expect(await elif.watchFoundWords(g.id, 1).first, {0: 'u1'});
    await elif.leaveGroup(g.id);
    expect((await db.collection('groups/${g.id}/finds').get()).docs, isEmpty);
  });

  test('avatar tüm gruplara ve sonradan girilenlere taşınır', () async {
    final a = await elif.createGroup('A');
    await can.joinGroup(a.code);
    await can.setAvatar('2.5.1');
    expect((await elif.watchGroup(a.id).first)!.avatars, {'u2': '2.5.1'});

    final b = await elif.createGroup('B');
    expect((await can.joinGroup(b.code)).avatars, {'u2': '2.5.1'});
    expect((await can.createGroup('C')).avatars, {'u2': '2.5.1'});

    await can.leaveGroup(a.id);
    expect((await elif.watchGroup(a.id).first)!.avatars, isEmpty);
  });

  test('sohbet: iki üye yazışır, mesaj silinir, boş mesaj gitmez', () async {
    final g = await elif.createGroup('Sohbet');
    await can.joinGroup(g.code);
    await elif.sendMessage(g.id, '  Günaydın! ');
    await Future<void>.delayed(const Duration(milliseconds: 5));
    await can.sendMessage(g.id, 'Sana da');
    await can.sendMessage(g.id, '   ');

    final messages = await elif.watchMessages(g.id).first;
    expect(messages.map((m) => '${m.name}: ${m.text}'), [
      'Can: Sana da',
      'Elif: Günaydın!',
    ]);
    expect(messages.first.uid, 'u2');
    expect(messages.first.sentAt, isNotNull);

    await can.deleteMessage(g.id, messages.first.id);
    expect((await elif.watchMessages(g.id).first).single.text, 'Günaydın!');
  });

  test('son üye çıkınca 400\'den uzun sohbet de tamamen silinir', () async {
    final g = await elif.createGroup('Uzun');
    for (var i = 0; i < 401; i++) {
      await elif.sendMessage(g.id, 'm$i');
    }
    await elif.leaveGroup(g.id);
    expect(
      (await db.collection('groups/${g.id}/messages').get()).docs,
      isEmpty,
    );
  });

  test('ayrılan üyenin skoru ve ilerlemesi silinir, notu kalır', () async {
    final g = await elif.createGroup('Masa');
    await can.joinGroup(g.code);
    await can.shareScore(
      const DailyScore(
        uid: 'u2',
        name: 'Can',
        day: 'd',
        puzzles: 1,
        sudokuSeconds: 0,
        minutes: 15,
      ),
    );
    await can.updateProgress(g.id, 'k1', 20);
    await can.addNote(g.id, 'k1', text: 'Not', page: 5);
    await can.sendMessage(g.id, 'Hoşça kalın');
    await can.leaveGroup(g.id);
    expect(await elif.watchScores(g.id, 'd').first, isEmpty);
    expect(await elif.watchProgress(g.id).first, isEmpty);
    expect(await elif.watchNotes(g.id, 'k1').first, hasLength(1));
    expect(await elif.watchMessages(g.id).first, hasLength(1));
  });

  test('hesap silmede tüm gruplardan çıkılır, notlar da silinir', () async {
    final a = await elif.createGroup('A');
    await can.joinGroup(a.code);
    await can.createGroup('Yalnız');
    await can.addNote(a.id, 'k1', text: 'Not', page: 5);
    await can.sendMessage(a.id, 'Selam');
    await elif.sendMessage(a.id, 'Merhaba');
    await can.leaveAllGroups();
    expect(await can.watchGroups().first, isEmpty);
    expect(await elif.watchNotes(a.id, 'k1').first, isEmpty);
    expect((await elif.watchMessages(a.id).first).single.name, 'Elif');
    expect((await elif.watchGroup(a.id).first)!.members.keys, ['u1']);
  });

  test('son üye çıkınca alt koleksiyonlar da silinir', () async {
    final g = await elif.createGroup('Tek');
    await elif.updateProgress(g.id, 'k1', 3);
    await elif.addNote(g.id, 'k1', text: 'x', page: 1);
    await elif.shareScore(
      const DailyScore(
        uid: 'u1',
        name: 'Elif',
        day: 'd',
        puzzles: 1,
        sudokuSeconds: 0,
        minutes: 1,
      ),
    );
    await elif.leaveGroup(g.id);
    for (final sub in ['scores', 'progress', 'notes']) {
      expect(
        (await db.collection('groups/${g.id}/$sub').get()).docs,
        isEmpty,
        reason: sub,
      );
    }
  });

  test(
    'günün skoru tüm turlardan: en iyi bulmaca, en hızlı Sudoku, toplam süre',
    () {
      final day = DateTime(2026, 12, 22, 7);
      SessionRecord rec(
        int minute, {
        bool sudoku = false,
        int sec = 0,
        bool cw = false,
        bool paper = false,
        int len = 15,
      }) => SessionRecord(
        id: '$minute',
        startedAt: day.add(Duration(minutes: minute)),
        finishedAt: day.add(Duration(minutes: minute + len)),
        length: SessionLength.short,
        sudokuSolved: sudoku,
        sudokuSeconds: sec,
        crosswordSolved: cw,
        onPaper: paper,
      );
      final s = DailyScore.fromSessions(
        uid: 'u1',
        name: 'Elif',
        day: '2026-12-22',
        sessions: [
          rec(0, sudoku: true, sec: 300, cw: true),
          rec(60, sudoku: true, sec: 200, paper: true),
          SessionRecord(
            id: 'dün',
            startedAt: DateTime(2026, 12, 21, 7),
            finishedAt: DateTime(2026, 12, 21, 8),
            length: SessionLength.long,
            sudokuSolved: true,
            sudokuSeconds: 50,
            crosswordSolved: true,
            seatingSolved: true,
          ),
        ],
      );
      expect(s.puzzles, 2);
      expect(s.sudokuSeconds, 200);
      expect(s.minutes, 30);
      expect(s.onPaper, isFalse);
    },
  );
}
