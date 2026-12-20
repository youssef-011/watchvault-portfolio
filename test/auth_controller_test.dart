import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:watchvault/features/auth/application/auth_controller.dart';
import 'package:watchvault/features/auth/domain/auth_repository.dart';

import 'helpers/fake_auth_repository.dart';

void main() {
  late FakeAuthRepository repository;
  late AuthController controller;

  setUp(() {
    repository = FakeAuthRepository(
      account: const AuthAccount(uid: 'restored', email: 'viewer@example.test'),
    );
    controller = AuthController(repository);
  });

  tearDown(() async {
    controller.dispose();
    await repository.updates.close();
  });

  test(
    'restores the initial account, signs out and observes registration',
    () async {
      await Future<void>.delayed(Duration.zero);
      expect(controller.account?.uid, 'restored');
      expect(controller.restoring, isFalse);
      await controller.signOut();
      expect(controller.account, isNull);
      await controller.register(' viewer@example.test ', 'sample-input');
      expect(controller.account?.email, 'viewer@example.test');
    },
  );

  test('blocks duplicate submissions and clears busy on failure', () async {
    repository.pending = Completer<void>();
    repository.failure = const AuthException(AuthFailure.invalidCredentials);
    final request = controller.signIn('viewer@example.test', 'sample-input');
    final failed = expectLater(
      request,
      throwsA(
        isA<AuthException>().having(
          (exception) => exception.failure,
          'failure',
          AuthFailure.invalidCredentials,
        ),
      ),
    );
    expect(controller.busy, isTrue);
    await expectLater(controller.signOut(), throwsA(isA<AuthException>()));
    repository.pending!.complete();
    await failed;
    expect(controller.busy, isFalse);
  });

  test('requests a password reset without changing the account', () async {
    await Future<void>.delayed(Duration.zero);
    await controller.resetPassword(' viewer@example.test ');
    expect(repository.resetEmail, 'viewer@example.test');
    expect(controller.account?.uid, 'restored');
  });
}
