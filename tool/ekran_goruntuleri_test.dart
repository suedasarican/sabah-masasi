// README'deki ekran görüntülerini örnek verilerle yeniden üretir:
//   flutter test tool/ekran_goruntuleri_test.dart
// Çıktı: docs/screenshots/*.png (22_paper_pdf.png elle hazırlanır).
// ignore_for_file: invalid_use_of_visible_for_testing_member
import 'dart:io';
import 'dart:ui' as ui;

import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' show UserMetadata;
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sabah_masasi/app.dart';
import 'package:sabah_masasi/core/date_utils.dart';
import 'package:sabah_masasi/data/firebase_auth_repository.dart';
import 'package:sabah_masasi/data/local_store.dart';
import 'package:sabah_masasi/data/social_repository.dart';
import 'package:sabah_masasi/data/user_data_repository.dart';
import 'package:sabah_masasi/games/crossword/group_crossword.dart';
import 'package:sabah_masasi/models/app_user.dart';
import 'package:sabah_masasi/models/book.dart';
import 'package:sabah_masasi/models/journal_entry.dart';
import 'package:sabah_masasi/models/quote.dart';
import 'package:sabah_masasi/models/session.dart';
import 'package:sabah_masasi/models/social.dart';
import 'package:sabah_masasi/services/reminder_scheduler.dart';
import 'package:sabah_masasi/state/auth_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeReminder extends NoopReminderScheduler {
  const _FakeReminder();

  @override
  bool get isSupported => true;

  @override
  Future<bool> requestPermission() async => true;
}

const _books = [
  ('Kürk Mantolu Madonna', 'Sabahattin Ali', 160, BookStatus.reading, 64),
  (
    'Saatleri Ayarlama Enstitüsü',
    'Ahmet Hamdi Tanpınar',
    382,
    BookStatus.reading,
    120,
  ),
  ('Tutunamayanlar', 'Oğuz Atay', 724, BookStatus.reading, 210),
  ('Beyaz Diş', 'Jack London', 256, BookStatus.reading, 40),
  ('Çalıkuşu', 'Reşat Nuri Güntekin', 408, BookStatus.reading, 90),
  ('İnce Memed', 'Yaşar Kemal', 436, BookStatus.reading, 15),
  ('Huzur', 'Ahmet Hamdi Tanpınar', 391, BookStatus.toRead, 0),
  ('Satranç', 'Stefan Zweig', 84, BookStatus.finished, 84),
  ('Dönüşüm', 'Franz Kafka', 74, BookStatus.finished, 74),
];

