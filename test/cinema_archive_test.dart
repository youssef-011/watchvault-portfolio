import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:watchvault/app.dart';
import 'package:watchvault/core/theme/app_theme.dart';
import 'package:watchvault/core/widgets/poster_placeholder.dart';
import 'package:watchvault/features/library/data/in_memory_library_repository.dart';
import 'package:watchvault/features/library/domain/library_entry.dart';
import 'package:watchvault/features/library/domain/library_item.dart';
import 'package:watchvault/features/library/domain/watch_status.dart';

import 'helpers/fake_catalog_repository.dart';
import 'helpers/mock_media.dart';

void main() {
  testWidgets(
    'Archive shell adapts at each requested width and retains search',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);

      for (final brightness in Brightness.values) {
        tester.binding.platformDispatcher.platformBrightnessTestValue =
            brightness;
        for (final width in [320.0, 390.0, 768.0, 1280.0]) {
          tester.view.physicalSize = Size(width, 800);
          await tester.pumpWidget(
            WatchVaultApp(catalog: FakeCatalogRepository()),
          );
          await tester.pumpAndSettle();
          final nav = find.byType(width < 720 ? NavigationBar : NavigationRail);
          expect(nav, findsOneWidget);
          await tester.tap(
            find.descendant(of: nav, matching: find.text('Search')),
          );
          await tester.pumpAndSettle();
          await tester.enterText(find.byType(TextField), 'spider');
          await tester.pump(const Duration(milliseconds: 450));
          await tester.pumpAndSettle();
          expect(find.text(mockMedia[4].title), findsOneWidget);
          expect(find.byType(PosterPlaceholder), findsWidgets);
          expect(tester.takeException(), isNull);
        }
      }
      addTearDown(
        tester.binding.platformDispatcher.clearPlatformBrightnessTestValue,
      );
    },
  );

  testWidgets(
    'keyboard can open and dismiss a named library action at 200% text scale',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 800);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );

      final item = mockMedia[4];
      await tester.pumpWidget(
        WatchVaultApp(
          catalog: FakeCatalogRepository(),
          libraryRepository: InMemoryLibraryRepository(
            initial: [
              LibraryItem(
                media: item,
                entry: LibraryEntry(
                  mediaKey: item.key,
                  status: WatchStatus.wantToWatch,
                  addedAt: DateTime.utc(2026),
                ),
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      final nav = find.byType(NavigationBar);
      await tester.tap(
        find.descendant(of: nav, matching: find.text('Library')),
      );
      await tester.pumpAndSettle();
      final manage = find.byTooltip('Manage ${item.title}');
      expect(manage, findsOneWidget);
      expect(tester.getSize(manage).shortestSide, greaterThanOrEqualTo(48));
      await tester.ensureVisible(manage);
      for (var i = 0; i < 15; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        final focused = FocusManager.instance.primaryFocus?.context;
        if (focused != null &&
            find
                .descendant(
                  of: manage,
                  matching: find.byElementPredicate(
                    (element) => identical(element, focused),
                  ),
                )
                .evaluate()
                .isNotEmpty) {
          break;
        }
      }
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.text('Remove from library'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('Remove from library'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  test(
    'Archive mapped text and control role pairs meet AA contrast targets',
    () {
      double contrast(Color a, Color b) {
        final first = a.computeLuminance();
        final second = b.computeLuminance();
        return first > second
            ? (first + .05) / (second + .05)
            : (second + .05) / (first + .05);
      }

      for (final theme in [AppTheme.dark, AppTheme.light]) {
        final colors = theme.colorScheme;
        for (final pair in [
          (colors.onSurface, theme.scaffoldBackgroundColor),
          (colors.onSurfaceVariant, colors.surface),
          (colors.onPrimary, colors.primary),
          (colors.onSecondaryContainer, colors.secondaryContainer),
          (colors.error, theme.scaffoldBackgroundColor),
        ]) {
          expect(contrast(pair.$1, pair.$2), greaterThanOrEqualTo(4.5));
        }
        expect(
          contrast(colors.outline, colors.surface),
          greaterThanOrEqualTo(3),
        );
        expect(
          contrast(colors.primary, theme.scaffoldBackgroundColor),
          greaterThanOrEqualTo(3),
        );
      }
    },
  );
}
