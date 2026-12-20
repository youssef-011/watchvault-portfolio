import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'core/theme/archive_motion.dart';

import 'core/router/app_routes.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/application/auth_controller.dart';
import 'features/auth/application/auth_scope.dart';
import 'features/auth/data/firebase_auth_repository.dart';
import 'features/auth/domain/auth_repository.dart';
import 'features/catalog/application/catalog_scope.dart';
import 'features/catalog/data/tmdb_catalog_repository.dart';
import 'features/catalog/data/tmdb_client.dart';
import 'features/catalog/domain/catalog_repository.dart';
import 'features/library/application/library_session.dart';
import 'features/library/application/library_scope.dart';
import 'features/library/data/firestore_library_repository.dart';
import 'features/library/data/in_memory_library_repository.dart';
import 'features/library/domain/library_repository.dart';
import 'features/settings/application/appearance_controller.dart';
import 'features/settings/data/local_appearance_repository.dart';
import 'features/settings/domain/appearance_repository.dart';
import 'features/shell/presentation/main_shell.dart';

class WatchVaultApp extends StatefulWidget {
  const WatchVaultApp({
    super.key,
    this.catalog,
    this.libraryRepository,
    this.accountLibraryRepository,
    this.authRepository,
    this.appearanceRepository,
  });

  final AuthRepository? authRepository;
  final AppearanceRepository? appearanceRepository;
  final CatalogRepository? catalog;
  final LibraryRepository? libraryRepository;
  final LibraryRepository Function(String uid)? accountLibraryRepository;

  @override
  State<WatchVaultApp> createState() => _WatchVaultAppState();
}

class _WatchVaultAppState extends State<WatchVaultApp> {
  AuthController? _authController;
  late final AppearanceController _appearance;
  late final LibrarySession _librarySession;
  late final CatalogRepository _catalog;

  @override
  void initState() {
    super.initState();
    final firebaseAuth =
        widget.authRepository == null && Firebase.apps.isNotEmpty
        ? FirebaseAuth.instance
        : null;
    final authRepository =
        widget.authRepository ??
        (firebaseAuth == null ? null : FirebaseAuthRepository(firebaseAuth));
    if (authRepository != null) {
      _authController = AuthController(authRepository);
    }
    _appearance = AppearanceController(
      widget.appearanceRepository ?? const LocalAppearanceRepository(),
    );
    unawaited(_appearance.load());
    _catalog = widget.catalog ?? TmdbCatalogRepository(client: TmdbClient());
    _librarySession = LibrarySession(
      widget.libraryRepository ?? InMemoryLibraryRepository(),
      _authController,
      widget.accountLibraryRepository ??
          (firebaseAuth == null
              ? null
              : (uid) => FirestoreLibraryRepository(
                  FirebaseFirestore.instance,
                  uid: uid,
                  currentUid: () => firebaseAuth.currentUser?.uid,
                )),
    );
  }

  @override
  void dispose() {
    _appearance.dispose();
    _librarySession.dispose();
    _authController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CatalogScope(
      repository: _catalog,
      child: ListenableBuilder(
        listenable: _librarySession,
        builder: (context, child) =>
            LibraryScope(controller: _librarySession.active, child: child!),
        child: AuthScope(
          controller: _authController,
          child: ListenableBuilder(
            listenable: _appearance,
            builder: (context, _) => MaterialApp(
              title: 'WatchVault',
              debugShowCheckedModeBanner: false,
              theme: AppTheme.light,
              darkTheme: AppTheme.dark,
              themeAnimationStyle: ArchiveMotion.style(
                context,
                ArchiveMotion.component,
              ),
              themeMode: switch (_appearance.appearance) {
                Appearance.system => ThemeMode.system,
                Appearance.dark => ThemeMode.dark,
                Appearance.light => ThemeMode.light,
              },
              home: MainShell(
                loadLibraryMedia: (key) async {
                  return (await _catalog.details(key)).item;
                },
              ),
              onGenerateRoute: (settings) => AppRoutes.onGenerateRoute(
                settings,
                appearance: _appearance,
                reducedMotion:
                    MediaQuery.maybeOf(context)?.disableAnimations ?? false,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