void main() {
  testWidgets('ekran görüntüleri', (tester) async {
    Intl.defaultLocale = 'tr_TR';
    await initializeDateFormatting('tr_TR');
    final flutterRoot = Platform.environment['FLUTTER_ROOT'];
    await tester.runAsync(() async {
      for (final (family, path) in [
        ('Lora', 'assets/fonts/Lora.ttf'),
        ('Lora', 'assets/fonts/Lora-Italic.ttf'),
        ('Nunito', 'assets/fonts/Nunito.ttf'),
        (
          'MaterialIcons',
          '$flutterRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
        ),
      ]) {
        final bytes = File(path).readAsBytesSync();
        await (FontLoader(
          family,
        )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
      }
    });
    // Testlerde gölgeler siyah çerçeve olarak çizilir; burada gerçek gölge.
    debugDisableShadows = false;
    tester.view.physicalSize = const Size(824, 1784);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues({});
    final store = await LocalStore.open();
    final db = FakeFirebaseFirestore();
    var auth = MockFirebaseAuth();
    final today = DateTime.now();
    final now = DateTime(today.year, today.month, today.day, 7, 40);
    final root = GlobalKey();

    Future<void> settle() async {
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 250));
        await tester.runAsync(() async {
          for (final e in find.byType(Image).evaluate().toList()) {
            await precacheImage((e.widget as Image).image, e);
          }
          await Future<void>.delayed(const Duration(milliseconds: 40));
        });
      }
      await tester.pump(const Duration(milliseconds: 300));
    }

    Future<void> shot(String name) async {
      await settle();
      final boundary =
          root.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 2);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        File('docs/screenshots/$name.png')
            .writeAsBytesSync(data!.buffer.asUint8List());
      });
    }

    Future<void> tap(Finder f) async {
      await tester.tap(f);
      await settle();
    }

    Future<void> tapKey(String key) => tap(find.byKey(Key(key)));
    Future<void> type(String key, String text) async {
      await tester.enterText(find.byKey(Key(key)), text);
      await tester.pump();
    }

    Future<void> unfocus() async {
      FocusManager.instance.primaryFocus?.unfocus();
      await settle();
    }

    Future<void> launch({bool intro = false}) async {
      await tester.pumpWidget(
        RepaintBoundary(
          key: root,
          child: SabahMasasiApp(
            key: UniqueKey(),
            store: store,
            showIntro: intro,
            clock: () => now,
            reminderScheduler: const _FakeReminder(),
            authRepository: FirebaseAuthRepository(auth, db, store),
            socialRepositoryFor: (u) => FirestoreSocialRepository(db, u),
          ),
        ),
      );
      await settle();
    }

    // Karşılama, giriş, kayıt.
    await launch(intro: true);
    await shot('23_intro');
    await tapKey('intro-skip');
    await shot('01_login');
    await tap(find.text('Hesabın yok mu? Kayıt ol'));
    await type('register-name', 'Elif Kaya');
    await type('register-email', 'elif@ornek.com');
    await type('register-password', 'kahve123');
    await type('register-confirm', 'kahve123');
    await unfocus();
    await shot('02_register');
    await tapKey('register-submit');

    // Örnek geçmiş.
    final me = Provider.of<AuthProvider>(
      tester.element(find.text('Bugün').first),
      listen: false,
    ).user!;
    final repo = LocalUserDataRepository(store, me.id);
    DateTime at(int daysAgo, [int hour = 7]) =>
        DateTime(now.year, now.month, now.day - daysAgo, hour, 10);
    await repo.saveBooks([
      for (final (i, (title, author, pages, status, page)) in _books.indexed)
        Book(
          id: 'b$i',
          title: title,
          authors: [author],
          status: status,
          pageCount: pages,
          currentPage: page,
          addedAt: at(40 - i),
          finishedAt: status == BookStatus.finished ? at(12 - i) : null,
        ),
    ]);
    await repo.saveSessions([
      for (final d in [20, 19, 17, 16, 14, 13, 12, 10, 9, 7, 5, 4, 3, 2, 1])
        SessionRecord(
          id: 's$d',
          startedAt: at(d),
          finishedAt: at(d).add(Duration(minutes: d.isEven ? 30 : 15)),
          length: d.isEven ? SessionLength.medium : SessionLength.short,
          sudokuSolved: true,
          sudokuSeconds: 280 + d * 9,
          crosswordSolved: d % 3 == 0,
          wordsFound: 5 + d % 4,
          wordsTotal: 8,
          pagesRead: 6 + d % 9,
          journalWords: 40 + d,
          moodScore: 1 + (d * 7) % 5,
          onPaper: d == 9,
        ),
    ]);
    await repo.saveJournal([
      for (final d in [19, 17, 16, 14, 12, 10, 9, 7, 5, 4, 3, 2, 1])
        JournalEntry(
          id: 'j$d',
          createdAt: at(d, 8),
          text: 'Pencereyi açtım, sokak daha uyanmamıştı.',
          feelings: [Feeling.values[(d * 3) % Feeling.values.length]],
        ),
      JournalEntry(
        id: 'j0',
        createdAt: now,
        title: 'Biraz yavaşlamak iyi geldi',
        text:
            'Çayımı yudumlarken içimde garip bir sükûnet vardı. Bugün '
            'sadece anın tadını çıkardım.',
        feelings: const [Feeling.peaceful, Feeling.calm],
        tags: const ['huzur', 'kendimenot'],
        favorite: true,
      ),
    ]);
    await repo.saveQuotes([
      for (final (i, (text, book, author, page)) in const [
        (
          'Acele etmeden bakınca sokak bile değişiyor.',
          'Örnek Kitap',
          'Örnek Yazar',
          42,
        ),
        (
          'Zamanı ölçmekle yaşamak aynı şey değilmiş.',
          'Örnek Kitap',
          'Örnek Yazar',
          88,
        ),
        (
          'İnsan bazen kendi sesini sabahları duyuyor.',
          'Örnek Kitap',
          'Örnek Yazar',
          130,
        ),
      ].indexed)
        Quote(
          id: 'q$i',
          text: text,
          bookTitle: book,
          author: author,
          page: page,
          createdAt: at(i),
        ),
    ]);

    // Örnek grup: Can, Ayşe, Mert ve Elif.
    FirestoreSocialRepository member(String id, String name) =>
        FirestoreSocialRepository(
          db,
          AppUser(
            id: id,
            name: name,
            email: '$id@ornek.com',
            createdAt: at(30),
          ),
        );
    final can = member('can', 'Can');
    final ayse = member('ayse', 'Ayşe');
    final mert = member('mert', 'Mert');
    final elif = FirestoreSocialRepository(db, me);
    final group = await can.createGroup('Sabahçılar');
    await ayse.joinGroup(group.code);
    await mert.joinGroup(group.code);
    await elif.joinGroup(group.code);
    final home = await ayse.createGroup('Ev arkadaşları');
    await elif.joinGroup(home.code);
    await can.setAvatar('0.3.4');
    await ayse.setAvatar('4.1.3');
    await mert.setAvatar('12.2.0');
    await elif.setAvatar('3.0.1');
    final day = dayKey(now);
    for (final (r, uid, name, puzzles, sudoku, minutes) in [
      (ayse, 'ayse', 'Ayşe', 3, 538, 60),
      (can, 'can', 'Can', 2, 412, 30),
    ]) {
      await r.shareScore(
        DailyScore(
          uid: uid,
          name: name,
          day: day,
          puzzles: puzzles,
          sudokuSeconds: sudoku,
          minutes: minutes,
          onPaper: uid == 'ayse',
        ),
      );
    }
    late Book club;
    for (final (i, (title, author, pages, _, _)) in _books.indexed) {
      final b = await can.addBook(
        group.id,
        BookSearchResult(title: title, authors: [author], pageCount: pages),
        i < 2
            ? BookStatus.reading
            : i < 5
            ? BookStatus.toRead
            : BookStatus.finished,
      );
      if (i == 0) club = b;
    }
    await can.updateProgress(group.id, club.id, 118);
    await ayse.updateProgress(group.id, club.id, 64);
    await elif.updateProgress(group.id, club.id, 72);
    await ayse.addNote(
      group.id,
      club.id,
      text: 'Defter bölümüne geçtim, çok güzel yazılmış.',
      page: 30,
    );
    await can.addNote(group.id, club.id, text: 'Sonu üzücü.', page: 118);
    final puzzle = groupCrossword(group.id, 1);
    for (final (i, r) in [can, ayse, elif, can, ayse].indexed) {
      if (i < puzzle.words.length) {
        await r.claimWord(group.id, round: 1, word: i);
      }
    }
    for (final (r, text) in [
      (can, 'Günaydın masa!'),
      (ayse, 'Günaydın, bugün kâğıtta yaptım.'),
      (elif, 'Ben de şimdi oturdum, çayım hazır.'),
      (can, 'Akşama kitabın 5. bölümünü konuşalım mı?'),
    ]) {
      await r.sendMessage(group.id, text);
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 5)),
      );
    }

    final messages = await db
        .collection('groups/${group.id}/messages')
        .orderBy('createdAt')
        .get();
    for (final (i, m) in messages.docs.indexed) {
      await m.reference.update({
        'createdAt': Timestamp.fromDate(now.add(Duration(minutes: i * 3))),
      });
    }

    // Kayıt tarihi bir ay öncesi olan aynı kullanıcı.
    auth = MockFirebaseAuth(
      signedIn: true,
      mockUser: MockUser(
        uid: me.id,
        email: me.email,
        displayName: me.name,
        metadata: UserMetadata(
          at(30).millisecondsSinceEpoch,
          now.millisecondsSinceEpoch,
        ),
      ),
    );
    await launch();
    await shot('03_today');

    // Seans.
    await tapKey('start-session');
    await shot('04_length');
    await tapKey('length-medium');
    for (final cell in [1, 14, 40]) {
      await tapKey('sudoku-cell-$cell');
      await tap(find.text('İpucu'));
    }
    await shot('05_warmup_sudoku');
    await tap(find.text('Çengel'));
    await tester.ensureVisible(find.byKey(const Key('cw-hint')));
    for (var i = 0; i < 3; i++) {
      await tapKey('cw-hint');
    }
    await tester.drag(find.byKey(const Key('cw-clue')), const Offset(0, 500));
    await shot('06_warmup_crossword');
    await tap(find.text('Masa'));
    await tapKey('guest-0');
    await tapKey('seat-1');
    await shot('07_warmup_seating');
    await tapKey('session-next');
    await type('focus-answer', 'Kitabımı bitirmek');
    await type('focus-task-0', 'Final raporunu yaz');
    await type('focus-task-1', 'Sunum slaytlarını hazırla');
    await type('focus-task-2', 'Annemi ara');
    await unfocus();
    await shot('08_focus');
    await tapKey('session-next');
    await shot('09_peak_words');
    await tap(find.text('Okuma bloğu'));
    await tap(find.text('Kürk Mantolu Madonna').first);
    await type('peak-page', '72');
    await unfocus();
    await shot('10_peak_reading');
    await tapKey('session-next');
    await tapKey('mood-good');
    await type(
      'cooldown-text',
      'Bu sabah çayımı pencerenin önünde içtim. Telefonu başka odada '
          'bıraktım ve ilk kez acele etmeden düşündüm.',
    );
    await unfocus();
    await shot('11_cooldown');
    await tapKey('session-next');
    await shot('12_summary');
    await tester.scrollUntilVisible(
      find.byKey(const Key('summary-done')),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.ensureVisible(find.byKey(const Key('summary-done')));
    await settle();
    await tapKey('summary-done');
    await shot('13_today_done');
    await tapKey('go-paper');
    await shot('21_paper_length');
    await tester.tapAt(const Offset(200, 60));
    await settle();
    await tester.ensureVisible(find.byKey(const Key('open-corner')));
    await settle();
    await tapKey('open-corner');
    await shot('24_corner');
    await tap(find.byType(BackButton));

    // Seansta yazılan sayfa da sabah saatinde görünsün.
    await repo.saveJournal([
      for (final e in await repo.loadJournal())
        e.fromSession && e.createdAt.isAfter(now)
            ? JournalEntry(
                id: e.id,
                createdAt: now.add(const Duration(minutes: 28)),
                text: e.text,
                mood: e.mood,
                fromSession: true,
              )
            : e,
    ]);
    await launch();

    // Sekmeler.
    await tap(find.text('Kitaplık'));
    await tap(find.byKey(const ValueKey('spine-b0')));
    await shot('14_library');
    await tester.tapAt(const Offset(4, 600));
    await settle();
    await tapKey('open-quotes');
    await shot('25_quotes');
    await tap(find.byType(BackButton));
    await tap(find.text('Günlük'));
    await shot('15_journal');
    await tap(find.text('Duygular'));
    await shot('26_feelings');
    await tap(find.text('Gruplar'));
    await shot('16_groups');
    await tap(find.text('Sabahçılar'));
    await shot('17_group_today');
    await tapKey('avatar-change');
    await shot('27_avatar');
    await tapKey('avatar-save');
    await tap(find.text('Oyun'));
    await shot('28_group_game');
    await tap(find.text('Sohbet'));
    await shot('29_group_chat');
    await tap(find.text('Kitap'));
    await shot('18_book_club');
    await tap(find.byKey(ValueKey('spine-${club.id}')));
    await tapKey('open-book');
    await shot('30_club_book');
    await tap(find.byType(BackButton));
    await tap(find.byType(BackButton));
    await tap(find.text('Profil'));
    await shot('19_profile');
    final reminder = find.byKey(const Key('reminder-switch'));
    await tester.scrollUntilVisible(
      reminder,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tap(reminder);
    await tester.ensureVisible(find.byKey(const Key('delete-account')));
    await shot('20_profile_reminder');

    await tester.pumpWidget(const SizedBox());
    debugDisableShadows = true;
  }, timeout: const Timeout(Duration(minutes: 3)));
}
