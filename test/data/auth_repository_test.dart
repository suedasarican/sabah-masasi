import 'package:flutter_test/flutter_test.dart';
import 'package:sabah_masasi/data/auth_repository.dart';
import 'package:sabah_masasi/data/local_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late LocalStore store;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    store = await LocalStore.open();
  });

  test('kayıt olan kullanıcı oturumu açık kalır ve geri yüklenir', () async {
    final repo = LocalAuthRepository(store);
    final user = await repo.register(
      name: 'Ayşe Yılmaz',
      email: ' Ayse@Ornek.com ',
      password: 'gizli123',
    );
    expect(user.email, 'ayse@ornek.com');
    expect(user.firstName, 'Ayşe');

    final again = LocalAuthRepository(store);
    final restored = await again.restoreSession();
    expect(restored?.id, user.id);
  });

  test('şifre düz metin olarak saklanmaz', () async {
    await LocalAuthRepository(store)
        .register(name: 'Can', email: 'can@ornek.com', password: 'cokgizli');
    final raw = store.readString('auth.users')!;
    expect(raw.contains('cokgizli'), isFalse);
  });

  test('aynı e-postayla ikinci kayıt reddedilir', () async {
    final repo = LocalAuthRepository(store);
    await repo.register(name: 'A', email: 'a@b.com', password: '123456');
    expect(
      () => repo.register(name: 'B', email: 'A@B.com', password: '654321'),
      throwsA(isA<AuthException>()),
    );
  });

  test('doğru şifreyle giriş, yanlış şifreyle hata', () async {
    final repo = LocalAuthRepository(store);
    await repo.register(
      name: 'Deniz',
      email: 'deniz@ornek.com',
      password: 'kahve42',
    );
    await repo.signOut();
    expect(repo.currentUser, isNull);
    expect(await LocalAuthRepository(store).restoreSession(), isNull);

    expect(
      () => repo.signIn(email: 'deniz@ornek.com', password: 'yanlis'),
      throwsA(isA<AuthException>()),
    );
    final user = await repo.signIn(
      email: 'DENIZ@ornek.com',
      password: 'kahve42',
    );
    expect(user.name, 'Deniz');
  });

  test(
    'hesap silme: şifre doğrulanır, kullanıcı ve verileri silinir',
    () async {
      final repo = LocalAuthRepository(store);
      final user = await repo.register(
        name: 'Ali',
        email: 'ali@ornek.com',
        password: 'kahve123',
      );
      await store.writeJson('u.${user.id}.books', [
        {'id': 'x'},
      ]);
      await store.writeJson('u.baska.books', [
        {'id': 'y'},
      ]);

      await expectLater(
        repo.deleteAccount(password: 'yanlis1'),
        throwsA(isA<AuthException>()),
      );
      expect(repo.currentUser, isNotNull);

      await repo.deleteAccount(password: 'kahve123');
      expect(repo.currentUser, isNull);
      expect(store.readList('u.${user.id}.books'), isEmpty);
      expect(
        store.readList('u.baska.books'),
        hasLength(1),
      ); // başkasının verisi durur
      expect(await LocalAuthRepository(store).restoreSession(), isNull);
      await expectLater(
        repo.signIn(email: 'ali@ornek.com', password: 'kahve123'),
        throwsA(isA<AuthException>()),
      );
      // Aynı e-postayla yeniden kayıt olunabilir.
      await repo.register(
        name: 'Ali',
        email: 'ali@ornek.com',
        password: 'yeni1234',
      );
    },
  );
}
