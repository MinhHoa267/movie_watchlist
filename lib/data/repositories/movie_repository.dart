import 'package:flutter/foundation.dart';
import '../local/app_database.dart';
import '../models/movie.dart';
import '../remote/tmdb_api.dart';

class MoviesResult {
  const MoviesResult(this.movies, {this.fromCache = false});
  final List<Movie> movies;
  final bool fromCache;
}

/// Nguon du lieu duy nhat cho phim: goi API, luu cache, loi mang -> doc cache.
class MovieRepository {
  MovieRepository(this._api, this._db);
  final TmdbApi _api;
  final AppDatabase _db;

  Future<MoviesResult> getMovies(String category) async {
    try {
      final movies = await _api.fetchMovies(category);
      await _db.saveCategory(category, movies);
      return MoviesResult(movies);
    } catch (e) {
      // In ra Debug Console de biet nguyen nhan that (mang, key sai, timeout...)
      debugPrint('[TMDB] getMovies($category) loi: $e');
      final cached = await _db.getCategory(category);
      if (cached.isEmpty) rethrow;
      return MoviesResult(cached, fromCache: true);
    }
  }

  Future<List<Movie>> search(String query) => _api.search(query);

  Future<Movie> getDetail(int id) async {
    // Phim tu them (id am) chi nam trong may, khong goi TMDB.
    if (id < 0) {
      final entry = await _db.getCustomMovie(id);
      if (entry == null) throw StateError('Không tìm thấy phim này.');
      return entry.movie;
    }
    try {
      final movie = await _api.fetchDetail(id);
      await _db.saveMovie(movie);
      return movie;
    } catch (e) {
      debugPrint('[TMDB] getDetail($id) loi: $e');
      final cached = await _db.getMovie(id);
      if (cached == null) rethrow;
      return cached;
    }
  }

  /// Ma video YouTube cua trailer (phim TMDB). Can mang.
  Future<String?> getTrailerKey(int id) => _api.fetchTrailerKey(id);
}
