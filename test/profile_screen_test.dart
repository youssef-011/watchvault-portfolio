import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:watchvault/app.dart';
import 'package:watchvault/core/models/media_item.dart';
import 'package:watchvault/core/models/media_type.dart';
import 'package:watchvault/features/auth/domain/auth_repository.dart';
import 'package:watchvault/features/library/data/in_memory_library_repository.dart';
import 'package:watchvault/features/library/domain/library_entry.dart';
import 'package:watchvault/features/library/domain/library_item.dart';
import 'package:watchvault/features/library/domain/watch_status.dart';
import 'package:watchvault/features/settings/domain/appearance_repository.dart';

import 'helpers/fake_auth_repository.dart';
import 'helpers/fake_catalog_repository.dart';

class _Preferences implements AppearanceRepository {
  Appearance? value;
  bool fails = false;

  @override
  Future<Appearance?> read() async => value;

  @override
  Future<void> write(Appearance appearance) async {
    if (fails) throw const AppearanceStorageException();
    value = appearance;
  }
}

LibraryItem _title(
  int id,
  MediaType type,
  WatchStatus status, [
  double? rating,
]) {
  final media = MediaItem(id: id, title: 'Title $id', type: type);
  return LibraryItem(
    media: media,
    entry: LibraryEntry(
      mediaKey: media.key,
      status: status,
      addedAt: DateTime.utc(2026),
      userRating: rating,
    ),
  );
}

void main() {
  testWidgets(
    'guest Profile links to Settings and accurate About information',
    (tester) async {
      await tester.pumpWidget(
        WatchVaultApp(
          catalog: FakeCatalogRepository(),
          authRepository: FakeAuthRepository(),
          appearanceRepository: _Preferences(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      expect(find.text('Guest profile'), findsOneWidget);
      expect(find.text('Sign in'), findsOneWidget);
      expect(find.text('Create account'), findsOneWidget);
      expect(find.text('Your library is empty.'), findsOneWidget);
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('About WatchVault'));
      await tester.pumpAndSettle();
      expect(find.text('WatchVault'), findsOneWidget);
      expect(find.textContaining('Version '), findsOneWidget);
      expect(
        find.textContaining('not endorsed or certified by TMDB'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'saved appearance survives app recreation and write failures keep the last mode',
    (tester) async {
      final preferences = _Preferences();
      Widget app() => WatchVaultApp(
        catalog: FakeCatalogRepository(),
        appearanceRepository: preferences,
      );
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Light'));
      await tester.pumpAndSettle();
      expect(preferences.value, Appearance.light);
      expect(
        tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
        ThemeMode.light,
      );
      preferences.fails = true;
      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();
      expect(
        find.text('Could not save your appearance. Try again.'),
        findsOneWidget,
      );
      expect(
        tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
        ThemeMode.light,
      );
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      expect(
        tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
        ThemeMode.light,
      );
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      preferences.fails = false;
      await tester.tap(find.text('System'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
        ThemeMode.system,
      );
    },
  );

  testWidgets(
    'edit display name validates and Profile shows current account statistics',
    (tester) async {
      final auth = FakeAuthRepository(
        account: const AuthAccount(
          uid: 'a',
          email: 'a@example.test',
          displayName: 'Original name',
        ),
      );
      addTearDown(auth.updates.close);
      await tester.binding.setSurfaceSize(const Size(320, 720));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        WatchVaultApp(
          catalog: FakeCatalogRepository(),
          authRepository: auth,
          appearanceRepository: _Preferences(),
          accountLibraryRepository: (uid) => InMemoryLibraryRepository(
            initial: uid == 'a'
                ? [
                    _title(1, MediaType.movie, WatchStatus.watched, 4.5),
                    _title(2, MediaType.movie, WatchStatus.wantToWatch),
                    _title(3, MediaType.series, WatchStatus.watching),
                  ]
                : [],
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      expect(find.text('Original name'), findsOneWidget);
      expect(find.text('a@example.test'), findsOneWidget);
      expect(find.text('Movies'), findsOneWidget);
      expect(find.text('TV series'), findsOneWidget);
      expect(find.text('4.5'), findsOneWidget);
      await tester.ensureVisible(find.text('Edit display name'));
      await tester.tap(find.text('Edit display name'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), '   ');
      await tester.tap(find.text('Save name'));
      await tester.pumpAndSettle();
      expect(find.text('Enter a display name.'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField), ' Updated name ');
      await tester.tap(find.text('Save name'));
      await tester.pumpAndSettle();
      expect(find.text('Updated name'), findsOneWidget);
      await tester.ensureVisible(find.text('Edit display name'));
      await tester.tap(find.text('Edit display name'));
      await tester.pumpAndSettle();
      auth.account = const AuthAccount(uid: 'b', email: 'b@example.test');
      auth.updates.add(auth.account);
      await tester.pumpAndSettle();
      expect(find.text('This account is no longer active.'), findsOneWidget);
      expect(find.byType(TextFormField), findsNothing);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('b@example.test'), findsOneWidget);
      expect(find.text('Your library is empty.'), findsOneWidget);
      expect(find.text('4.5'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
