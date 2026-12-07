import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Firebase configuration for the Android Mivo app.
/// These values come from the Firebase Android app registered as
/// com.mohsen.mivosocial in project webchat-e4b06.
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      throw UnsupportedError('Mivo web is not configured.');
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      default:
        throw UnsupportedError('Mivo is currently configured for Android only.');
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyCMWW_Lk_aan_1lfOoKgUVPEs-3x8joBpw',
    appId: '1:1046507368149:android:db5d3ebaba68fbb0223c5c',
    messagingSenderId: '1046507368149',
    projectId: 'webchat-e4b06',
    storageBucket: 'webchat-e4b06.firebasestorage.app',
  );
}
