import 'package:movie_watchlist/data/models/movie.dart';
import 'package:movie_watchlist/data/models/review.dart';
import 'package:movie_watchlist/data/repositories/custom_movie_repository.dart';
import 'package:movie_watchlist/data/repositories/review_repository.dart';
import 'package:movie_watchlist/data/repositories/watchlist_repository.dart';

/// Repository gia luu trong bo nho: test khong can SQLite hay Firebase that.
class FakeWatchlistRepo implements WatchlistRepository {
  final items = <int, WatchItem>{};

  @override
  Future<List<WatchItem>> getAll() async =>
      items.values.toList()..sort((a, b) => b.addedAt.compareTo(a.addedAt));

  @override
  Future<void> upsert(WatchItem item, String? uid) async => items[item.movie.id] = item;

  @override
  Future<void> remove(int movieId, String? uid) async => items.remove(movieId);

  @override
  Future<void> syncWithRemote(String uid) async {}
}

class FakeReviewRepo implements ReviewRepository {
  final saved = <Review>[];
  final deleted = <String>[];
  Object? failWith; // dat de gia lap loi (vd mat quyen)

  @override
  Stream<List<Review>> watch(int movieId) =>
      Stream.value(saved.where((r) => r.movieId == movieId).toList());

  @override
  Future<void> save(Review review) async {
    if (failWith != null) throw failWith!;
    saved.removeWhere((r) => r.uid == review.uid && r.movieId == review.movieId);
    saved.add(review);
  }

  @override
  Future<void> delete(int movieId, String uid) async {
    saved.removeWhere((r) => r.uid == uid && r.movieId == movieId);
    deleted.add('$movieId/$uid');
  }
}

class FakeCustomRepo implements CustomMovieRepository {
  final movies = <int, Movie>{};
  final deletedIds = <int>[];

  @override
  Future<List<Movie>> getAll() async => movies.values.toList();

  @override
  Future<void> save(Movie movie, String? uid) async => movies[movie.id] = movie;

  @override
  Future<void> delete(int id, String? uid) async {
    movies.remove(id);
    deletedIds.add(id);
  }

  @override
  Future<void> syncWithRemote(String uid) async {}
}
