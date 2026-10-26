import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Android client config for project bauemb-pack.
/// Generated from `firebase apps:sdkconfig`.
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (defaultTargetPlatform == TargetPlatform.android) {
      return android;
    }
    throw UnsupportedError(
      'Packinventering har Firebase konfigurerat för Android.',
    );
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyAOChjIfTWMawrFDkGfIGX3wW5EPrmOOZw',
    appId: '1:241601867834:android:7cb69a5fc4a313b5b78503',
    messagingSenderId: '241601867834',
    projectId: 'bauemb-pack',
    storageBucket: 'bauemb-pack.firebasestorage.app',
  );
}
