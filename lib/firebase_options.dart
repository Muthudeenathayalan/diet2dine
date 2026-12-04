// File generated for dietitian-67654 Firebase Project
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      default:
        return android;
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyC-Qb0jd7gaVJ-VKI70hIIZL9yDPxRs8ec',
    appId: '1:948573777227:web:5eb141f748e1ea0a050cce',
    messagingSenderId: '948573777227',
    projectId: 'dietitian-67654',
    authDomain: 'dietitian-67654.firebaseapp.com',
    storageBucket: 'dietitian-67654.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyC-Qb0jd7gaVJ-VKI70hIIZL9yDPxRs8ec',
    appId: '1:948573777227:android:5eb141f748e1ea0a050cce',
    messagingSenderId: '948573777227',
    projectId: 'dietitian-67654',
    storageBucket: 'dietitian-67654.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyC-Qb0jd7gaVJ-VKI70hIIZL9yDPxRs8ec',
    appId: '1:948573777227:ios:5eb141f748e1ea0a050cce',
    messagingSenderId: '948573777227',
    projectId: 'dietitian-67654',
    storageBucket: 'dietitian-67654.firebasestorage.app',
    iosBundleId: 'com.diet2dine.app',
  );
}
