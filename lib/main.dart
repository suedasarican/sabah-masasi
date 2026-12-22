import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

import 'app.dart';
import 'data/firebase_auth_repository.dart';
import 'data/local_store.dart';
import 'data/social_repository.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Intl.defaultLocale = 'tr_TR';
  await initializeDateFormatting('tr_TR');
  final store = await LocalStore.open();

  // Firebase ayarlıysa çevrimiçi hesap ve gruplar; değilse yerel mod.
  final options = DefaultFirebaseOptions.currentPlatform;
  if (options == null) {
    runApp(SabahMasasiApp(store: store, showIntro: true));
    return;
  }
  try {
    await Firebase.initializeApp(options: options)
        .timeout(const Duration(seconds: 10));
  } catch (e) {
    // Firebase başlatılamazsa (ör. web'de Firebase betikleri yüklenemezse)
    // uygulama çökmek yerine yerel modda açılır.
    debugPrint('Firebase başlatılamadı, yerel moda geçiliyor: $e');
    runApp(SabahMasasiApp(store: store, showIntro: true));
    return;
  }
  final db = FirebaseFirestore.instance;
  runApp(
    SabahMasasiApp(
      store: store,
      showIntro: true,
      authRepository: FirebaseAuthRepository(FirebaseAuth.instance, db, store),
      socialRepositoryFor: (user) => FirestoreSocialRepository(db, user),
    ),
  );
}
