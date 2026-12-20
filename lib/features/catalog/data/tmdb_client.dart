import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:watchvault/features/catalog/data/catalog_exception.dart';

import '../../../core/config/app_config.dart';

class TmdbClient {
  TmdbClient({
    http.Client? client,
    Uri? baseUri,
    this.timeout = const Duration(seconds: 10),
  }) : _client = client ?? http.Client(),
       _baseUri = baseUri ?? Uri.tryParse(AppConfig.catalogProxyUrl);

  final http.Client _client;
  final Uri? _baseUri;
  final Duration timeout;
  final _pending = <Uri, Future<Object?>>{};
  final _recent = <Uri, (DateTime, Object?)>{};
  static const _maxRecent = 8;

  Future<Object?> getJson(
    String endpoint, {
    Map<String, String> queryParameters = const {},
    Duration reuseFor = Duration.zero,
  }) async {
    final baseUri = _baseUri;
    if (baseUri == null ||
        baseUri.scheme != 'https' ||
        !baseUri.hasAuthority ||
        baseUri.host.isEmpty ||
        baseUri.userInfo.isNotEmpty ||
        baseUri.hasQuery ||
        baseUri.hasFragment ||
        baseUri.path != '/v1') {
      throw const CatalogException.unauthorized();
    }

    final normalizedEndpoint = endpoint.startsWith('/')
        ? endpoint.substring(1)
        : endpoint;
    final uri = baseUri.replace(
      path: '${baseUri.path}/$normalizedEndpoint',
      queryParameters: {'language': 'en-US', ...queryParameters},
    );

    if (_recent.remove(uri) case (final expires, final data)
        when expires.isAfter(DateTime.now())) {
      _recent[uri] = (expires, data);
      return data;
    }
    final pending = _pending[uri];
    if (pending != null) return pending;
    final request = _request(uri);
    _pending[uri] = request;
    try {
      final data = await request;
      if (reuseFor > Duration.zero) {
        _recent[uri] = (DateTime.now().add(reuseFor), data);
        if (_recent.length > _maxRecent) _recent.remove(_recent.keys.first);
      }
      return data;
    } finally {
      _pending.remove(uri);
    }
  }

  Future<Object?> _request(Uri uri) async {
    late final http.Response response;
    try {
      response = await _client
          .get(uri, headers: {'Accept': 'application/json'})
          .timeout(timeout);
    } on TimeoutException {
      throw const CatalogException.network();
    } on http.ClientException {
      throw const CatalogException.network();
    } on Object {
      throw const CatalogException.network();
    }

    switch (response.statusCode) {
      case 401:
        throw const CatalogException.unauthorized();
      case 404:
        throw const CatalogException.notFound();
      case 429:
        throw const CatalogException.rateLimited();
      case >= 500:
        throw const CatalogException.server();
      case >= 400:
        throw const CatalogException.server();
    }

    try {
      return jsonDecode(response.body);
    } on FormatException {
      throw const CatalogException.parse();
    }
  }
}
