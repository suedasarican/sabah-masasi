import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Firebase proje ayarları.
///
/// Değerler Firebase konsolundan (Proje ayarları → Uygulamalarınız) alınır.
/// Bu anahtarlar gizli değildir; erişimi `firestore.rules` korur.
/// Boş bırakılırsa uygulama çevrimdışı (yerel) modda çalışır: giriş cihazda
/// yapılır, Gruplar sekmesi kapalı olur.
class DefaultFirebaseOptions {
  static const _projectId = '';
  static const _apiKeyWeb = '';
  static const _appIdWeb = '';
  static const _apiKeyAndroid = '';
  static const _appIdAndroid = '';
  static const _messagingSenderId = '';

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
