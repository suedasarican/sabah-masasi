import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sabah_masasi/core/theme.dart';
import 'package:sabah_masasi/data/local_store.dart';
import 'package:sabah_masasi/data/user_data_repository.dart';
import 'package:sabah_masasi/games/word_search/word_search.dart';
import 'package:sabah_masasi/models/book.dart';
import 'package:sabah_masasi/models/session.dart';
import 'package:sabah_masasi/screens/session/session_screen.dart';
import 'package:sabah_masasi/screens/session/stages/peak_stage.dart';
import 'package:sabah_masasi/state/library_provider.dart';
import 'package:sabah_masasi/state/quote_provider.dart';
import 'package:sabah_masasi/state/session_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<
    ({
      StageHooks hooks,
      QuoteProvider quotes,
      LibraryProvider library,
      SessionController session,
    })
  >
  pumpPeak(WidgetTester tester) async {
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
      status: BookStatus.reading,
    );
    final session = SessionController(
      length: SessionLength.short,
      autoStartTimer: false,
    );
    addTearDown(session.dispose);
    final hooks = StageHooks();
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: library),
          ChangeNotifierProvider.value(value: quotes),
          ChangeNotifierProvider.value(value: session),
        ],
        child: MaterialApp(
          theme: buildAppTheme(),
          home: Scaffold(
            body: SingleChildScrollView(
              child: PeakStage(
                hooks: hooks,
                themeName: 'Kahvaltı',
                puzzle: WordSearchGenerator(Random(1))
                    .generate(['ÇAY', 'PEYNİR']),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Okuma bloğu'));
    await tester.pumpAndSettle();
    return (hooks: hooks, quotes: quotes, library: library, session: session);
  }

  testWidgets('okuma bloğundaki cümle sayfasıyla deftere eklenir', (
    tester,
  ) async {
    final r = await pumpPeak(tester);
    await tester.enterText(find.byKey(const Key('peak-page')), '30');
    await tester.enterText(find.byKey(const Key('peak-quote')), 'Bir cümle.');
    await r.hooks.onLeave!();
    final q = r.quotes.quotes.single;
    expect(q.text, 'Bir cümle.');
    expect(q.page, 30);
    expect(q.bookTitle, 'Kürk Mantolu Madonna');
    expect(q.author, 'Sabahattin Ali');
    expect(r.session.pagesRead, 30);
  });

  testWidgets('sayfa yazılmasa da cümle kaydedilir', (tester) async {
    final r = await pumpPeak(tester);
    await tester.enterText(find.byKey(const Key('peak-quote')), 'Sayfasız.');
    await r.hooks.onLeave!();
    expect(r.quotes.quotes.single.page, isNull);
    expect(r.session.pagesRead, 0);
  });

  testWidgets('cümle boşsa yalnızca sayfa kaydedilir', (tester) async {
    final r = await pumpPeak(tester);
    await tester.enterText(find.byKey(const Key('peak-page')), '12');
    await r.hooks.onLeave!();
    expect(r.quotes.quotes, isEmpty);
    expect(r.session.pagesRead, 12);
  });
}
