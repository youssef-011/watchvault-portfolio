import 'package:flutter/material.dart';
import 'package:watchvault/app.dart';
import 'package:watchvault/core/models/media_item.dart';
import 'package:watchvault/core/models/media_type.dart';

import '../test/helpers/fake_catalog_repository.dart';

void main() =>
    runApp(WatchVaultApp(catalog: FakeCatalogRepository(items: _titles)));

const _titles = [
  MediaItem(
    id: 101,
    title: 'The Meridian Signal',
    type: MediaType.movie,
    year: 2025,
    voteAverage: 8.4,
    overview: 'A radio archivist hears a broadcast from a station that closed decades ago.',
  ),
  MediaItem(
    id: 102,
    title: 'After the Orchard',
    type: MediaType.series,
    year: 2024,
    voteAverage: 8.1,
    overview: 'Two siblings return to the valley to catalogue their family recordings.',
  ),
  MediaItem(
    id: 103,
    title: 'Rain over Halcyon',
    type: MediaType.movie,
    year: 2025,
    voteAverage: 7.8,
    overview:
        'A courier crosses a submerged city with a letter that cannot wait.',
  ),
  MediaItem(
    id: 104,
    title: 'The Quiet Circuit',
    type: MediaType.series,
    year: 2023,
    voteAverage: 7.9,
    overview: 'A repair shop becomes the meeting place for a neighborhood after dark.',
  ),
  MediaItem(
    id: 105,
    title: 'Where the Water Turns',
    type: MediaType.movie,
    year: 2024,
    voteAverage: 8.0,
    overview:
        'A surveyor follows a changing shoreline with an old field journal.',
  ),
  MediaItem(
    id: 106,
    title: 'Northbound at Dusk',
    type: MediaType.series,
    year: 2025,
    voteAverage: 8.2,
    overview:
        'The crew of a night train retraces a route absent from modern maps.',
  ),
];
