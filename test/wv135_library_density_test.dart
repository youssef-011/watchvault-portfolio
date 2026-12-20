import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:watchvault/core/theme/app_theme.dart';
import 'package:watchvault/core/widgets/media_card.dart';
import 'package:watchvault/features/library/application/library_scope.dart';
import 'package:watchvault/features/library/domain/library_entry.dart';
import 'package:watchvault/features/library/domain/library_item.dart';
import 'package:watchvault/features/library/domain/watch_status.dart';
import 'package:watchvault/features/library/presentation/library_screen.dart';

import 'helpers/library_test_helpers.dart';
import 'helpers/mock_media.dart';

void main() {
  for (final count in [0, 1, 5, 24]) {
    testWidgets('library displays $count titles at phone and desktop widths', (
      tester,
    ) async {
      final titles = List.generate(count, (index) {
        final item = mockMedia.first.copyWith(
          id: -(index + 1),
          title: 'A very long title from the personal cinema archive $index',
        );
        return LibraryItem(
          media: item,
          entry: LibraryEntry(
            mediaKey: item.key,
            status: WatchStatus.wantToWatch,
            addedAt: DateTime.utc(2026, 1, index + 1),
          ),
        );
      });
      final controller = await createLoadedLibraryController(initial: titles);
      addTearDown(controller.dispose);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      tester.view.devicePixelRatio = 1;

      for (final width in [320.0, 390.0, 768.0, 1280.0]) {
        tester.view.physicalSize = Size(width, 800);
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.dark,
            themeMode: ThemeMode.dark,
            home: LibraryScope(
              controller: controller,
              child: const LibraryScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.descendant(
            of: find.byType(Tab).first,
            matching: find.text('$count'),
          ),
          findsOneWidget,
        );
        if (count == 0) {
          expect(find.text('Nothing on your list yet'), findsOneWidget);
        } else {
          expect(find.byType(MediaCard), findsWidgets);
        }
        expect(tester.takeException(), isNull);
      }
    });
  }
}
