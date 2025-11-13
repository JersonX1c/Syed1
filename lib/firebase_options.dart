import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android: return android;
      case TargetPlatform.iOS: return ios;
      default: throw UnsupportedError('Platform not supported');
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: "AIzaSyCdu6Nuu8RFqWG6ZLmeeGVuoIAy9Bkejf0",
    authDomain: "fabre-31e3e.firebaseapp.com",
    projectId: "fabre-31e3e",
    storageBucket: "fabre-31e3e.appspot.com",
    messagingSenderId: "780227622664",
    appId: "1:369552661697:web:3ce610b122d2a5533e4840",
    measurementId: "G-ZVZXFKL1RV",
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: "AIzaSyCdu6Nuu8RFqWG6ZLmeeGVuoIAy9Bkejf0",
    appId: "1:369552661697:android:d6d75abb178e5ff23e4840",
    messagingSenderId: "780227622664",
    projectId: "fabre-31e3e",
    storageBucket: "fabre-31e3e.appspot.com",
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: "AIzaSyCdu6Nuu8RFqWG6ZLmeeGVuoIAy9Bkejf0",
    appId: "1:369552661697:ios:d95a605d884708f43e4840",  
    messagingSenderId: "780227622664",
    projectId: "fabre-31e3e",
    storageBucket: "fabre-31e3e.appspot.com",
    iosBundleId: "com.example.fabre",
  );
}
