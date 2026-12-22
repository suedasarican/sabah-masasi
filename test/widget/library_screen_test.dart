import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sabah_masasi/core/theme.dart';
import 'package:sabah_masasi/data/book_search_service.dart';
import 'package:sabah_masasi/data/local_store.dart';
import 'package:sabah_masasi/data/user_data_repository.dart';
import 'package:sabah_masasi/models/book.dart';
import 'package:sabah_masasi/screens/library/library_screen.dart';
import 'package:sabah_masasi/state/library_provider.dart';
import 'package:sabah_masasi/state/quote_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeSearch extends BookSearchService {
  @override
  Future<List<BookSearchResult>> search(String query) async => const [
    BookSearchResult(
      title: 'İnce Memed',
      authors: ['Yaşar Kemal'],
      pageCount: 436,
    ),
  ];
}

Future<LibraryProvider> _open(
  WidgetTester tester, {
  Size size = const Size(411, 850),
  double textScale = 1,
  Future<void> Function(LibraryProvider lib)? seed,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  SharedPreferences.setMockInitialValues({});
  final repo = LocalUserDataRepository(await LocalStore.open(), 'u1');
  final lib = LibraryProvider(repo);
  final quotes = QuoteProvider(repo);
  await quotes.load();
  await lib.load();
  await seed?.call(lib);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: lib),
        ChangeNotifierProvider.value(value: quotes),
        Provider<BookSearchService>(create: (_) => _FakeSearch()),
      ],
      child: MaterialApp(theme: buildAppTheme(), home: const LibraryScreen()),
    ),
  );
  await tester.pumpAndSettle();
  return lib;
}

Finder _spine(Book b) => find.byKey(ValueKey('spine-${b.id}'));

void main() {
  setUpAll(() => initializeDateFormatting('tr_TR'));

  testWidgets('aranıp eklenen kitap kendi sekmesinin rafında belirir', (
    tester,
  ) async {
    final lib = await _open(tester);
    expect(find.text('Şu an okuduğun kitap yok'), findsOneWidget);

    await tester.tap(find.byKey(const Key('add-book')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('book-search-field')), 'ince');
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Kitaplığa ekle'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Okunacak').last);
    await tester.pumpAndSettle();

    final book = lib.books.single;
    expect(book.status, BookStatus.toRead);
    expect(find.text('Okunacak (1)'), findsOneWidget);
    expect(_spine(book).hitTestable(), findsOneWidget);
  });

  testWidgets('kitaba dokun, incele, durumunu değiştir: raf değiştirir', (
    tester,
  ) async {
    final lib = await _open(
      tester,
      seed: (lib) async {
        for (var i = 0; i < 6; i++) {
          await lib.add(title: 'Kitap $i', pageCount: 100 + i * 90);
        }
      },
    );
    final book = lib.books[2];
    await tester.tap(_spine(book));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('open-book')));
    await tester.pumpAndSettle();
    expect(find.text('Kitaplıktan kaldır'), findsOneWidget);

    // Yanlış sayfa sayısı düzeltilebilir.
    await tester.tap(find.byKey(const Key('edit-page-count')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('page-count-field')), '333');
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();
    expect(lib.byId(book.id)!.pageCount, 333);

    await tester.tap(
      find.descendant(
        of: find.byType(SegmentedButton<BookStatus>),
        matching: find.text('Bitti'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(200, 20));
    await tester.pumpAndSettle();
    expect(find.text('Okunuyor (5)'), findsOneWidget);
    expect(_spine(book), findsNothing);
    await tester.tap(find.text('Bitti (1)'));
    await tester.pumpAndSettle();
    expect(_spine(book), findsOneWidget);
  });

  for (final (size, scale) in [
    (const Size(320, 568), 1.6),
    (const Size(411, 850), 1.0),
    (const Size(900, 700), 1.0),
  ]) {
    testWidgets('her raftaki kitap açılır, taşma olmaz: $size x$scale', (
      tester,
    ) async {
      final lib = await _open(
        tester,
        size: size,
        textScale: scale,
        seed: (lib) async {
          for (var i = 0; i < 30; i++) {
            await lib.add(
              title: i.isEven ? 'Kısa $i' : 'Saatleri Ayarlama Enstitüsü $i',
              authors: const ['Ahmet Hamdi Tanpınar'],
              pageCount: i * 40,
            );
          }
        },
      );
      for (final i in [0, 7, 15, 29]) {
        final spine = _spine(lib.books[i]);
        await tester.ensureVisible(spine);
        await tester.pumpAndSettle();
        await tester.tap(spine);
        await tester.pumpAndSettle();
        expect(find.byKey(ValueKey('card-${lib.books[i].id}')), findsOneWidget);
        expect(
          find.byKey(const Key('open-book')).hitTestable(),
          findsOneWidget,
        );
        // Kapağa dokunmak da detayları açar (küçük ekranda kapak yarım kalabilir).
        final cover = find
            .byKey(ValueKey('cover-${lib.books[i].id}'))
            .hitTestable();
        await tester.tap(
          cover.evaluate().isEmpty ? find.byKey(const Key('open-book')) : cover,
        );
        await tester.pumpAndSettle();
        expect(find.text('Kitaplıktan kaldır'), findsOneWidget);
        await tester.tapAt(const Offset(5, 5));
        await tester.pumpAndSettle();
        // Boş yere dokununca kitap rafa döner.
        await tester.tapAt(Offset(4, size.height / 2));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('open-book')), findsNothing);
      }
      expect(tester.takeException(), isNull);
    });
  }
}
