import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:watchvault/app.dart';
import 'package:watchvault/features/auth/domain/auth_repository.dart';

import 'package:watchvault/features/library/data/in_memory_library_repository.dart';

import 'helpers/fake_auth_repository.dart';
import 'helpers/fake_catalog_repository.dart';

void main() {
  testWidgets('guest tabs stay available through registration and sign-out', (
    tester,
  ) async {
    final auth = FakeAuthRepository();
    addTearDown(auth.updates.close);
    await tester.binding.setSurfaceSize(const Size(320, 650));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      WatchVaultApp(
        authRepository: auth,
        accountLibraryRepository: (_) => InMemoryLibraryRepository(),
        catalog: FakeCatalogRepository(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Home'), findsWidgets);
    expect(find.text('Library'), findsWidgets);
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Create account'));
    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Create account'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid email address.'), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('auth-email')),
      'viewer@example.test',
    );
    await tester.enterText(
      find.byKey(const ValueKey('auth-password')),
      'sample-input',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Create account'));
    await tester.pumpAndSettle();
    expect(find.text('viewer@example.test'), findsOneWidget);
    await tester.ensureVisible(find.text('Sign out'));
    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    expect(find.text('Sign in'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'sign-in error is friendly and reset has a neutral confirmation',
    (tester) async {
      final auth = FakeAuthRepository()
        ..failure = const AuthException(AuthFailure.invalidCredentials);
      addTearDown(auth.updates.close);
      await tester.pumpWidget(
        WatchVaultApp(
          authRepository: auth,
          accountLibraryRepository: (_) => InMemoryLibraryRepository(),
          catalog: FakeCatalogRepository(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Sign in'));
      await tester.tap(find.text('Sign in'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('auth-email')),
        'viewer@example.test',
      );
      await tester.enterText(
        find.byKey(const ValueKey('auth-password')),
        'sample-input',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
      await tester.pumpAndSettle();
      expect(
        find.text('Could not sign in with that email and password.'),
        findsOneWidget,
      );
      await tester.pageBack();
      await tester.pumpAndSettle();
      auth.failure = null;
      await tester.ensureVisible(find.text('Forgot password?'));
      await tester.tap(find.text('Forgot password?'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('auth-email')),
        'viewer@example.test',
      );
      await tester.tap(find.text('Send reset link'));
      await tester.pumpAndSettle();
      expect(find.textContaining('If an account exists'), findsOneWidget);
      expect(auth.resetEmail, 'viewer@example.test');
    },
  );
}
