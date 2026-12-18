// Firebase options for project eduinsight-2622f, taken from
// android/app/google-services.json. Push is Android-only for now: other
// platforms throw, and PushService then turns push off on them.
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return android;
    }
    throw UnsupportedError(
      'Firebase is only configured for Android in this app.',
    );
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyCOqu9QLCrjqK62boi9_raHAtO8rcJ2NTM',
    appId: '1:905874969135:android:0f595fc4c89f6a0dfeecda',
    messagingSenderId: '905874969135',
    projectId: 'eduinsight-2622f',
    storageBucket: 'eduinsight-2622f.firebasestorage.app',
  );
}
