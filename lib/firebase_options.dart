import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Konfigurasi Firebase untuk RetainHR (Project ID: retain-hr-yasinta).
class DefaultFirebaseOptions {
  static bool get isConfigured {
    final opts = currentPlatform;
    return !opts.apiKey.startsWith('YOUR_') &&
        !opts.projectId.startsWith('YOUR_');
  }

  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      default:
        return web;
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyBDBUnwxYS-12kpp19wmJUNO4xn_geDeWc',
    appId: '1:29528108782:web:3bf40f47b7ac74fc1e8dff',
    messagingSenderId: '29528108782',
    projectId: 'retain-hr-yasinta',
    authDomain: 'retain-hr-yasinta.firebaseapp.com',
    storageBucket: 'retain-hr-yasinta.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyA7MHOsAUqpuEHFLgKBcsqIW-fM943mqIk',
    appId: '1:29528108782:android:daff1f21a09b32171e8dff',
    messagingSenderId: '29528108782',
    projectId: 'retain-hr-yasinta',
    storageBucket: 'retain-hr-yasinta.firebasestorage.app',
  );
}
