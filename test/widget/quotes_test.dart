import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sabah_masasi/core/theme.dart';
import 'package:sabah_masasi/data/local_store.dart';
import 'package:sabah_masasi/data/user_data_repository.dart';
import 'package:sabah_masasi/screens/library/library_screen.dart';
import 'package:sabah_masasi/data/book_search_service.dart';
import 'package:sabah_masasi/state/library_provider.dart';
import 'package:sabah_masasi/state/quote_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() async {
    Intl.defaultLocale = 'tr_TR';
    await initializeDateFormatting('tr_TR');
  });

  Future<QuoteProvider> pumpLibrary(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final repo = LocalUserDataRepository(await LocalStore.open(), 'u1');
    final library = LibraryProvider(repo);
    final quotes = QuoteProvider(repo);
    await library.load();
    await quotes.load();
    await library.add(
      title: 'Kürk Mantolu Madonna',
      authors: ['Sabahattin Ali'],
      pageCount: 160,
    );
    await library.add(title: 'Tutunamayanlar', pageCount: 724);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<BookSearchService>(create: (_) => BookSearchService()),
          ChangeNotifierProvider.value(value: library),
          ChangeNotifierProvider.value(value: quotes),
        ],
        child: MaterialApp(theme: buildAppTheme(), home: const LibraryScreen()),
      ),
    );
    await tester.pumpAndSettle();
    return quotes;
  }

  testWidgets('defter boşken sakin bir boş durum gösterir', (tester) async {
    await pumpLibrary(tester);
    await tester.tap(find.byKey(const Key('open-quotes')));
    await tester.pumpAndSettle();
    expect(find.text('Alıntı defteri'), findsOneWidget);
    expect(find.text('Defterin henüz boş'), findsOneWidget);
  });

  testWidgets('kitap detayından alıntı eklenir, defterde görünür', (
    tester,
  ) async {
    final quotes = await pumpLibrary(tester);
    // Raftaki kitabın sırtına, sonra öne çıkan kartın "aç" düğmesine dokun.
    final library = tester
        .element(find.byType(LibraryScreen))
        .read<LibraryProvider>();
    final book = library.books.firstWhere(
      (b) => b.title == 'Kürk Mantolu Madonna',
    );
    await tester.tap(find.byKey(ValueKey('spine-${book.id}')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('open-book')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('book-add-quote')),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.byKey(const Key('book-add-quote')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('quote-text')),
      'Hayatta hiçbir şey tesadüf değildir.',
    );
    await tester.enterText(find.byKey(const Key('quote-page')), '42');
    await tester.tap(find.byKey(const Key('quote-save')));
    await tester.pumpAndSettle();

    final q = quotes.quotes.single;
    expect(q.bookTitle, 'Kürk Mantolu Madonna');
    expect(q.author, 'Sabahattin Ali');
    expect(q.page, 42);
    expect(q.bookId, isNotNull);
  });

  testWidgets('defterde süzme ve uzun basarak silme', (tester) async {
    final quotes = await pumpLibrary(tester);
    await quotes.add(
      text: 'Birinci cümle.',
      bookTitle: 'Kürk Mantolu Madonna',
      page: 10,
    );
    await quotes.add(text: 'İkinci cümle.', bookTitle: 'Tutunamayanlar');
    await tester.tap(find.byKey(const Key('open-quotes')));
    await tester.pumpAndSettle();
    expect(find.text('Birinci cümle.'), findsOneWidget);
    expect(find.text('İkinci cümle.'), findsOneWidget);
    expect(find.text('s. 10'), findsOneWidget);

    final chip = find.widgetWithText(
      ChoiceChip,
      'Tutunamayanlar',
      skipOffstage: false,
    );
    await tester.ensureVisible(chip);
    await tester.pumpAndSettle();
    await tester.tap(chip);
    await tester.pumpAndSettle();
    expect(find.text('Birinci cümle.'), findsNothing);
    expect(find.text('İkinci cümle.'), findsOneWidget);

    await tester.longPress(find.text('İkinci cümle.'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sil'));
    await tester.pumpAndSettle();
    expect(quotes.quotes.map((e) => e.text), ['Birinci cümle.']);
    // Süzülen kitabın son alıntısı silinince filtre "Tümü"ne döner.
    expect(find.text('Birinci cümle.'), findsOneWidget);
  });

  testWidgets('defterden yeni alıntı: kitap seçilir, boş metin kaydedilmez', (
    tester,
  ) async {
    final quotes = await pumpLibrary(tester);
    await tester.tap(find.byKey(const Key('open-quotes')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('quotes-add')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('quote-save')));
    await tester.pumpAndSettle();
    expect(find.text('Alıntıyı yaz'), findsOneWidget);
    expect(quotes.quotes, isEmpty);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Tutunamayanlar'));
    await tester.enterText(find.byKey(const Key('quote-text')), 'Bir cümle.');
    await tester.tap(find.byKey(const Key('quote-save')));
    await tester.pumpAndSettle();
    expect(quotes.quotes.single.bookTitle, 'Tutunamayanlar');
    expect(quotes.quotes.single.page, isNull);
    expect(find.text('Bir cümle.'), findsOneWidget);
  });
}
