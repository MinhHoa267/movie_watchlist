import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;
import '../models/movie.dart';
import 'tmdb_api.dart';

/// Nguon phim "tai cho": doc assets/data/movies.json di kem trong app.
/// Co cung giao dien voi [TmdbApi] nen MovieRepository dung duoc ma khong phai sua gi.
/// Anh va trailer cung nam trong assets/ -> chay hoan toan offline.
class LocalMovieApi implements TmdbApi {
  LocalMovieApi({Future<String> Function()? loader})
      : _loader = loader ?? (() => rootBundle.loadString(assetPath));

  static const assetPath = 'assets/data/movies.json';
  final Future<String> Function() _loader;
  List<_Entry>? _cache;

  Future<List<_Entry>> _load() async {
    final cached = _cache;
    if (cached != null) return cached;
    final raw = jsonDecode(await _loader()) as List;
    return _cache = raw.map((e) {
      final map = Map<String, dynamic>.from(e as Map);
      return _Entry(
        Movie.fromJson(map),
        ((map['categories'] as List?) ?? const []).cast<String>(),
      );
    }).toList();
  }

  @override
  Future<List<Movie>> fetchMovies(String category) async => (await _load())
      .where((e) => e.categories.contains(category))
      .map((e) => e.movie)
      .toList();

  @override
  Future<List<Movie>> search(String query) async {
    final q = _fold(query.trim());
    return (await _load())
        .map((e) => e.movie)
        .where((m) => _fold(m.title).contains(q))
        .toList();
  }

  @override
  Future<Movie> fetchDetail(int id) async {
    for (final e in await _load()) {
      if (e.movie.id == id) return e.movie;
    }
    throw StateError('Không tìm thấy phim trong dữ liệu có sẵn.');
  }

  /// Trailer cua phim: duong dan video trong assets (vd assets/trailers/t1001.mp4).
  @override
  Future<String?> fetchTrailerKey(int id) async {
    try {
      return (await fetchDetail(id)).trailerKey;
    } catch (_) {
      return null;
    }
  }
}

class _Entry {
  const _Entry(this.movie, this.categories);
  final Movie movie;
  final List<String> categories;
}

const _accented = 'àáạảãâầấậẩẫăằắặẳẵèéẹẻẽêềếệểễìíịỉĩòóọỏõôồốộổỗơờớợởỡùúụủũưừứựửữỳýỵỷỹđ';
const _plain = 'aaaaaaaaaaaaaaaaaeeeeeeeeeeeiiiiiooooooooooooooooouuuuuuuuuuuyyyyyd';

/// Chu thuong va bo dau tieng Viet de tim "trai tim" ra "Trái Tim".
String _fold(String input) {
  final s = input.toLowerCase();
  final b = StringBuffer();
  for (final ch in s.split('')) {
    final i = _accented.indexOf(ch);
    b.write(i >= 0 ? _plain[i] : ch);
  }
  return b.toString();
}
