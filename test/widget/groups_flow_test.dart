import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sabah_masasi/app.dart';
import 'package:sabah_masasi/core/date_utils.dart';
import 'package:sabah_masasi/data/firebase_auth_repository.dart';
import 'package:sabah_masasi/data/local_store.dart';
import 'package:sabah_masasi/data/social_repository.dart';
import 'package:sabah_masasi/games/crossword/group_crossword.dart';
import 'package:sabah_masasi/models/app_user.dart';
import 'package:sabah_masasi/models/book.dart';
import 'package:sabah_masasi/models/session.dart';
import 'package:sabah_masasi/models/social.dart';
import 'package:sabah_masasi/screens/home/today_screen.dart';
import 'package:sabah_masasi/services/reminder_scheduler.dart';
import 'package:sabah_masasi/state/routine_provider.dart';
import 'package:sabah_masasi/widgets/member_avatar.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late LocalStore store;
  late FakeFirebaseFirestore db;
  late FirestoreSocialRepository can;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    store = await LocalStore.open();
    db = FakeFirebaseFirestore();
    can = FirestoreSocialRepository(
      db,
      AppUser(
        id: 'can',
        name: 'Can',
        email: 'can@ornek.com',
        createdAt: DateTime(2026),
      ),
    );
  });

  Future<void> start(WidgetTester tester, {bool online = true}) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      SabahMasasiApp(
        store: store,
        reminderScheduler: const NoopReminderScheduler(),
        authRepository: online
            ? FirebaseAuthRepository(MockFirebaseAuth(), db, store)
            : null,
        socialRepositoryFor: online
            ? (u) => FirestoreSocialRepository(db, u)
            : null,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hesabın yok mu? Kayıt ol'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Elif Yılmaz');
    await tester.enterText(fields.at(1), 'elif@ornek.com');
    await tester.enterText(fields.at(2), 'kahve123');
    await tester.enterText(fields.at(3), 'kahve123');
    await tester.tap(find.text('Hesap oluştur'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gruplar'));
    await tester.pumpAndSettle();
  }

  testWidgets('çevrimdışı modda Gruplar açıklama gösterir', (tester) async {
    await start(tester, online: false);
    expect(find.text('Gruplar çevrimiçi çalışır'), findsOneWidget);
    expect(find.byKey(const Key('group-create')), findsNothing);
  });

  testWidgets('koda katıl, seans bitince skor masaya gelir, kitap kulübü', (
    tester,
  ) async {
    final group = await can.createGroup('Sabahçılar');
    await start(tester);

    // Yanlış kod → anlaşılır uyarı.
    await tester.tap(find.byKey(const Key('group-join')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('group-code')), 'yokyok');
    await tester.tap(find.byKey(const Key('dialog-ok')));
    await tester.pumpAndSettle();
    expect(find.text('Bu kodla bir grup bulunamadı.'), findsOneWidget);

    // Doğru kod → grup sayfası açılır.
    await tester.tap(find.byKey(const Key('group-join')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('group-code')),
      group.code.toLowerCase(),
    );
    await tester.tap(find.byKey(const Key('dialog-ok')));
    await tester.pumpAndSettle();
    expect(find.text('Sabahçılar'), findsOneWidget);
    expect(find.text(group.code), findsOneWidget);
    // Ekran okuyucu kodu okur ve onu düğme olarak bildirir.
    final handle = tester.ensureSemantics();
    expect(
      tester.getSemantics(find.byKey(const Key('group-invite'))),
      matchesSemantics(
        label: 'Davet kodu ${group.code}, kopyala',
        isButton: true,
        hasTapAction: true,
      ),
    );
    handle.dispose();
    expect(find.textContaining('İlk sen ol'), findsOneWidget);
    expect(find.textContaining('Henüz masaya oturmayanlar'), findsOneWidget);

    // Kimse seansını bitirmedi: iki sandalye de boş.
    expect(find.byKey(const Key('empty-can')), findsOneWidget);
    expect(find.text('0 / 2 masada'), findsOneWidget);

    // Avatar seç: kaydedilir ve düğmede görünür.
    await tester.tap(find.byKey(const Key('avatar-change')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('avatar-animal-2')));
    await tester.pump();
    await tester.ensureVisible(find.byKey(const Key('avatar-charm-1')));
    await tester.tap(find.byKey(const Key('avatar-charm-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('avatar-save')));
    await tester.pumpAndSettle();
    final doc = await db.collection('groups').doc(group.id).get();
    final saved = Map<String, String>.from(doc.data()!['avatars'] as Map);
    expect(saved.values.single, matches(RegExp(r'^2\.\d\.1$')));
    expect(
      find.byWidgetPredicate((w) => w is AvatarArt && w.file == 'charm_bow'),
      findsOneWidget,
    );

    // Can'ın bugünkü sonucu ve Elif'in seansı.
    final routine = Provider.of<RoutineProvider>(
      tester.element(find.byType(TodayScreen, skipOffstage: false)),
      listen: false,
    );
    final day = dayKey(routine.now);
    await can.shareScore(
      DailyScore(
        uid: 'can',
        name: 'Can',
        day: day,
        puzzles: 1,
        sudokuSeconds: 500,
        minutes: 0,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('seated-can')), findsOneWidget);
    expect(find.text('1 / 2 masada'), findsOneWidget);
    final now = routine.now;
    await routine.recordSession(
      SessionRecord(
        id: 's1',
        startedAt: now.subtract(const Duration(minutes: 30)),
        finishedAt: now,
        length: SessionLength.medium,
        sudokuSolved: true,
        sudokuSeconds: 260,
        crosswordSolved: true,
      ),
    );
    await tester.pumpAndSettle();
    final mine = db.collection('groups').doc(group.id).collection('scores');
    expect((await mine.get()).docs, hasLength(2));
    // Skor satırı grubun üye listesindeki adı kullanır.
    expect(find.text('Elif Yılmaz (sen)'), findsOneWidget);
    // Bir dakikadan kısa seans "0 dk" değil "<1 dk" görünür.
    expect(find.textContaining('Sudoku 08:20 · <1 dk'), findsOneWidget);
    expect(find.textContaining('2 bulmaca · Sudoku 04:20'), findsOneWidget);
    expect(find.bySemanticsLabel('1. sıra'), findsOneWidget);
    expect(find.text('2 / 2 masada'), findsOneWidget);
    expect(find.textContaining('Henüz masaya oturmayanlar'), findsNothing);

    // Grubun rafı: boşken üç bölüm de görünür.
    await tester.tap(find.text('Kitap'));
    await tester.pumpAndSettle();
    expect(find.text('Grubun rafı henüz boş'), findsOneWidget);
    expect(find.text('Okunuyor (0)'), findsOneWidget);
    await tester.tap(find.byKey(const Key('club-add-book')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Elle ekle'));
    await tester.pumpAndSettle();
    final bookFields = find.byType(TextFormField);
    await tester.enterText(bookFields.at(0), 'Kürk Mantolu Madonna');
    await tester.enterText(bookFields.at(2), '160');
    await tester.tap(find.text('Ekle'));
    await tester.pumpAndSettle();
    expect(find.text('Okunuyor (1)'), findsOneWidget);

    // Can'ın koyduğu kitap canlı olarak "Sıradaki" rafına gelir.
    await can.addBook(
      group.id,
      const BookSearchResult(title: 'İnce Memed', authors: ['Yaşar Kemal']),
      BookStatus.toRead,
    );
    await tester.pumpAndSettle();
    expect(find.text('Sıradaki (1)'), findsOneWidget);
    expect(find.text('Bitti (0)'), findsOneWidget);

    // Kitap raftan çekilir, sayfası açılır.
    final bookId = (await can.watchBooks(group.id).first)
        .firstWhere((b) => b.pageCount == 160)
        .id;
    await tester.tap(find.byKey(ValueKey('spine-$bookId')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('open-book')));
    await tester.pumpAndSettle();
    expect(find.text('Henüz kimse sayfasını paylaşmadı.'), findsOneWidget);

    await tester.tap(find.byKey(const Key('club-my-page')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('club-page-field')), '500');
    await tester.tap(find.byKey(const Key('club-page-save')));
    await tester.pumpAndSettle();
    expect(
      find.text('Kaldığım sayfa: 160'),
      findsOneWidget,
    ); // sayfa sayısıyla sınırlı

    await tester.tap(find.byKey(const Key('club-my-page')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('club-page-field')), '40');
    await tester.tap(find.byKey(const Key('club-page-save')));
    await tester.pumpAndSettle();
    expect(find.text('40 / 160'), findsOneWidget);

    // Can'ın ileri sayfadaki notu gizli, dokununca görünür.
    await can.addNote(group.id, bookId, text: 'Sonu çok üzücü.', page: 150);
    await tester.pumpAndSettle();
    expect(find.text('Sonu çok üzücü.'), findsNothing);
    await tester.tap(find.textContaining('Henüz o sayfaya gelmedin'));
    await tester.pumpAndSettle();
    expect(find.text('Sonu çok üzücü.'), findsOneWidget);

    // Kendi notu.
    await tester.enterText(
      find.byKey(const Key('club-note-field')),
      'Raif Efendi!',
    );
    await tester.tap(find.byKey(const Key('club-note-send')));
    await tester.pumpAndSettle();
    expect(find.text('Raif Efendi!'), findsOneWidget);

    // Bitince "Bitti" rafına geçer, rafta kalır.
    final done = find.descendant(
      of: find.byKey(const Key('club-status')),
      matching: find.text('Bitti'),
    );
    await tester.ensureVisible(done);
    await tester.tap(done);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Okunuyor (0)'), findsOneWidget);
    expect(find.text('Bitti (1)'), findsOneWidget);

    // Sıradaki kitap raftan kaldırılır.
    final nextId = (await can.watchBooks(group.id).first)
        .firstWhere((b) => b.title == 'İnce Memed')
        .id;
    await tester.ensureVisible(find.byKey(ValueKey('spine-$nextId')));
    await tester.tap(find.byKey(ValueKey('spine-$nextId')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('open-book')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('club-remove')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('club-remove-confirm')));
    await tester.pumpAndSettle();
    expect(find.text('Sıradaki (0)'), findsOneWidget);

    // Gruptan ayrıl.
    await tester.tap(find.byKey(const Key('group-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gruptan ayrıl'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('leave-confirm')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Henüz bir grubun yok'), findsOneWidget);
  });

  testWidgets('sohbet: mesaj gelir, yazılır, yalnızca kendi mesajı silinir', (
    tester,
  ) async {
    final group = await can.createGroup('Sabahçılar');
    await start(tester);
    await tester.tap(find.byKey(const Key('group-join')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('group-code')), group.code);
    await tester.tap(find.byKey(const Key('dialog-ok')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sohbet'));
    await tester.pumpAndSettle();
    expect(find.text('Masa sessiz'), findsOneWidget);

    await can.sendMessage(group.id, 'Günaydın!');
    await tester.pumpAndSettle();
    expect(find.text('Günaydın!'), findsOneWidget);
    expect(find.textContaining('Can · '), findsOneWidget);

    await tester.enterText(find.byKey(const Key('chat-field')), 'Sana da ☕');
    await tester.tap(find.byKey(const Key('chat-send')));
    await tester.pumpAndSettle();
    expect(find.text('Sana da ☕'), findsOneWidget);
    expect(find.textContaining('Sen · '), findsOneWidget);

    // Başkasının mesajında silme çıkmaz.
    await tester.longPress(find.text('Günaydın!'));
    await tester.pumpAndSettle();
    expect(find.text('Mesajı sil'), findsNothing);

    await tester.longPress(find.text('Sana da ☕'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('chat-delete-confirm')));
    await tester.pumpAndSettle();
    expect(find.text('Sana da ☕'), findsNothing);
    expect(find.text('Günaydın!'), findsOneWidget);

    // Yarım kalan mesaj sekme değişince kaybolmaz.
    await tester.enterText(find.byKey(const Key('chat-field')), 'Yarım');
    await tester.tap(find.text('Masa'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sohbet'));
    await tester.pumpAndSettle();
    expect(find.text('Yarım'), findsOneWidget);
  });

  testWidgets('ortak bulmaca: kelime bulunur, bitince yeni tur açılır', (
    tester,
  ) async {
    final group = await can.createGroup('Sabahçılar');
    await start(tester);
    await tester.tap(find.byKey(const Key('group-join')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('group-code')), group.code);
    await tester.tap(find.byKey(const Key('dialog-ok')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Oyun'));
    await tester.pumpAndSettle();

    final puzzle = groupCrossword(group.id, 1);
    final total = puzzle.words.length;
    expect(find.text('Ortak bulmaca 1'), findsOneWidget);
    expect(find.text('İpucu (3)'), findsOneWidget);

    // Elif ilk kelimeye başlar.
    final word = puzzle.words.first;
    Future<void> type(String letter) async {
      final key = find.byKey(Key('cw-key-$letter'));
      await tester.ensureVisible(key);
      await tester.tap(key);
      await tester.pumpAndSettle();
    }

    await type(word.answer[0]);

    // Can bir kelime buldu: harfleri dolu gelir.
    await can.claimWord(group.id, round: 1, word: 1);
    await tester.pumpAndSettle();
    expect(find.text('Can: 1'), findsOneWidget);
    expect(find.textContaining(' · Can'), findsOneWidget);

    // Elif'in yarım kelimesi silinmedi; kaldığı yerden bitirir.
    for (var i = 1; i < word.length; i++) {
      await type(word.answer[i]);
    }
    expect(find.text('Sen: 1'), findsOneWidget);
    expect(find.textContaining('2 / $total bulundu'), findsOneWidget);

    // Kalanları Can bulur, yeni bulmaca açılır.
    for (var i = 2; i < total; i++) {
      await can.claimWord(group.id, round: 1, word: i);
    }
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('game-next')));
    await tester.tap(find.byKey(const Key('game-next')));
    await tester.pumpAndSettle();
    expect(find.text('Ortak bulmaca 2'), findsOneWidget);
    expect(find.textContaining('0 / '), findsOneWidget);
  });

  testWidgets('ortak bulmaca: 3 ipucu hakkı, çıkıp girince yenilenmez', (
    tester,
  ) async {
    final group = await can.createGroup('Sabahçılar');
    await start(tester);
    await tester.tap(find.byKey(const Key('group-join')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('group-code')), group.code);
    await tester.tap(find.byKey(const Key('dialog-ok')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Oyun'));
    await tester.pumpAndSettle();

    final word = groupCrossword(group.id, 1).words.first;
    final hint = find.byKey(const Key('cw-hint'));
    Finder letter(int i) => find.descendant(
      of: find.byKey(Key('cw-cell-${word.cells[i].row}-${word.cells[i].col}')),
      matching: find.text(word.answer[i]),
    );
    bool enabled() => tester.widget<TextButton>(hint).onPressed != null;

    for (var left = 2; left >= 0; left--) {
      await tester.ensureVisible(hint);
      await tester.tap(hint);
      await tester.pumpAndSettle();
      expect(find.text('İpucu ($left)'), findsOneWidget);
    }
    expect(enabled(), isFalse);

    // İpucuyla açılan harf silinmez.
    await tester.ensureVisible(find.byKey(const Key('cw-delete')));
    for (var i = 0; i < 4; i++) {
      await tester.tap(find.byKey(const Key('cw-delete')));
      await tester.pumpAndSettle();
    }
    expect(letter(0), findsOneWidget);

    // Gruptan çıkıp yeniden gir: hak yenilenmez, harfler durur.
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sabahçılar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Oyun'));
    await tester.pumpAndSettle();
    expect(find.text('İpucu (0)'), findsOneWidget);
    expect(enabled(), isFalse);
    expect(letter(0), findsOneWidget);
    expect(letter(2), findsOneWidget);
  });

  testWidgets('grup kur: yeni grup listede görünür', (tester) async {
    await start(tester);
    await tester.tap(find.byKey(const Key('group-create')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('group-name')),
      'Kahvaltı Kulübü',
    );
    await tester.tap(find.byKey(const Key('dialog-ok')));
    await tester.pumpAndSettle();
    expect(find.text('Kahvaltı Kulübü'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Kahvaltı Kulübü'), findsOneWidget);
    expect(find.text('1 kişi'), findsOneWidget);
  });
}
