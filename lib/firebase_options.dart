// Handmatig ingevuld (alleen Android). Waarden vind je in Firebase Console >
// Projectinstellingen > Je apps > Android-app (package: nl.wolfspot.wolf_spot).
// Alternatief: draai `flutterfire configure`, dat overschrijft dit bestand.
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart' show defaultTargetPlatform, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      default:
        throw UnsupportedError('Alleen Android is ingesteld. Draai flutterfire configure voor iOS.');
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyAq89FdlcEAqQ3fbyNhjHNfdL6ugAQuyuc',
    appId: '1:1021674654995:android:06108f5d9fad90e97a1ee6',
    messagingSenderId: '1021674654995',
    projectId: 'wolf-2e8fe',
    storageBucket: 'wolf-2e8fe.firebasestorage.app',
  );
}
