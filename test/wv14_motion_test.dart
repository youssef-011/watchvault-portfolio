import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:watchvault/core/router/app_routes.dart';
import 'package:watchvault/core/router/details_route_arguments.dart';
import 'package:watchvault/core/theme/archive_motion.dart';
import 'package:watchvault/core/widgets/media_card.dart';
import 'package:watchvault/core/widgets/archive_animated_size.dart';
import 'package:watchvault/features/details/presentation/details_editorial.dart';

import 'helpers/mock_media.dart';

void main() {
  test(
    'Details route has a reversible shared timeline and instant reduced motion',
    () {
      final settings = RouteSettings(
        name: AppRoutes.details,
        arguments: DetailsRouteArguments(
          item: mockMedia.first,
          heroTag: 'search-title',
        ),
      );
      final route = AppRoutes.onGenerateRoute(settings)! as PageRoute;
      final accessible =
          AppRoutes.onGenerateRoute(settings, reducedMotion: true)!
              as PageRoute;
      expect(route.transitionDuration, ArchiveMotion.shared);
      expect(route.reverseTransitionDuration, ArchiveMotion.page);
      expect(accessible.transitionDuration, Duration.zero);
      expect(accessible.reverseTransitionDuration, Duration.zero);
    },
  );

  testWidgets('card keeps its 2:3 poster with motion disabled', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Center(
            child: SizedBox(
              width: 140,
              height: 340,
              child: MediaCard(
                item: mockMedia.first,
                heroTag: 'library-title',
                onTap: () {},
              ),
            ),
          ),
        ),
      ),
    );
    final poster = find.descendant(
      of: find.byType(MediaCard),
      matching: find.byType(AspectRatio),
    );
    expect(tester.getSize(poster), const Size(140, 210));
    expect(
      tester.widget<HeroMode>(find.byType(HeroMode).last).enabled,
      isFalse,
    );
    expect(tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale, 1);
  });

  testWidgets(
    'synopsis expands and collapses without reduced-motion duration',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MediaQuery(
              data: const MediaQueryData(disableAnimations: true),
              child: SingleChildScrollView(
                child: DetailsEditorial(overview: 'A long synopsis. ' * 40),
              ),
            ),
          ),
        ),
      );
      expect(find.byType(AnimatedSize), findsNothing);
      final collapsed = tester.getSize(find.byType(ArchiveAnimatedSize)).height;
      await tester.tap(find.text('Read full synopsis'));
      await tester.pumpAndSettle();
      expect(
        tester.getSize(find.byType(ArchiveAnimatedSize)).height,
        greaterThan(collapsed),
      );
      await tester.ensureVisible(find.text('Show less'));
      await tester.tap(find.text('Show less'));
      await tester.pumpAndSettle();
      expect(
        tester.getSize(find.byType(ArchiveAnimatedSize)).height,
        collapsed,
      );
    },
  );
}
