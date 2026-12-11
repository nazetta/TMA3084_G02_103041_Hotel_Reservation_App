import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      throw UnsupportedError(
        'DefaultFirebaseOptions have not been configured for web.',
      );
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBoG-N0fGnCq1FY2aajUEQzMja1UYeda70',
    appId: '1:900075274155:android:3d806dd2157ef914a21cee',
    messagingSenderId: '900075274155',
    projectId: 'tma3084-hotel-103041',
    storageBucket: 'tma3084-hotel-103041.firebasestorage.app',
  );
}
