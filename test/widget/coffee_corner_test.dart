import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sabah_masasi/app.dart';
import 'package:sabah_masasi/core/theme.dart';
import 'package:sabah_masasi/data/cups.dart';
import 'package:sabah_masasi/data/journal_photos.dart';
import 'package:sabah_masasi/data/local_store.dart';
import 'package:sabah_masasi/data/user_data_repository.dart';
import 'package:sabah_masasi/models/journal_entry.dart';
import 'package:sabah_masasi/models/session.dart';
import 'package:sabah_masasi/screens/corner/coffee_corner_screen.dart';
import 'package:sabah_masasi/services/reminder_scheduler.dart';
import 'package:sabah_masasi/state/cup_provider.dart';
import 'package:sabah_masasi/state/journal_provider.dart';
import 'package:sabah_masasi/state/library_provider.dart';
import 'package:sabah_masasi/state/routine_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

SessionRecord _s(DateTime start, {int? mood, bool onPaper = false}) =>
    SessionRecord(
      id: start.toIso8601String(),
      startedAt: start,
      finishedAt: start.add(const Duration(minutes: 15)),
      length: SessionLength.short,
      moodScore: mood,
      onPaper: onPaper,
      pagesRead: 12,
    );

void main() {
  setUpAll(() async {
    Intl.defaultLocale = 'tr_TR';
    await initializeDateFormatting('tr_TR');
  });

  Future<CupProvider> pumpCorner(
    WidgetTester tester, {
    Size size = const Size(1080, 2400),
    double ratio = 2.6,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = ratio;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues({});
    final store = await LocalStore.open();
    final repo = LocalUserDataRepository(store, 'u1');
    await repo.saveSessions([
      _s(DateTime(2026, 12, 20, 7), onPaper: true),
      _s(DateTime(2026, 12, 21, 7), mood: 5),
      _s(DateTime(2026, 12, 22, 7), mood: 2),
    ]);
    await repo.saveJournal([
      JournalEntry(
        id: 'j1',
        createdAt: DateTime(2026, 12, 21, 7, 20),
        text: 'Pencereden gelen ışık güzeldi.',
        mood: Mood.great,
      ),
    ]);
    final routine = RoutineProvider(
      repo,
      clock: () => DateTime(2026, 12, 22, 9),
    );
    final library = LibraryProvider(repo);
    final journal = JournalProvider(repo, PrefsPhotoStore(store, 'u1'));
    final cups = CupProvider(repo);
    await Future.wait([
      routine.load(),
      library.load(),
      journal.load(),
      cups.load(),
    ]);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: routine),
          ChangeNotifierProvider.value(value: library),
          ChangeNotifierProvider.value(value: journal),
          ChangeNotifierProvider.value(value: cups),
        ],
        child: MaterialApp(
          theme: buildAppTheme(),
          home: const CoffeeCornerScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return cups;
  }

  testWidgets('ay haritası, gün özeti ve ay geçişi', (tester) async {
    await pumpCorner(tester);
    expect(find.text('Kahve köşesi'), findsOneWidget);
    expect(find.text('Aralık 2026'), findsOneWidget);
    expect(find.text('3 fincan'), findsOneWidget);

    // Gelecek aya geçilemez.
    final next = tester.widget<IconButton>(find.byKey(const Key('month-next')));
    expect(next.onPressed, isNull);

    await tester.tap(find.byKey(const Key('day-2026-12-21')));
    await tester.pumpAndSettle();
    expect(find.text('Masada geçen süre'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text('Harika'),
      ),
      findsOneWidget,
    );
    expect(find.text('Pencereden gelen ışık güzeldi.'), findsOneWidget);
    Navigator.of(tester.element(find.text('Masada geçen süre'))).pop();
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('month-prev')));
    await tester.pumpAndSettle();
    expect(find.text('Kasım 2026'), findsOneWidget);
    expect(find.text('Henüz fincan yok'), findsOneWidget);
  });

  testWidgets('küçük telefonda gün özeti ve fincan sayfası taşmaz', (
    tester,
  ) async {
    // 360x640 mantıksal piksel, büyük yazı boyutu.
    await pumpCorner(tester, size: const Size(720, 1280), ratio: 2);
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('day-2026-12-21')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('day-2026-12-21')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Masada geçen süre'), findsOneWidget);
    Navigator.of(tester.element(find.text('Masada geçen süre'))).pop();
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.byKey(const Key('cup-kraft')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.byKey(const Key('cup-kraft')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('cup-kraft')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Bunu kullan'), findsOneWidget);
  });

  testWidgets('yıl görünümü özeti', (tester) async {
    await pumpCorner(tester);
    await tester.tap(find.text('Yıl'));
    await tester.pumpAndSettle();
    expect(find.text('2026'), findsOneWidget);
    expect(find.byKey(const Key('year-mornings')), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const Key('year-mornings'))).data,
      '3',
    );
  });

  testWidgets('raf: kilitli koşul görünür, açık fincan seçilir', (
    tester,
  ) async {
    final cups = await pumpCorner(tester);
    await tester.scrollUntilVisible(
      find.byKey(const Key('cup-kraft')),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('7 günlük seriye ulaş'), findsOneWidget);

    await tester.tap(find.byKey(const Key('cup-kraft')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bunu kullan'));
    await tester.pumpAndSettle();
    expect(cups.selected, CupStyle.kraft);

    // Kilitli fincan seçilemez.
    await tester.tap(find.byKey(const Key('cup-gilded')));
    await tester.pumpAndSettle();
    expect(find.text('Bunu kullan'), findsNothing);
  });

  testWidgets('Bugün ekranındaki fincan kartı köşeyi açar', (tester) async {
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
    await tester.enterText(find.byKey(const Key('register-name')), 'Elif');
    await tester.enterText(
      find.byKey(const Key('register-email')),
      'e@ornek.com',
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

    await tester.tap(find.byKey(const Key('open-corner')));
    await tester.pumpAndSettle();
    expect(find.text('Kahve köşesi'), findsOneWidget);
    expect(find.text('Raf'), findsOneWidget);
  });
}
