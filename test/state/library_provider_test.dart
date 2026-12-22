import 'package:flutter_test/flutter_test.dart';
import 'package:sabah_masasi/data/local_store.dart';
import 'package:sabah_masasi/data/user_data_repository.dart';
import 'package:sabah_masasi/models/book.dart';
import 'package:sabah_masasi/state/library_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late LocalUserDataRepository repo;
  late LibraryProvider lib;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    repo = LocalUserDataRepository(await LocalStore.open(), 'u1');
    lib = LibraryProvider(repo);
    await lib.load();
  });

  test('"Bitti" olarak eklenen kitap son sayfada ve tarihlidir', () async {
    final b = await lib.add(
      title: 'Satranç',
      pageCount: 80,
      status: BookStatus.finished,
    );
    expect(b.currentPage, 80);
    expect(b.finishedAt, isNotNull);
  });

  test(
    'eski sürümde 0. sayfada kalmış bitmiş kitap yüklenirken düzelir',
    () async {
      await repo.saveBooks([
        Book(
          id: 'a',
          title: 'Yabancı',
          authors: const [],
          status: BookStatus.finished,
          addedAt: DateTime(2026),
          pageCount: 120,
        ),
      ]);
      await lib.load();
      expect(lib.byId('a')!.currentPage, 120);
    },
  );

  test('bitmiş kitap yeniden okunurken %100 kalmaz', () async {
    final b = await lib.add(
      title: 'Yabancı',
      pageCount: 120,
      status: BookStatus.finished,
    );
    await lib.setStatus(b.id, BookStatus.reading);
    expect(lib.byId(b.id)!.progress, 0);
  });

  test('yanlışlıkla "Bitti" yapılıp geri alınınca sayfa korunur', () async {
    final b = await lib.add(title: 'Yabancı', pageCount: 120);
    await lib.updateProgress(b.id, 45);
    await lib.setStatus(b.id, BookStatus.finished);
    await lib.setStatus(b.id, BookStatus.reading);
    expect(lib.byId(b.id)!.currentPage, 45);
  });

  test('sayfa sayısı düzeltilince bitmiş kitap son sayfada kalır', () async {
    final b = await lib.add(
      title: 'Yabancı',
      pageCount: 120,
      status: BookStatus.finished,
    );
    await lib.updateDetails(b.id, pageCount: 140);
    expect(lib.byId(b.id)!.currentPage, 140);
  });

  test('aynı kitap: Türkçe harfler ve yazar dikkate alınır', () async {
    await lib.add(title: 'Kırmızı Pazartesi', authors: ['G. G. Márquez']);
    expect(
      lib.contains(title: 'KIRMIZI  PAZARTESİ', authors: ['G.G. Márquez']),
      isTrue,
    );
    expect(lib.contains(title: 'Kırmızı Pazartesi'), isTrue);
    expect(
      lib.contains(title: 'Kırmızı Pazartesi', authors: ['Başka Yazar']),
      isFalse,
    );
  });
}
