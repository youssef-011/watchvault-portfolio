import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:watchvault/core/models/media_key.dart';
import 'package:watchvault/core/models/media_type.dart';
import 'package:watchvault/features/catalog/data/catalog_exception.dart';
import 'package:watchvault/features/catalog/data/tmdb_catalog_repository.dart';
import 'package:watchvault/features/catalog/data/tmdb_client.dart';
import 'package:watchvault/features/catalog/data/tmdb_image_url.dart';

TmdbCatalogRepository repository(
  Object? Function(Uri url) respond, {
  int status = 200,
}) => TmdbCatalogRepository(
  client: TmdbClient(
    baseUri: Uri.https('catalog.example.test', '/v1'),
    client: MockClient(
      (request) async =>
          http.Response(jsonEncode(respond(request.url)), status),
    ),
  ),
);

void main() {
  test(
    'bundles details and maps credits, artwork and related titles',
    () async {
      var calls = 0;
      final catalog = repository((url) {
        calls++;
        expect(
          url.queryParameters['append_to_response'],
          'credits,videos,similar,recommendations',
        );
        return {
          'id': 51,
          'title': 'Title',
          'backdrop_path': '/back.jpg',
          'runtime': 125,
          'vote_count': 200,
          'status': 'Released',
          'credits': {
            'cast': [
              {
                'name': 'A Performer',
                'character': 'Character',
                'profile_path': '/actor.jpg',
              },
              false,
            ],
            'crew': [
              {'name': 'A Director', 'job': 'Director'},
            ],
          },
          'similar': {
            'results': [
              {'id': 51, 'title': 'Title'},
              {'id': 1, 'title': 'Other'},
              {'id': 1, 'title': 'Duplicate'},
            ],
          },
          'recommendations': {
            'results': [
              {'id': 7, 'title': 'Another'},
            ],
          },
        };
      });
      final detail = await catalog.details(
        const MediaKey(type: MediaType.movie, id: 51),
      );
      expect(calls, 1);
      expect(detail.backdropPath, '/back.jpg');
      expect(detail.cast.single.profilePath, '/actor.jpg');
      expect(detail.directors.single.name, 'A Director');
      expect(detail.voteCount, 200);
      expect(detail.recommendations.single.id, 7);
      expect(detail.similar.single.id, 1);
      expect(detail.item.toMap().containsKey('backdropPath'), isFalse);
    },
  );

  test('accepts official trailer IDs only from supported providers', () async {
    final catalog = repository(
      (_) => {
        'id': 10,
        'name': 'Series',
        'number_of_episodes': 8,
        'created_by': [
          {'name': 'Creator'},
        ],
        'videos': {
          'results': [
            {
              'official': true,
              'type': 'Trailer',
              'site': 'YouTube',
              'key': 'https://bad.invalid',
            },
            {
              'official': false,
              'type': 'Trailer',
              'site': 'Vimeo',
              'key': '12345',
            },
            {
              'official': true,
              'type': 'Teaser',
              'site': 'YouTube',
              'key': 'Abc_def1234',
            },
            {
              'official': true,
              'type': 'Trailer',
              'site': 'YouTube',
              'key': 'Abc_def1234',
            },
          ],
        },
        'credits': 'missing',
      },
    );
    final detail = await catalog.details(
      const MediaKey(type: MediaType.series, id: 10),
    );
    expect(detail.episodes, 8);
    expect(detail.crew.single.role, 'Creator');
    expect(detail.cast, isEmpty);
    expect(
      detail.officialTrailer?.url.toString(),
      'https://www.youtube.com/watch?v=Abc_def1234',
    );
  });

  test('uses typed genre discovery and caps the pagination cursor', () async {
    final catalog = repository((url) {
      if (url.path.endsWith('/genre/tv/list')) {
        return {
          'genres': [
            {'id': 18, 'name': 'Drama'},
            {'id': -1, 'name': 'Bad'},
          ],
        };
      }
      if (url.path.endsWith('/discover/tv')) {
        expect(url.queryParameters['with_genres'], '18');
      }
      return {
        'total_pages': 700,
        'results': [
          {'id': 1, 'name': 'Series'},
        ],
      };
    });
    final genre = (await catalog.genres(MediaType.series)).single;
    expect(
      (await catalog.discover(MediaType.series, genreId: genre.id)).nextPage,
      2,
    );
    expect(
      (await catalog.discover(
        MediaType.series,
        genreId: genre.id,
        page: 500,
      )).nextPage,
      isNull,
    );
    expect(() => catalog.upcomingMovies(page: 501), throwsRangeError);
  });

  test(
    'requests the upcoming route and preserves typed rate-limit errors',
    () async {
      final catalog = repository((url) {
        expect(url.path, endsWith('/movie/upcoming'));
        expect(url.queryParameters['page'], '2');
        return {'status_message': 'rate limited'};
      }, status: 429);
      await expectLater(
        catalog.upcomingMovies(page: 2),
        throwsA(isA<CatalogException>()),
      );
    },
  );

  test('sizes artwork and rejects unsafe or malformed filenames', () {
    expect(posterSizeFor(340), 'w342');
    expect(posterSizeFor(520), 'w780');
    expect(backdropUrl('/wide.jpg', 1100), endsWith('/w1280/wide.jpg'));
    expect(profileUrl('/actor.jpg'), endsWith('/w185/actor.jpg'));
    expect(posterUrl('//outside.example/image.jpg'), isNull);
    expect(posterUrl('/bad.jpg?query'), isNull);
  });
}
