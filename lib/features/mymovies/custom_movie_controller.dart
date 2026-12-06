import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers.dart';
import '../../data/models/movie.dart';
import '../../data/repositories/custom_movie_repository.dart';
import '../watchlist/watchlist_controller.dart';

final customMoviesProvider =
    AsyncNotifierProvider<CustomMoviesNotifier, List<Movie>>(CustomMoviesNotifier.new);

/// ViewModel cua "Phim cua toi": them, sua, xoa phim tu tao.
class CustomMoviesNotifier extends AsyncNotifier<List<Movie>> {
  CustomMovieRepository get _repo => ref.read(customMovieRepositoryProvider);
  String? get _uid => ref.read(authStateProvider).valueOrNull?.uid;

  @override
  Future<List<Movie>> build() async {
    // Dang nhap/dang xuat -> build lai va dong bo.
    final user = ref.watch(authStateProvider).valueOrNull;
    if (user != null) await _repo.syncWithRemote(user.uid);
    return _repo.getAll();
  }

  /// id == 0 nghia la phim moi: cap id am (khong bao gio trung id TMDB).
  /// id khac 0 la sua phim da co. Tra ve phim da luu.
  Future<Movie> save(Movie movie) async {
    final toSave = movie.id == 0 ? movie.withId(-DateTime.now().millisecondsSinceEpoch) : movie;
    await _repo.save(toSave, _uid);
    _refreshRelated(toSave.id);
    state = AsyncData(await _repo.getAll());
    return toSave;
  }

  /// Xoa phim, dong thoi go no khoi watchlist.
  Future<void> delete(int id) async {
    await _repo.delete(id, _uid);
    _refreshRelated(id);
    state = AsyncData(await _repo.getAll());
  }

  /// Bao cac man hinh khac (chi tiet, watchlist) doc lai du lieu moi.
  void _refreshRelated(int id) {
    ref.invalidate(movieDetailProvider(id));
    ref.invalidate(trailerKeyProvider(id));
    ref.invalidate(watchlistProvider);
  }
}
