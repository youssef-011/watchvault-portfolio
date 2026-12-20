import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:watchvault/core/models/media_item.dart';
import 'package:watchvault/features/catalog/data/catalog_exception.dart';
import 'package:watchvault/features/catalog/domain/catalog_repository.dart';
import 'package:watchvault/features/catalog/presentation/catalog_exception_message.dart';

enum SearchResultsStatus { idle, loading, ready, error }

class SearchResultsController extends ChangeNotifier {
  SearchResultsController({
    required this.catalog,
    this.debounceDuration = const Duration(milliseconds: 400),
  });

  final CatalogRepository catalog;
  final Duration debounceDuration;
  Timer? _timer;
  String _query = '';
  List<MediaItem> _results = const [];
  SearchResultsStatus _status = SearchResultsStatus.idle;
  String? _errorMessage;
  int _requestToken = 0;
  int? _nextPage;
  bool _loadingMore = false;
  String? _pageError;

  bool get hasMore => _nextPage != null;
  bool get loadingMore => _loadingMore;
  String? get pageError => _pageError;

  String get query => _query;
  List<MediaItem> get results => _results;
  SearchResultsStatus get status => _status;
  String? get errorMessage => _errorMessage;

  void setQuery(String query) {
    _query = query.trim();
    _requestToken++;
    _timer?.cancel();
    _results = const [];
    _nextPage = null;
    _loadingMore = false;
    _pageError = null;
    _errorMessage = null;
    if (_query.length < 2) {
      _status = SearchResultsStatus.idle;
      notifyListeners();
      return;
    }
    _status = SearchResultsStatus.loading;
    notifyListeners();
    final token = _requestToken;
    _timer = Timer(debounceDuration, () => unawaited(_search(token)));
  }

  Future<void> retry() async {
    _timer?.cancel();
    if (_query.length < 2) return;
    _requestToken++;
    _status = SearchResultsStatus.loading;
    _errorMessage = null;
    notifyListeners();
    await _search(_requestToken);
  }

  Future<void> _search(int token) async {
    try {
      final page = await catalog.searchPage(_query);
      if (token != _requestToken || isDisposed) return;
      _results = List<MediaItem>.unmodifiable(page.items);
      _nextPage = page.nextPage;
      _status = SearchResultsStatus.ready;
      _errorMessage = null;
    } on Object catch (error) {
      if (token != _requestToken || isDisposed) return;
      _status = SearchResultsStatus.error;
      _errorMessage = error is CatalogException
          ? error.userMessage
          : 'Something went wrong. Try again.';
    }
    if (!isDisposed) notifyListeners();
  }

  Future<void> loadMore() async {
    final next = _nextPage;
    if (_disposed ||
        next == null ||
        _loadingMore ||
        _status != SearchResultsStatus.ready) {
      return;
    }
    final token = _requestToken;
    _loadingMore = true;
    _pageError = null;
    notifyListeners();
    try {
      final page = await catalog.searchPage(_query, page: next);
      if (_disposed || token != _requestToken) return;
      final seen = _results.map((item) => item.key).toSet();
      _results = List.unmodifiable([
        ..._results,
        ...page.items.where((item) => seen.add(item.key)),
      ]);
      _nextPage = page.nextPage;
    } on Object catch (error) {
      if (_disposed || token != _requestToken) return;
      _pageError = error is CatalogException
          ? error.userMessage
          : 'Could not load more titles.';
    }
    _loadingMore = false;
    notifyListeners();
  }

  bool _disposed = false;
  bool get isDisposed => _disposed;

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    super.dispose();
  }
}
