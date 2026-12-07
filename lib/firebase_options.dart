import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Konfigurasi Firebase untuk DevGuild (project: devguild-pplg).
/// Untuk menambahkan platform Web / iOS / Desktop, jalankan `flutterfire configure`.
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      throw UnsupportedError(
        'DefaultFirebaseOptions belum dikonfigurasi untuk Web. '
        'Jalankan `flutterfire configure` atau tambahkan Web FirebaseOptions.',
      );
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
      case TargetPlatform.macOS:
      case TargetPlatform.windows:
      case TargetPlatform.linux:
        throw UnsupportedError(
          'DefaultFirebaseOptions belum dikonfigurasi untuk platform ini. '
          'Jalankan `flutterfire configure` untuk menambahkannya.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions tidak didukung pada platform ini.',
        );
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyCukiTmRlUyy1tPr2eCxCwSj0EqVsXKhnU',
    appId: '1:362916906683:android:3ab8771068ecb91ca18b9e',
    messagingSenderId: '362916906683',
    projectId: 'devguild-pplg',
    storageBucket: 'devguild-pplg.firebasestorage.app',
  );
}
