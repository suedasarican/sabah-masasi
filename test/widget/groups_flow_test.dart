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
import 'package:sabah_masasi/models/app_user.dart';
import 'package:sabah_masasi/models/session.dart';
import 'package:sabah_masasi/models/social.dart';
import 'package:sabah_masasi/screens/home/today_screen.dart';
import 'package:sabah_masasi/services/reminder_scheduler.dart';
import 'package:sabah_masasi/state/routine_provider.dart';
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
    expect(find.textContaining('Henüz masaya oturmayanlar'), findsNothing);

    // Kitap kulübü.
    await tester.tap(find.text('Kitap kulübü'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('club-pick-book')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('club-book-title')),
      'Kürk Mantolu Madonna',
    );
    await tester.enterText(find.byKey(const Key('club-book-pages')), '160');
    await tester.tap(find.byKey(const Key('club-book-save')));
    await tester.pumpAndSettle();
    expect(find.text('Kürk Mantolu Madonna'), findsOneWidget);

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
    await can.addNote(group.id, text: 'Sonu çok üzücü.', page: 150);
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

    // Gruptan ayrıl.
    await tester.tap(find.byKey(const Key('group-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gruptan ayrıl'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('leave-confirm')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Henüz bir grubun yok'), findsOneWidget);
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
