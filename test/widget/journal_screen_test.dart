import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sabah_masasi/core/date_utils.dart';
import 'package:sabah_masasi/core/theme.dart';
import 'package:sabah_masasi/data/auth_repository.dart';
import 'package:sabah_masasi/data/journal_photos.dart';
import 'package:sabah_masasi/data/local_store.dart';
import 'package:sabah_masasi/data/user_data_repository.dart';
import 'package:sabah_masasi/models/daily_plan.dart';
import 'package:sabah_masasi/models/journal_entry.dart';
import 'package:sabah_masasi/screens/journal/entry_card.dart';
import 'package:sabah_masasi/screens/journal/journal_photo.dart';
import 'package:sabah_masasi/screens/journal/journal_screen.dart';
import 'package:sabah_masasi/services/journal_files.dart';
import 'package:sabah_masasi/state/auth_provider.dart';
import 'package:sabah_masasi/state/journal_lock_provider.dart';
import 'package:sabah_masasi/state/journal_provider.dart';
import 'package:sabah_masasi/state/routine_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 1x1 şeffaf PNG.
final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
);

class _FakeFiles implements JournalFiles {
  Uint8List? saved;

  @override
  Future<Uint8List?> pickPhoto() async => _png;

  @override
  Future<bool> saveBackup(String fileName, Uint8List bytes) async {
    saved = bytes;
    return true;
  }

  @override
  Future<Uint8List?> openBackup() async => saved;
}

class _App {
  late JournalProvider journal;
  late JournalLockProvider lock;
  late LocalUserDataRepository repo;
  final files = _FakeFiles();
}

Future<_App> _open(
  WidgetTester tester, {
  Size size = const Size(411, 900),
  double textScale = 1,
  Future<void> Function(_App app)? seed,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  SharedPreferences.setMockInitialValues({});
  final store = await LocalStore.open();
  final auth = AuthProvider(LocalAuthRepository(store));
  await auth.register('Elif', 'elif@ornek.com', 'kahve123');
  final app = _App();
  app.repo = LocalUserDataRepository(store, 'u1');
  app.journal = JournalProvider(app.repo, PrefsPhotoStore(store, 'u1'));
  app.lock = JournalLockProvider(app.repo);
  await app.journal.load();
  await app.lock.load();
  await seed?.call(app);
  final routine = RoutineProvider(app.repo);
  await routine.load();
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: auth),
        ChangeNotifierProvider.value(value: app.journal),
        ChangeNotifierProvider.value(value: app.lock),
        ChangeNotifierProvider.value(value: routine),
        Provider<JournalFiles>.value(value: app.files),
      ],
      child: MaterialApp(theme: buildAppTheme(), home: const JournalScreen()),
    ),
  );
  await tester.pumpAndSettle();
  return app;
}

