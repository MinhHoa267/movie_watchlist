import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:movie_watchlist/data/remote/local_movie_api.dart';

const _sample = '''
[
  {"id": 1, "title": "Hành Tinh Cuối Cùng", "overview": "A", "posterPath": "assets/posters/p1.jpg",
   "backdropPath": "assets/backdrops/b1.jpg", "releaseDate": "2026-10-15", "voteAverage": 8.1,
   "runtime": 128, "genres": ["Phiêu lưu"], "trailerKey": "assets/trailers/t1.mp4",
   "categories": ["popular", "now_playing"]},
  {"id": 2, "title": "Bóng Đêm Sài Gòn", "overview": "B", "posterPath": null, "backdropPath": null,
   "releaseDate": "2027-01-01", "voteAverage": 0, "runtime": null, "genres": [],
   "trailerKey": null, "categories": ["upcoming"]}
]
''';

void main() {
  group('LocalMovieApi (dữ liệu mẫu)', () {
    late LocalMovieApi api;
    setUp(() => api = LocalMovieApi(loader: () async => _sample));

    test('fetchMovies lọc đúng theo mục', () async {
      expect((await api.fetchMovies('popular')).map((m) => m.id), [1]);
      expect((await api.fetchMovies('upcoming')).map((m) => m.id), [2]);
      expect(await api.fetchMovies('khong_co'), isEmpty);
    });

    test('search không phân biệt hoa thường và dấu tiếng Việt', () async {
      expect((await api.search('hanh tinh')).single.id, 1);
      expect((await api.search('SAI GON')).single.id, 2);
      expect((await api.search('Bóng Đêm')).single.id, 2);
      expect(await api.search('xyz'), isEmpty);
    });

    test('fetchDetail trả phim đúng, id lạ thì ném StateError', () async {
      expect((await api.fetchDetail(1)).title, 'Hành Tinh Cuối Cùng');
      expect(() => api.fetchDetail(999), throwsStateError);
    });

    test('fetchTrailerKey trả đường dẫn video trong assets, id lạ trả null', () async {
      expect(await api.fetchTrailerKey(1), 'assets/trailers/t1.mp4');
      expect(await api.fetchTrailerKey(2), isNull);
      expect(await api.fetchTrailerKey(999), isNull);
    });
  });

  group('Dữ liệu thật trong assets/', () {
    test('movies.json hợp lệ: id duy nhất, đủ 3 mục, mọi file ảnh/video đều tồn tại', () async {
      final api = LocalMovieApi(loader: () => File(LocalMovieApi.assetPath).readAsString());

      final all = <int, dynamic>{};
      for (final category in ['popular', 'upcoming', 'now_playing']) {
        final list = await api.fetchMovies(category);
        expect(list, isNotEmpty, reason: 'Mục $category đang trống');
        for (final m in list) {
          all[m.id] = m;
        }
      }
      expect(all.length, greaterThanOrEqualTo(8));

      for (final m in all.values) {
        expect(m.id, isPositive, reason: 'Phim có sẵn phải có id dương');
        for (final path in [m.posterPath, m.backdropPath, m.trailerKey]) {
          expect(path, isNotNull, reason: '${m.title} thiếu ảnh hoặc trailer');
          expect(File(path as String).existsSync(), isTrue, reason: 'Không thấy file $path');
        }
      }
    });
  });
}
