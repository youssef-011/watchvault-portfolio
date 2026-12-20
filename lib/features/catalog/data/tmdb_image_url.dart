final _fileName = RegExp(
  r'^[A-Za-z0-9_-]+\.(?:jpe?g|png|webp)$',
  caseSensitive: false,
);

String posterSizeFor(double physicalWidth) => switch (physicalWidth) {
  <= 185 => 'w185',
  <= 342 => 'w342',
  <= 500 => 'w500',
  _ => 'w780',
};

String? backdropUrl(String? path, double physicalWidth) =>
    posterUrl(path, size: physicalWidth <= 780 ? 'w780' : 'w1280');

String? profileUrl(String? path) => posterUrl(path, size: 'w185');

String? posterUrl(String? posterPath, {String size = 'w342'}) {
  if (posterPath == null || posterPath.trim().isEmpty) {
    return null;
  }
  final path = posterPath.trim();
  final file = path.startsWith('/') ? path.substring(1) : path;
  if (!_fileName.hasMatch(file)) return null;
  return 'https://image.tmdb.org/t/p/$size/$file';
}
