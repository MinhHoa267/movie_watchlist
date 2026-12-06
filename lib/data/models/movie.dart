import '../../core/config.dart';

/// Phim tu TMDB (id > 0) hoac phim do nguoi dung tu them (id < 0).
class Movie {
  const Movie({
    required this.id,
    required this.title,
    this.overview = '',
    this.posterPath,
    this.backdropPath,
    this.releaseDate,
    this.voteAverage = 0,
    this.runtime,
    this.genres = const [],
    this.trailerKey,
  });

  final int id;
  final String title;
  final String overview;
  final String? posterPath;
  final String? backdropPath;
  final String? releaseDate;
  final double voteAverage;
  final int? runtime;
  final List<String> genres;

  /// Ma video YouTube cua trailer. Chi dung cho phim tu them;
  /// phim TMDB lay trailer qua API (xem trailerKeyProvider).
  final String? trailerKey;

  /// Phim tu them co id am de khong bao gio trung voi id cua TMDB.
  bool get isCustom => id < 0;

  Movie withId(int newId) => Movie(
        id: newId,
        title: title,
        overview: overview,
        posterPath: posterPath,
        backdropPath: backdropPath,
        releaseDate: releaseDate,
        voteAverage: voteAverage,
        runtime: runtime,
        genres: genres,
        trailerKey: trailerKey,
      );

  factory Movie.fromTmdb(Map<String, dynamic> j) => Movie(
        id: j['id'] as int,
        title: (j['title'] ?? j['name'] ?? '') as String,
        overview: (j['overview'] ?? '') as String,
        posterPath: j['poster_path'] as String?,
        backdropPath: j['backdrop_path'] as String?,
        releaseDate: j['release_date'] as String?,
        voteAverage: (j['vote_average'] as num?)?.toDouble() ?? 0,
        runtime: j['runtime'] as int?,
        genres: ((j['genres'] as List?) ?? const [])
            .map((g) => (g as Map)['name'] as String)
            .toList(),
      );

  factory Movie.fromJson(Map<String, dynamic> j) => Movie(
        id: j['id'] as int,
        title: j['title'] as String,
        overview: (j['overview'] ?? '') as String,
        posterPath: j['posterPath'] as String?,
        backdropPath: j['backdropPath'] as String?,
        releaseDate: j['releaseDate'] as String?,
        voteAverage: (j['voteAverage'] as num?)?.toDouble() ?? 0,
        runtime: j['runtime'] as int?,
        genres: ((j['genres'] as List?) ?? const []).cast<String>(),
        trailerKey: j['trailerKey'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'overview': overview,
        'posterPath': posterPath,
        'backdropPath': backdropPath,
        'releaseDate': releaseDate,
        'voteAverage': voteAverage,
        'runtime': runtime,
        'genres': genres,
        'trailerKey': trailerKey,
      };

  String? get posterUrl => _imageUrl(posterPath, 'w500');
  String? get backdropUrl => _imageUrl(backdropPath, 'w780');
  String get year => (releaseDate != null && releaseDate!.length >= 4)
      ? releaseDate!.substring(0, 4)
      : '—';
}

/// Duong dan anh: phim tu them luu nguyen link http, phim TMDB chi luu duoi file.
String? _imageUrl(String? path, String size) {
  if (path == null || path.isEmpty) return null;
  if (path.startsWith('http') || path.startsWith('assets/')) return path;
  return '${AppConfig.imageBase}$size$path';
}

/// Phim tu them kem thoi diem sua gan nhat (dung de dong bo Firestore).
class CustomEntry {
  const CustomEntry(this.movie, this.updatedAt);
  final Movie movie;
  final int updatedAt;
}

/// Phim trong watchlist kem trang thai ca nhan.
class WatchItem {
  const WatchItem({
    required this.movie,
    required this.addedAt,
    this.watched = false,
    this.myRating = 0,
  });

  final Movie movie;
  final int addedAt;
  final bool watched;
  final double myRating; // 0..5

  WatchItem copyWith({bool? watched, double? myRating}) => WatchItem(
        movie: movie,
        addedAt: addedAt,
        watched: watched ?? this.watched,
        myRating: myRating ?? this.myRating,
      );

  Map<String, dynamic> toJson() => {
        'movie': movie.toJson(),
        'addedAt': addedAt,
        'watched': watched,
        'myRating': myRating,
      };

  factory WatchItem.fromJson(Map<String, dynamic> j) => WatchItem(
        movie: Movie.fromJson(Map<String, dynamic>.from(j['movie'] as Map)),
        addedAt: j['addedAt'] as int,
        watched: (j['watched'] ?? false) as bool,
        myRating: (j['myRating'] as num?)?.toDouble() ?? 0,
      );
}
