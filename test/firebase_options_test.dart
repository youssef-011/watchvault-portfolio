import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:watchvault/firebase_options.dart';

void main() {
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  test('Android has no fallback Firebase project', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;

    expect(
      () => DefaultFirebaseOptions.currentPlatform,
      throwsA(isA<StateError>()),
    );
  }, skip: kIsWeb);

  test('unsupported platforms are rejected', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;

    expect(
      () => DefaultFirebaseOptions.currentPlatform,
      throwsA(isA<UnsupportedError>()),
    );
  }, skip: kIsWeb);
}
