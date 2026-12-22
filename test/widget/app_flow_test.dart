import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sabah_masasi/app.dart';
import 'package:sabah_masasi/widgets/common.dart';
import 'package:sabah_masasi/services/reminder_scheduler.dart';
import 'package:sabah_masasi/data/local_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Seans ekranındaki zamanlayıcı her saniye çalıştığı için pumpAndSettle
/// yerine birkaç kare ilerletilir.
Future<void> _pumpFrames(WidgetTester tester, [int frames = 6]) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 200));
  }
}

void main() {
  setUpAll(() async {
    Intl.defaultLocale = 'tr_TR';
    await initializeDateFormatting('tr_TR');
  });

  testWidgets('kayıt ol, sabah seansını tamamla, sonuçları gör', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues({});
    final store = await LocalStore.open();
    await tester.pumpWidget(
      SabahMasasiApp(
        store: store,
        reminderScheduler: const NoopReminderScheduler(),
      ),
    );
    await tester.pumpAndSettle();

    // Giriş ekranı → kayıt.
    expect(find.text('Sabah Masası'), findsOneWidget);
    await tester.tap(find.text('Hesabın yok mu? Kayıt ol'));
    await tester.pumpAndSettle();

    // Doğrulama hataları görünür.
    await tester.tap(find.byKey(const Key('register-submit')));
    await tester.pumpAndSettle();
    expect(find.text('Adını yazar mısın?'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('register-name')), 'Elif Kaya');
    await tester.enterText(
      find.byKey(const Key('register-email')),
      'elif@ornek.com',
    );
    await tester.enterText(
      find.byKey(const Key('register-password')),
      'kahve123',
    );
    await tester.enterText(
      find.byKey(const Key('register-confirm')),
      'kahve123',
    );
    await tester.tap(find.byKey(const Key('register-submit')));
    await tester.pumpAndSettle();

    // Bugün ekranı.
    expect(find.textContaining('Elif'), findsOneWidget);
    expect(find.text('Bugünün menüsü'), findsOneWidget);
    expect(find.text('Seri başlamayı bekliyor'), findsOneWidget);

    // Seansı başlat (15 dk).
    await tester.tap(find.byKey(const Key('start-session')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('length-short')));
    await _pumpFrames(tester);

    // Isınma: Sudoku tahtası görünür; boş hücreye rakam girilebilir.
    expect(find.textContaining('Günün Sudoku'), findsOneWidget);
    expect(find.byKey(const Key('sudoku-cell-0')), findsOneWidget);
    await tester.tap(find.byKey(const Key('session-next')));
    await _pumpFrames(tester);

    // Odaklanma: cevap ve iki iş yaz.
    await tester.enterText(
      find.byKey(const Key('focus-answer')),
      'Kısa bir yürüyüş',
    );
    await tester.enterText(
      find.byKey(const Key('focus-task-0')),
      'Final raporunu bitir',
    );
    await tester.enterText(find.byKey(const Key('focus-task-1')), 'Annemi ara');
    await tester.tap(find.byKey(const Key('session-next')));
    await _pumpFrames(tester);

    // Zirve: kelime avı görünür.
    expect(find.textContaining('Tema:'), findsOneWidget);
    await tester.tap(find.byKey(const Key('session-next')));
    await _pumpFrames(tester);

    // Soğuma: ruh hâli ve serbest yazım.
    await tester.tap(find.byKey(const Key('mood-great')));
    await tester.enterText(
      find.byKey(const Key('cooldown-text')),
      'Bu sabah kahvemi sessizce içtim ve kendimi iyi hissettim',
    );
    await _pumpFrames(tester, 2);
    expect(find.textContaining('9 kelime'), findsOneWidget);
    await tester.tap(find.byKey(const Key('session-next')));
    await _pumpFrames(tester);

    // Özet ekranı.
    expect(find.text('Afiyet olsun!'), findsOneWidget);
    expect(find.bySemanticsLabel('Harika'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const Key('summary-done')),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.byKey(const Key('summary-done')));
    await tester.pumpAndSettle();

    // Bugün ekranı güncellendi: seans tamam, işler listede, seri başladı.
    expect(find.text('Bugünkü kahvaltın tamam'), findsOneWidget);
    expect(find.text('1 günlük seri'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Final raporunu bitir'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Final raporunu bitir'), findsOneWidget);

    expect(find.text('Bu hafta 1 / 7 sabah'), findsOneWidget);
    // İşi işaretle.
    await tester.ensureVisible(find.text('Annemi ara'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Annemi ara'));
    await tester.pumpAndSettle();
    expect(find.text('1/2'), findsOneWidget);

    // Günlük sekmesinde yazı görünür.
    await tester.tap(find.text('Günlük'));
    await tester.pumpAndSettle();
    expect(find.textContaining('kahvemi sessizce'), findsOneWidget);

    // Profilden çıkış yap → giriş ekranı.
    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    expect(find.text('Elif Kaya'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const Key('sign-out')),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sign-out')));
    await tester.pumpAndSettle();
    expect(find.text('Giriş yap'), findsOneWidget);

    // Tekrar giriş: veriler duruyor.
    await tester.enterText(
      find.byKey(const Key('login-email')),
      'elif@ornek.com',
    );
    await tester.enterText(find.byKey(const Key('login-password')), 'kahve123');
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();
    expect(find.text('Bugünkü kahvaltın tamam'), findsOneWidget);
  });

  testWidgets('yanlış şifreyle giriş hata gösterir', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = await LocalStore.open();
    await tester.pumpWidget(
      SabahMasasiApp(
        store: store,
        reminderScheduler: const NoopReminderScheduler(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('login-email')),
      'yok@ornek.com',
    );
    await tester.enterText(find.byKey(const Key('login-password')), '123456');
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();
    expect(find.text('E-posta veya şifre hatalı.'), findsOneWidget);
  });

  testWidgets(
    'seanstan yarıda çıkınca plan ve yazı kaybolmaz, seans sayılmaz',
    (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.6;
      addTearDown(tester.view.reset);

      SharedPreferences.setMockInitialValues({});
      final store = await LocalStore.open();
      await tester.pumpWidget(
        SabahMasasiApp(
          store: store,
          reminderScheduler: const NoopReminderScheduler(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Hesabın yok mu? Kayıt ol'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('register-name')), 'Can');
      await tester.enterText(
        find.byKey(const Key('register-email')),
        'can@ornek.com',
      );
      await tester.enterText(
        find.byKey(const Key('register-password')),
        'kahve123',
      );
      await tester.enterText(
        find.byKey(const Key('register-confirm')),
        'kahve123',
      );
      await tester.tap(find.byKey(const Key('register-submit')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('start-session')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('length-short')));
      await _pumpFrames(tester);
      await tester.tap(find.byKey(const Key('session-next')));
      await _pumpFrames(tester);

      // Odaklanma aşamasında iş yaz ve "Sonraki"ye basmadan çık.
      await tester.enterText(
        find.byKey(const Key('focus-task-0')),
        'Sunumu prova et',
      );
      await tester.tap(find.byTooltip('Seanstan çık'));
      await _pumpFrames(tester);
      expect(find.text('Seanstan çıkılsın mı?'), findsOneWidget);
      await tester.tap(find.text('Çık'));
      await _pumpFrames(tester, 10);

      expect(find.text('Bugünün menüsü'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Sunumu prova et'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Sunumu prova et'), findsOneWidget);
      expect(find.text('Seri başlamayı bekliyor'), findsOneWidget);
    },
  );

  testWidgets('profil ekranından hesap silinir', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues({});
    final store = await LocalStore.open();
    await tester.pumpWidget(
      SabahMasasiApp(
        store: store,
        reminderScheduler: const NoopReminderScheduler(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Hesabın yok mu? Kayıt ol'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('register-name')), 'Deniz');
    await tester.enterText(
      find.byKey(const Key('register-email')),
      'deniz@ornek.com',
    );
    await tester.enterText(
      find.byKey(const Key('register-password')),
      'kahve123',
    );
    await tester.enterText(
      find.byKey(const Key('register-confirm')),
      'kahve123',
    );
    await tester.tap(find.byKey(const Key('register-submit')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('delete-account')),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.byKey(const Key('delete-account')));
    await tester.pumpAndSettle();

    // Yanlış şifre: hesap silinmez.
    await tester.enterText(find.byKey(const Key('delete-password')), 'yanlis1');
    await tester.tap(find.byKey(const Key('delete-confirm')));
    await tester.pumpAndSettle();
    expect(find.text('Şifre hatalı.'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('delete-password')),
      'kahve123',
    );
    await tester.tap(find.byKey(const Key('delete-confirm')));
    await tester.pumpAndSettle();
    expect(find.text('Giriş yap'), findsOneWidget);

    // Silinen hesapla giriş yapılamaz.
    await tester.enterText(
      find.byKey(const Key('login-email')),
      'deniz@ornek.com',
    );
    await tester.enterText(find.byKey(const Key('login-password')), 'kahve123');
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();
    expect(find.text('E-posta veya şifre hatalı.'), findsOneWidget);
  });

  testWidgets(
    'kâğıda geç: menü PDF olarak açılır, kâğıtta yapılan sabah seriye sayılır',
    (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.6;
      addTearDown(tester.view.reset);

      SharedPreferences.setMockInitialValues({});
      final store = await LocalStore.open();
      await tester.pumpWidget(
        SabahMasasiApp(
          store: store,
          reminderScheduler: const NoopReminderScheduler(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hesabın yok mu? Kayıt ol'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('register-name')), 'Ece');
      await tester.enterText(
        find.byKey(const Key('register-email')),
        'ece@ornek.com',
      );
      await tester.enterText(
        find.byKey(const Key('register-password')),
        'kahve123',
      );
      await tester.enterText(
        find.byKey(const Key('register-confirm')),
        'kahve123',
      );
      await tester.tap(find.byKey(const Key('register-submit')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('go-paper')));
      await tester.pumpAndSettle();
      expect(find.text('Kâğıtta ne kadar vaktin var?'), findsOneWidget);
      await tester.tap(find.byKey(const Key('length-medium')));
      await _pumpFrames(tester, 10);
      expect(find.text('Kâğıda geç'), findsOneWidget);

      await tester.tap(find.byKey(const Key('paper-done')));
      await _pumpFrames(tester, 10);
      await tester.tap(find.byKey(const Key('paper-sudoku')));
      await tester.tap(find.byKey(const Key('paper-seating')));
      await tester.tap(find.text('İyi'));
      await tester.pump();
      await tester.tap(find.byKey(const Key('paper-save')));
      await _pumpFrames(tester, 10);

      expect(find.text('Bugünkü kahvaltın tamam'), findsOneWidget);
      expect(find.text('1 günlük seri'), findsOneWidget);
      // Seans bitmiş ama iş yazılmamış: kart ona göre konuşur.
      await tester.scrollUntilVisible(
        find.textContaining('Bugün için iş yazmadın'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.textContaining('Bugün için iş yazmadın'), findsOneWidget);

      await tester.tap(find.text('Profil'));
      await tester.pumpAndSettle();
      final puzzles = find.ancestor(
        of: find.text('Çözülen bulmaca'),
        matching: find.byType(StatTile),
      );
      expect(
        find.descendant(of: puzzles, matching: find.text('2')),
        findsOneWidget,
      );
    },
  );
}
