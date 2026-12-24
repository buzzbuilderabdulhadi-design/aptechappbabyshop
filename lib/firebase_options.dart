// GENERATED-LIKE PLACEHOLDER: Replace with real values by running `flutterfire configure`.
// This file is intentionally safe to keep in source control because it contains no secrets
// beyond Firebase public client identifiers. For a real deployment, regenerate this file
// from your own Firebase project.
//
// Manual setup steps:
// 1. Create a Firebase project.
// 2. Install FlutterFire CLI: dart pub global activate flutterfire_cli
// 3. Run: flutterfire configure --project=<your-project-id>
// 4. This will overwrite lib/firebase_options.dart with your project's values.

import "package:firebase_core/firebase_core.dart" show FirebaseOptions;
import "package:flutter/foundation.dart" show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.macOS:
        return macos;
      case TargetPlatform.windows:
        return windows;
      case TargetPlatform.linux:
        throw UnsupportedError('DefaultFirebaseOptions have not been configured for linux.');
      default:
        throw UnsupportedError('DefaultFirebaseOptions are not supported for this platform.');
    }
  }

  // IMPORTANT: Replace all placeholder values below with your Firebase project config.

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyDsbh8LPb0_DVja0vwk-jx5T2MlJ-QXnc0',
    appId: '1:203247768839:web:5e925fec385a2bf16b61a2',
    messagingSenderId: '203247768839',
    projectId: 'appbabyshophub',
    authDomain: 'appbabyshophub.firebaseapp.com',
    storageBucket: 'appbabyshophub.firebasestorage.app',
    measurementId: 'G-6RGEVSE90G',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyA4ZkR1zgJ9W52HBxdn2UI5QeLcM_h9NPk',
    appId: '1:203247768839:android:0ee34b386a76ac366b61a2',
    messagingSenderId: '203247768839',
    projectId: 'appbabyshophub',
    storageBucket: 'appbabyshophub.firebasestorage.app',
  );
  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'REPLACE_WITH_IOS_API_KEY',
    appId: 'REPLACE_WITH_IOS_APP_ID',
    messagingSenderId: 'REPLACE_WITH_SENDER_ID',
    projectId: 'REPLACE_WITH_PROJECT_ID',
    storageBucket: 'REPLACE_WITH_PROJECT_ID.firebasestorage.app',
    iosBundleId: 'com.example.babyshophub',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'REPLACE_WITH_IOS_API_KEY',
    appId: 'REPLACE_WITH_IOS_APP_ID',
    messagingSenderId: 'REPLACE_WITH_SENDER_ID',
    projectId: 'REPLACE_WITH_PROJECT_ID',
    storageBucket: 'REPLACE_WITH_PROJECT_ID.firebasestorage.app',
    iosBundleId: 'com.example.babyshophub',
  );

  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'REPLACE_WITH_WEB_API_KEY',
    appId: 'REPLACE_WITH_WEB_APP_ID',
    messagingSenderId: 'REPLACE_WITH_SENDER_ID',
    projectId: 'REPLACE_WITH_PROJECT_ID',
    authDomain: 'REPLACE_WITH_PROJECT_ID.firebaseapp.com',
    storageBucket: 'REPLACE_WITH_PROJECT_ID.firebasestorage.app',
  );
}
