import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:mock_exceptions/mock_exceptions.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sabah_masasi/data/auth_repository.dart';
import 'package:sabah_masasi/data/firebase_auth_repository.dart';
import 'package:sabah_masasi/data/local_store.dart';
import 'package:sabah_masasi/data/social_repository.dart';
import 'package:sabah_masasi/models/app_user.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late LocalStore store;
  late FakeFirebaseFirestore db;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    store = await LocalStore.open();
    db = FakeFirebaseFirestore();
  });

  test(
    'kayıt olunca ad ve profil belgesi yazılır, oturum geri yüklenir',
    () async {
      final auth = MockFirebaseAuth();
      final repo = FirebaseAuthRepository(auth, db, store);
      final user = await repo.register(
        name: ' Elif ',
        email: 'elif@ornek.com',
        password: 'kahve123',
      );
      expect(user.name, 'Elif');
      expect(user.email, 'elif@ornek.com');
      final profile = await db.collection('users').doc(user.id).get();
      expect(profile.data()!['name'], 'Elif');

      final again = FirebaseAuthRepository(auth, db, store);
      expect((await again.restoreSession())?.id, user.id);

      await again.signOut();
      expect(again.currentUser, isNull);
      expect(
        await FirebaseAuthRepository(auth, db, store).restoreSession(),
        isNull,
      );
    },
  );

  test('Firebase hataları Türkçe mesaja çevrilir', () async {
    final auth = MockFirebaseAuth();
    whenCalling(Invocation.method(#signInWithEmailAndPassword, null))
        .on(auth)
        .thenThrow(FirebaseAuthException(code: 'invalid-credential'));
    final repo = FirebaseAuthRepository(auth, db, store);
    expect(
      () => repo.signIn(email: 'a@b.com', password: 'yanlis1'),
      throwsA(
        isA<AuthException>().having(
          (e) => e.message,
          'mesaj',
          'E-posta ya da şifre hatalı.',
        ),
      ),
    );
    expect(
      FirebaseAuthRepository.messageFor('email-already-in-use'),
      contains('zaten'),
    );
    expect(
      FirebaseAuthRepository.messageFor('bilinmeyen'),
      contains('bilinmeyen'),
    );
  });

  test(
    'hesap silinince profil ve cihazdaki kullanıcı verisi silinir',
    () async {
      final auth = MockFirebaseAuth();
      final repo = FirebaseAuthRepository(auth, db, store);
      final user = await repo.register(
        name: 'Can',
        email: 'can@ornek.com',
        password: 'kahve123',
      );
      await store.writeString('u.${user.id}.journal', '[]');
      await store.writeString('u.baska.journal', '[]');

      final social = FirestoreSocialRepository(db, user);
      final group = await social.createGroup('Kulüp');
      final other = FirestoreSocialRepository(
        db,
        AppUser(
          id: 'o',
          name: 'Ozan',
          email: 'o@x.com',
          createdAt: DateTime(2026),
        ),
      );
      await other.joinGroup(group.code);

      await repo.deleteAccount(password: 'kahve123');
      final after = await other.watchGroup(group.id).first;
      expect(after!.members.keys, ['o']);
      expect(after.ownerId, 'o');
      expect((await db.collection('users').doc(user.id).get()).exists, isFalse);
      expect(store.readString('u.${user.id}.journal'), isNull);
      expect(store.readString('u.baska.journal'), '[]');
      expect(repo.currentUser, isNull);
    },
  );
}
