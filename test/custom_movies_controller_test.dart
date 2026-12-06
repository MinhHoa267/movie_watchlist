import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movie_watchlist/core/providers.dart';
import 'package:movie_watchlist/data/models/movie.dart';
import 'package:movie_watchlist/data/repositories/auth_repository.dart';
import 'package:movie_watchlist/features/mymovies/custom_movie_controller.dart';

import 'helpers/fakes.dart';

void main() {
  late FakeCustomRepo repo;
  late ProviderContainer container;

  setUp(() async {
    repo = FakeCustomRepo();
    container = ProviderContainer(overrides: [
      customMovieRepositoryProvider.overrideWithValue(repo),
      authStateProvider.overrideWith((ref) => Stream<AppUser?>.value(null)),
    ]);
    await container.read(authStateProvider.future); // cho Stream dang nhap phat xong
    await container.read(customMoviesProvider.future);
  });
  tearDown(() => container.dispose());

  test('them phim moi: duoc cap id am de khong trung id TMDB', () async {
    final saved = await container
        .read(customMoviesProvider.notifier)
        .save(const Movie(id: 0, title: 'Phim A'));

    expect(saved.id, isNegative);
    expect(saved.isCustom, isTrue);
    expect(container.read(customMoviesProvider).value!.single.title, 'Phim A');
  });

  test('sua phim: giu nguyen id, chi doi noi dung', () async {
    final n = container.read(customMoviesProvider.notifier);
    final saved = await n.save(const Movie(id: 0, title: 'Phim A'));

    await n.save(Movie(id: saved.id, title: 'Phim A (bản sửa)', overview: 'Mô tả mới'));

    final list = container.read(customMoviesProvider).value!;
    expect(list.length, 1);
    expect(list.single.id, saved.id);
    expect(list.single.title, 'Phim A (bản sửa)');
  });

  test('xoa phim: bien mat khoi danh sach va repository duoc goi xoa', () async {
    final n = container.read(customMoviesProvider.notifier);
    final saved = await n.save(const Movie(id: 0, title: 'Phim A'));

    await n.delete(saved.id);

    expect(container.read(customMoviesProvider).value, isEmpty);
    expect(repo.deletedIds, [saved.id]);
  });
}
