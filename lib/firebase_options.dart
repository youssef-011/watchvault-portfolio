import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Each checkout supplies its own Firebase client configuration at build time.
abstract final class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return _validate(_web, 'Web');
    if (defaultTargetPlatform == TargetPlatform.android) {
      return _validate(_android, 'Android');
    }
    throw UnsupportedError('Configure Firebase on Android or Web.');
  }

  static FirebaseOptions _validate(FirebaseOptions options, String platform) {
    if (options.apiKey.isEmpty ||
        options.appId.isEmpty ||
        options.messagingSenderId.isEmpty ||
        options.projectId.isEmpty ||
        (platform == 'Web' && (options.authDomain?.isEmpty ?? true))) {
      throw StateError('Missing local Firebase configuration for $platform.');
    }
    return options;
  }

  static const _web = FirebaseOptions(
    apiKey: String.fromEnvironment('FIREBASE_WEB_API_KEY'),
    appId: String.fromEnvironment('FIREBASE_WEB_APP_ID'),
    messagingSenderId: String.fromEnvironment('FIREBASE_MESSAGING_SENDER_ID'),
    projectId: String.fromEnvironment('FIREBASE_PROJECT_ID'),
    authDomain: String.fromEnvironment('FIREBASE_WEB_AUTH_DOMAIN'),
  );

  static const _android = FirebaseOptions(
    apiKey: String.fromEnvironment('FIREBASE_ANDROID_API_KEY'),
    appId: String.fromEnvironment('FIREBASE_ANDROID_APP_ID'),
    messagingSenderId: String.fromEnvironment('FIREBASE_MESSAGING_SENDER_ID'),
    projectId: String.fromEnvironment('FIREBASE_PROJECT_ID'),
  );
}
