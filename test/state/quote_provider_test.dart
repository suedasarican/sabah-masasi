import 'package:flutter_test/flutter_test.dart';
import 'package:sabah_masasi/data/local_store.dart';
import 'package:sabah_masasi/data/user_data_repository.dart';
import 'package:sabah_masasi/state/quote_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late LocalStore store;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    store = await LocalStore.open();
  });

  QuoteProvider make(String uid) =>
      QuoteProvider(LocalUserDataRepository(store, uid));

  test('alıntı eklenir, kalıcıdır ve kullanıcılar arasında karışmaz', () async {
    final q = make('u1');
    await q.load();
    final added = await q.add(
      text: '  İnsan yaşadıkça değişir.  ',
      bookTitle: 'Kürk Mantolu Madonna',
      author: 'Sabahattin Ali',
      bookId: 'b1',
      page: 42,
    );
    expect(added, isNotNull);
    expect(added!.text, 'İnsan yaşadıkça değişir.');

    final reloaded = make('u1');
    await reloaded.load();
    expect(reloaded.quotes.single.page, 42);
    expect(reloaded.quotes.single.bookTitle, 'Kürk Mantolu Madonna');
    expect(reloaded.quotes.single.author, 'Sabahattin Ali');

    final other = make('u2');
    await other.load();
    expect(other.quotes, isEmpty);
  });

  test('boş metin kaydedilmez', () async {
    final q = make('u1');
    await q.load();
    expect(await q.add(text: '   ', bookTitle: 'X'), isNull);
    expect(q.quotes, isEmpty);
  });

  test('en yeni üstte; kitaba göre süzülür; silinir', () async {
    final q = make('u1');
    await q.load();
    final a = await q.add(text: 'bir', bookTitle: 'A', bookId: 'a');
    await Future<void>.delayed(const Duration(milliseconds: 2));
    await q.add(text: 'iki', bookTitle: 'B', bookId: 'b');
    await Future<void>.delayed(const Duration(milliseconds: 2));
    await q.add(text: 'üç', bookTitle: 'A', bookId: 'a');

    expect(q.quotes.map((e) => e.text), ['üç', 'iki', 'bir']);
    expect(q.forBook('A').map((e) => e.text), ['üç', 'bir']);
    expect(q.bookTitles, ['A', 'B']);

    await q.remove(a!.id);
    final reloaded = make('u1');
    await reloaded.load();
    expect(reloaded.quotes.map((e) => e.text), ['üç', 'iki']);
  });

  test('sıfır ya da eksi sayfa numarası kaydedilmez', () async {
    final q = make('u1');
    await q.load();
    expect((await q.add(text: 'a', bookTitle: 'X', page: 0))!.page, isNull);
    expect((await q.add(text: 'b', bookTitle: 'X', page: -5))!.page, isNull);
    expect((await q.add(text: 'c', bookTitle: 'X', page: 7))!.page, 7);
  });
}
