import 'package:dio/dio.dart';
import '../../core/config.dart';
import '../models/movie.dart';

class TmdbApi {
  TmdbApi(this._dio);
  final Dio _dio;

  factory TmdbApi.create() => TmdbApi(Dio(BaseOptions(
        baseUrl: AppConfig.tmdbBaseUrl,
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 10),
        queryParameters: {'api_key': AppConfig.tmdbApiKey, 'language': 'vi-VN'},
      )));

  void _ensureKey() {
    if (AppConfig.tmdbApiKey.isEmpty) {
      throw StateError('Thiếu TMDB_API_KEY. Chạy với --dart-define=TMDB_API_KEY=...');
    }
  }

  List<Movie> _parse(dynamic data) => ((data['results'] as List?) ?? const [])
      .map((e) => Movie.fromTmdb(e as Map<String, dynamic>))
      .toList();

  /// category: popular | upcoming | now_playing
  Future<List<Movie>> fetchMovies(String category) async {
    _ensureKey();
    final r = await _dio.get('/movie/$category');
    return _parse(r.data);
  }

  Future<List<Movie>> search(String query) async {
    _ensureKey();
    final r = await _dio.get('/search/movie', queryParameters: {'query': query});
    return _parse(r.data);
  }

  Future<Movie> fetchDetail(int id) async {
    _ensureKey();
    final r = await _dio.get('/movie/$id');
    return Movie.fromTmdb(r.data as Map<String, dynamic>);
  }

  /// Tim ma video YouTube cua trailer. Uu tien: Trailer chinh thuc > Trailer > Teaser > video bat ky.
  /// Goi voi language=en-US vi TMDB it khi co trailer tieng Viet.
  Future<String?> fetchTrailerKey(int id) async {
    _ensureKey();
    final r = await _dio.get('/movie/$id/videos', queryParameters: {'language': 'en-US'});
    final videos = ((r.data['results'] as List?) ?? const [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .where((v) => v['site'] == 'YouTube' && v['key'] is String)
        .toList();

    Map<String, dynamic>? first(bool Function(Map<String, dynamic>) test) {
      for (final v in videos) {
        if (test(v)) return v;
      }
      return null;
    }

    final best = first((v) => v['type'] == 'Trailer' && v['official'] == true) ??
        first((v) => v['type'] == 'Trailer') ??
        first((v) => v['type'] == 'Teaser') ??
        (videos.isNotEmpty ? videos.first : null);
    return best?['key'] as String?;
  }
}