Future<void> _tapVisible(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => initializeDateFormatting('tr_TR'));

  testWidgets('duyguyla sayfa yaz, favorile, düzenle, süz, sil', (
    tester,
  ) async {
    final app = await _open(tester);
    expect(find.textContaining('sayfası henüz boş'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('today-peaceful')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('journal-title')),
      'Biraz yavaşlamak',
    );
    await tester.enterText(find.byKey(const Key('journal-text')), 'Çay içtim.');
    await _tapVisible(tester, find.byKey(const Key('journal-prompt')));
    await _tapVisible(tester, find.byKey(const Key('journal-add-photo')));
    expect(find.byType(JournalPhoto), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('journal-tag')));
    await tester.enterText(
      find.byKey(const Key('journal-tag')),
      '#Huzur İÇDÖKME',
    );
    // Çift dokunuş tek sayfa kaydeder.
    await tester.tap(find.byKey(const Key('journal-save')));
    await tester.tap(find.byKey(const Key('journal-save')));
    await tester.pumpAndSettle();

    final e = app.journal.entries.single;
    expect(e.feelings, [Feeling.peaceful]);
    expect(e.tags, ['huzur', 'içdökme']);
    expect(e.photos, hasLength(1));
    expect(e.prompt, isNotNull);
    expect(find.textContaining('Kendi notum'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(MoodSlip),
        matching: find.text('Huzurlu'),
      ),
      findsOneWidget,
    );

    await _tapVisible(tester, find.byKey(ValueKey('favorite-${e.id}')));
    expect(find.text('Favoriler (1)'), findsOneWidget);

    await _tapVisible(tester, find.text('Biraz yavaşlamak'));
    await tester.tap(find.byTooltip('Düzenle'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('journal-text')),
      'Kahve içtim.',
    );
    await tester.tap(find.byKey(const Key('journal-save')));
    await tester.pumpAndSettle();
    final edited = app.journal.entries.single;
    expect(edited.text, 'Kahve içtim.');
    expect(edited.favorite, isTrue);
    expect(edited.createdAt, e.createdAt);

    await tester.tap(find.byTooltip('Sayfayı sil'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sil'));
    await tester.pumpAndSettle();
    expect(app.journal.entries, isEmpty);
    expect(find.textContaining('sayfası henüz boş'), findsOneWidget);
  });

  testWidgets('kapanan sayfa taslaktan devam eder; vazgeçince silinir', (
    tester,
  ) async {
    final app = await _open(tester);
    await tester.tap(find.byKey(const Key('journal-write')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('journal-text')), 'Yarım');
    await tester.pump(const Duration(seconds: 1));
    // Kaydetmeden, uygulama kapansa bile taslak depodadır.
    expect((await app.journal.loadDraft('new'))!.text, 'Yarım');

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Taslak bırak'));
    await tester.pumpAndSettle();
    expect(app.journal.entries, isEmpty);

    await tester.tap(find.byKey(const Key('journal-write')));
    await tester.pumpAndSettle();
    expect(find.text('Taslağın geri yüklendi.'), findsOneWidget);
    expect(find.text('Yarım'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sil ve çık'));
    await tester.pumpAndSettle();
    expect(await app.journal.loadDraft('new'), isNull);
  });

  testWidgets('PIN: arka plana geçince kilitlenir, yazılan sayfa korunur', (
    tester,
  ) async {
    final app = await _open(
      tester,
      seed: (a) async => a.journal.add(text: 'Gizli yazı'),
    );
    await tester.tap(find.byKey(const Key('journal-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('PIN ile kilitle'));
    await tester.pumpAndSettle();
    for (var i = 0; i < 2; i++) {
      await tester.enterText(find.byKey(const Key('journal-pin')), '2580');
      await tester.pumpAndSettle();
    }
    expect(app.lock.enabled, isTrue);

    await tester.tap(find.byKey(const Key('journal-write')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('journal-text')), 'Devam eden');
    for (final s in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    await tester.pumpAndSettle();
    expect(find.text('Günlüğün kilitli'), findsOneWidget);
    expect(find.text('Devam eden'), findsNothing);

    await tester.enterText(find.byKey(const Key('journal-pin')), '1111');
    await tester.pumpAndSettle();
    expect(find.textContaining('PIN yanlış'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('journal-pin')), '2580');
    await tester.pumpAndSettle();
    expect(find.text('Devam eden'), findsOneWidget);

    // Unutulan PIN hesap şifresiyle kaldırılır.
    app.lock.lock();
    await tester.pumpAndSettle();
    await tester.tap(find.text('PIN\'imi unuttum'));
    await tester.pumpAndSettle();
    final password = find.byKey(const Key('journal-account-password'));
    await tester.enterText(password, 'yanlis');
    await tester.tap(find.text('Kaldır'));
    await tester.pumpAndSettle();
    expect(app.lock.enabled, isTrue);
    await tester.enterText(password, 'kahve123');
    await tester.tap(find.text('Kaldır'));
    await tester.pumpAndSettle();
    expect(app.lock.enabled, isFalse);
    expect(find.text('Devam eden'), findsOneWidget);
  });

  testWidgets('duygu takvimi günün sorusunu gösterir, dağılım süzer', (
    tester,
  ) async {
    await _open(
      tester,
      seed: (a) async {
        await a.journal.add(text: 'Mutlu sayfa', feelings: [Feeling.happy]);
        await a.journal.add(text: 'Yorgun sayfa', feelings: [Feeling.tired]);
        await a.repo.savePlan(
          DailyPlan(
            day: dayKey(DateTime.now()),
            question: 'Bugün hangi duyguyla uyandın?',
            answer: 'Sakin uyandım',
          ),
        );
      },
    );
    await tester.tap(find.text('Duygular'));
    await tester.pumpAndSettle();
    expect(find.text('Sakin uyandım'), findsOneWidget);
    final bar = find.byKey(const ValueKey('mood-bar-Mutlu'));
    await tester.scrollUntilVisible(
      bar,
      300,
      scrollable: find
          .descendant(
            of: find.byType(TabBarView),
            matching: find.byWidgetPredicate(
              (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
            ),
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tester.tap(bar);
    await tester.pumpAndSettle();
    expect(find.text('Mutlu sayfa'), findsOneWidget);
    expect(find.text('Yorgun sayfa'), findsNothing);
  });

  testWidgets('tek defter: her gün bir sayfa, cevap ve yazılar bir arada', (
    tester,
  ) async {
    final now = DateTime.now();
    final old = DateTime(now.year, now.month, now.day - 3, 9);
    final answered = DateTime(now.year, now.month, now.day - 1);
    await _open(
      tester,
      seed: (a) async {
        await a.repo.saveJournal([
          JournalEntry(id: 'e1', createdAt: old, text: 'Kendi eklediğim'),
          JournalEntry(
            id: 'e2',
            createdAt: old.subtract(const Duration(hours: 1)),
            text: 'Seansta yazdığım',
            fromSession: true,
          ),
        ]);
        for (final (d, answer) in [(old, 'Eski cevap'), (answered, 'Dünkü')]) {
          await a.repo.savePlan(
            DailyPlan(day: dayKey(d), question: 'Soru?', answer: answer),
          );
        }
        await a.journal.load();
      },
    );
    expect(find.text('Sayfa 3 / 3'), findsOneWidget);
    await tester.tap(find.byTooltip('Önceki sayfa'));
    await tester.pumpAndSettle();
    expect(find.text('Dünkü'), findsOneWidget);

    // Parmakla sağa kaydırınca bir önceki yazılı gün açılır.
    await tester.fling(
      find.byKey(const Key('diary-pages')),
      const Offset(300, 0),
      1000,
    );
    await tester.pumpAndSettle();
    expect(find.text('Sayfa 1 / 3'), findsOneWidget);
    expect(find.text('Eski cevap'), findsOneWidget);
    expect(find.textContaining('Sabah seansı'), findsOneWidget);
    expect(find.textContaining('Kendi notum'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Seansta yazdığım')).dy,
      lessThan(tester.getTopLeft(find.text('Kendi eklediğim')).dy),
    );
    // Yerine oturan sayfadaki yazı dokununca açılır.
    await tester.tap(find.text('Seansta yazdığım'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Düzenle'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Bugüne dön'));
    await tester.pumpAndSettle();
    expect(find.text('Sayfa 3 / 3'), findsOneWidget);
  });

  testWidgets('menüden yedek alınır ve geri yüklenir', (tester) async {
    final app = await _open(
      tester,
      seed: (a) async => a.journal.add(text: 'Yedeklenecek'),
    );
    Future<void> menu(String item) async {
      await tester.tap(find.byKey(const Key('journal-menu')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(item));
      await tester.pumpAndSettle();
    }

    await menu('Yedek al');
    await tester.tap(find.text('Devam'));
    await tester.pumpAndSettle();
    expect(app.files.saved, isNotNull);
    await app.journal.remove(app.journal.entries.single.id);
    await tester.pumpAndSettle();
    await menu('Yedekten geri yükle');
    expect(app.journal.entries.single.text, 'Yedeklenecek');
  });

  for (final (size, scale) in [
    (const Size(320, 568), 1.6),
    (const Size(900, 700), 1.0),
  ]) {
    testWidgets('taşma olmaz: $size x$scale', (tester) async {
      await _open(
        tester,
        size: size,
        textScale: scale,
        seed: (a) async {
          for (var i = 0; i < 6; i++) {
            await a.journal.add(
              title: 'Oldukça uzun bir başlık yazılmış sayfa $i',
              text: 'Uzun uzun yazılmış bir günlük sayfası. ' * 8,
              feelings: [Feeling.melancholic, Feeling.thoughtful],
              tags: ['farkındalık', 'çokuzunbiretiketkullanıldığında' * 2],
            );
          }
        },
      );
      expect(tester.takeException(), isNull);
      await tester.tap(find.byKey(const Key('journal-search')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('journal-search')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Duygular'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.byKey(const Key('journal-write')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await _tapVisible(tester, find.text('Daha fazla'));
      expect(tester.takeException(), isNull);
    });
  }
}
