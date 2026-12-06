import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:movie_watchlist/core/providers.dart';
import 'package:movie_watchlist/data/models/movie.dart';
import 'package:movie_watchlist/data/repositories/movie_repository.dart';
import 'package:movie_watchlist/features/search/search_controller.dart';

class MockMovieRepo extends Mock implements MovieRepository {}

void main() {
  late MockMovieRepo repo;
  late ProviderContainer container;
  const movie = Movie(id: 7, title: 'Interstellar');

  setUp(() {
    repo = MockMovieRepo();
    container = ProviderContainer(
        overrides: [movieRepositoryProvider.overrideWithValue(repo)]);
  });
  tearDown(() => container.dispose());

  test('tìm kiếm thành công trả về danh sách phim', () async {
    when(() => repo.search('inter')).thenAnswer((_) async => [movie]);

    await container.read(searchProvider.notifier).search('inter');

    expect(container.read(searchProvider).value, [movie]);
  });

  test('từ khoá rỗng không gọi API và xoá kết quả', () async {
    await container.read(searchProvider.notifier).search('   ');

    expect(container.read(searchProvider).value, isEmpty);
    verifyNever(() => repo.search(any()));
  });

  test('lỗi mạng chuyển state sang AsyncError', () async {
    when(() => repo.search(any())).thenThrow(Exception('offline'));

    await container.read(searchProvider.notifier).search('abc');

    expect(container.read(searchProvider).hasError, isTrue);
  });
}
