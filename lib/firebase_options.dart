import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Firebase proje ayarları.
///
/// Değerler Firebase konsolundan (Proje ayarları → Uygulamalarınız) alınır.
/// Bu anahtarlar gizli değildir; erişimi `firestore.rules` korur.
/// Boş bırakılırsa uygulama çevrimdışı (yerel) modda çalışır: giriş cihazda
/// yapılır, Gruplar sekmesi kapalı olur.
class DefaultFirebaseOptions {
  static const _projectId = 'sabah-masasi';
  static const _apiKeyWeb = 'AIzaSyCgGLwIOnbsE1XDzXvnuzX27m8WzoAdwQ4';
  static const _appIdWeb = '1:654436321799:web:ea08314843581817f238a2';
  static const _apiKeyAndroid = 'AIzaSyD77pFrqAElMvgdLXWfkyQOmhlAFqKiVJI';
  static const _appIdAndroid = '1:654436321799:android:16581dd23d50fa00f238a2';
  static const _messagingSenderId = '654436321799';

  /// Bu platform için ayar varsa onu, yoksa null döndürür.
  static FirebaseOptions? get currentPlatform {
    if (_projectId.isEmpty) return null;
    if (kIsWeb) {
      return _appIdWeb.isEmpty
          ? null
          : const FirebaseOptions(
              apiKey: _apiKeyWeb,
              appId: _appIdWeb,
              messagingSenderId: _messagingSenderId,
              projectId: _projectId,
              authDomain: '$_projectId.firebaseapp.com',
              storageBucket: '$_projectId.firebasestorage.app',
            );
    }
    if (defaultTargetPlatform == TargetPlatform.android) {
      return _appIdAndroid.isEmpty
          ? null
          : const FirebaseOptions(
              apiKey: _apiKeyAndroid,
              appId: _appIdAndroid,
              messagingSenderId: _messagingSenderId,
              projectId: _projectId,
              storageBucket: '$_projectId.firebasestorage.app',
            );
    }
    return null;
  }
}
