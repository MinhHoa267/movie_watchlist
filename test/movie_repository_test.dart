import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:movie_watchlist/data/local/app_database.dart';
import 'package:movie_watchlist/data/models/movie.dart';
import 'package:movie_watchlist/data/remote/tmdb_api.dart';
import 'package:movie_watchlist/data/repositories/movie_repository.dart';

class MockApi extends Mock implements TmdbApi {}

class MockDb extends Mock implements AppDatabase {}

void main() {
  late MockApi api;
  late MockDb db;
  late MovieRepository repo;
  const movies = [Movie(id: 1, title: 'A'), Movie(id: 2, title: 'B')];

  setUp(() {
    api = MockApi();
    db = MockDb();
    repo = MovieRepository(api, db);
  });

  test('có mạng: trả dữ liệu mới và lưu cache', () async {
    when(() => api.fetchMovies('popular')).thenAnswer((_) async => movies);
    when(() => db.saveCategory('popular', movies)).thenAnswer((_) async {});

    final r = await repo.getMovies('popular');

    expect(r.fromCache, isFalse);
    expect(r.movies, movies);
    verify(() => db.saveCategory('popular', movies)).called(1);
  });

  test('mất mạng: đọc cache và đánh dấu fromCache', () async {
    when(() => api.fetchMovies('popular')).thenThrow(Exception('no network'));
    when(() => db.getCategory('popular')).thenAnswer((_) async => movies);

    final r = await repo.getMovies('popular');

    expect(r.fromCache, isTrue);
    expect(r.movies, movies);
  });

  test('mất mạng và cache rỗng: ném lỗi để UI hiện ErrorView', () async {
    when(() => api.fetchMovies('popular')).thenThrow(Exception('no network'));
    when(() => db.getCategory('popular')).thenAnswer((_) async => []);

    expect(() => repo.getMovies('popular'), throwsException);
  });

  test('phim tự thêm (id âm): đọc từ SQLite, không gọi TMDB', () async {
    const custom = Movie(id: -5, title: 'Phim tự tạo');
    when(() => db.getCustomMovie(-5)).thenAnswer((_) async => const CustomEntry(custom, 1));

    final m = await repo.getDetail(-5);

    expect(m.title, 'Phim tự tạo');
    verifyNever(() => api.fetchDetail(any()));
  });

  test('phim tự thêm không còn trong máy: ném StateError', () async {
    when(() => db.getCustomMovie(-9)).thenAnswer((_) async => null);

    expect(() => repo.getDetail(-9), throwsStateError);
  });
}
