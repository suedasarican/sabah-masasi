import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sabah_masasi/core/theme.dart';
import 'package:sabah_masasi/models/quote.dart';
import 'package:sabah_masasi/data/local_store.dart';
import 'package:sabah_masasi/data/user_data_repository.dart';
import 'package:sabah_masasi/screens/quotes/quote_editor.dart';
import 'package:sabah_masasi/state/library_provider.dart';
import 'package:sabah_masasi/state/quote_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Diske yazma telefonda zaman alır; testte de yavaşlatıyoruz.
class _SlowRepo extends LocalUserDataRepository {
  _SlowRepo(super.store, super.userId);

  @override
  Future<void> saveQuotes(List<Quote> quotes) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    await super.saveQuotes(quotes);
  }
}

void main() {
  testWidgets('Deftere ekle\'ye çift dokunmak tek alıntı kaydeder', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final repo = _SlowRepo(await LocalStore.open(), 'u1');
    final library = LibraryProvider(repo);
    final quotes = QuoteProvider(repo);
    await library.load();
    await quotes.load();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: library),
          ChangeNotifierProvider.value(value: quotes),
        ],
        child: MaterialApp(
          theme: buildAppTheme(),
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showQuoteEditor(context),
                child: const Text('aç'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('aç'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('quote-book')),
      'Saatleri Ayarlama Enstitüsü',
    );
    await tester.enterText(find.byKey(const Key('quote-text')), 'Bir cümle.');
    await tester.ensureVisible(find.byKey(const Key('quote-save')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('quote-save')));
    await tester.tap(find.byKey(const Key('quote-save')), warnIfMissed: false);
    await tester.pumpAndSettle();

    expect(quotes.quotes, hasLength(1));
  });
}
