import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:watchvault/core/widgets/cinematic_title.dart';
import 'package:watchvault/features/catalog/data/tmdb_client.dart';
import 'package:watchvault/features/details/presentation/personal_rating.dart';

void main() {
  test('identical concurrent requests coalesce and successful details can be reused', () async {
    final response = Completer<http.Response>();
    var requests = 0;
    final client = TmdbClient(
      baseUri: Uri.https('catalog.example.test', '/v1'),
      client: MockClient((_) {
        requests++;
        return response.future;
      }),
    );
    const reuse = Duration(minutes: 2);
    final first = client.getJson('/movie/1', reuseFor: reuse);
    final second = client.getJson('movie/1', reuseFor: reuse);
    response.complete(http.Response('{"id":1}', 200));
    expect(await first, {'id': 1});
    expect(await second, {'id': 1});
    expect(await client.getJson('/movie/1', reuseFor: reuse), {'id': 1});
    expect(requests, 1);
  });

  test('rate-limited results are retried rather than cached', () async {
    var requests = 0;
    final client = TmdbClient(
      baseUri: Uri.https('catalog.example.test', '/v1'),
      client: MockClient((_) async {
        return ++requests == 1
            ? http.Response('', 429)
            : http.Response('{}', 200);
      }),
    );
    const reuse = Duration(minutes: 2);
    await expectLater(
      client.getJson('/movie/1', reuseFor: reuse),
      throwsException,
    );
    expect(await client.getJson('/movie/1', reuseFor: reuse), isEmpty);
    expect(requests, 2);
  });

  testWidgets('carousel titles reserve the same height at 200 percent scale', (
    tester,
  ) async {
    const choices = ['Dune', 'A much longer title from the cinema archive'];
    Future<double> height(String title) async {
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2)),
            child: Align(
              child: SizedBox(
                width: 270,
                child: CinematicTitle(title, reserveFor: choices, maxLines: 3),
              ),
            ),
          ),
        ),
      );
      return tester.getSize(find.byType(CinematicTitle)).height;
    }

    expect(await height(choices.first), await height(choices.last));
  });

  testWidgets(
    'star control supports tap, drag and half-step keyboard changes',
    (tester) async {
      var value = 0.0;
      double? committed;
      final focus = FocusNode();
      addTearDown(focus.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: StatefulBuilder(
                builder: (context, setState) => PersonalRating(
                  value: value,
                  focusNode: focus,
                  onChanged: (next) => setState(() => value = next),
                  onChangeEnd: (next) => committed = next,
                ),
              ),
            ),
          ),
        ),
      );
      final rating = find.byKey(const ValueKey('personal-rating'));
      final box = tester.getRect(rating);
      Offset at(double fraction) =>
          Offset(box.left + box.width * fraction, box.center.dy);
      await tester.tapAt(at(.49));
      await tester.pumpAndSettle();
      expect(committed, 2.5);
      await tester.dragFrom(at(.49), Offset(box.width * .39, 0));
      await tester.pumpAndSettle();
      expect(committed, 4.5);
      focus.requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(committed, 5);
    },
  );
}
