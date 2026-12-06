import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers.dart';
import '../../data/models/movie.dart';
import '../../data/repositories/watchlist_repository.dart';

final watchlistProvider =
    AsyncNotifierProvider<WatchlistNotifier, List<WatchItem>>(WatchlistNotifier.new);

/// ViewModel cua watchlist: giu StateFlow-tuong-duong (AsyncValue) cho UI.
class WatchlistNotifier extends AsyncNotifier<List<WatchItem>> {
  WatchlistRepository get _repo => ref.read(watchlistRepositoryProvider);
  String? get _uid => ref.read(authStateProvider).valueOrNull?.uid;

  @override
  Future<List<WatchItem>> build() async {
    // Dang nhap/dang xuat -> build lai va dong bo.
    final user = ref.watch(authStateProvider).valueOrNull;
    if (user != null) await _repo.syncWithRemote(user.uid);
    return _repo.getAll();
  }

  bool contains(int movieId) =>
      state.valueOrNull?.any((e) => e.movie.id == movieId) ?? false;

  Future<void> toggle(Movie movie) async {
    if (contains(movie.id)) {
      await _repo.remove(movie.id, _uid);
    } else {
      await _repo.upsert(
          WatchItem(movie: movie, addedAt: DateTime.now().millisecondsSinceEpoch), _uid);
      unawaited(ref.read(notificationServiceProvider).showAdded(movie.title));
    }
    await _reload();
  }

  Future<void> setRating(int movieId, double rating) =>
      _update(movieId, (i) => i.copyWith(myRating: rating));

  Future<void> toggleWatched(int movieId) =>
      _update(movieId, (i) => i.copyWith(watched: !i.watched));

  Future<void> remove(int movieId) async {
    await _repo.remove(movieId, _uid);
    await _reload();
  }

  Future<void> restore(WatchItem item) async {
    await _repo.upsert(item, _uid);
    await _reload();
  }

  Future<void> _update(int movieId, WatchItem Function(WatchItem) change) async {
    final items = state.valueOrNull ?? const [];
    final i = items.indexWhere((e) => e.movie.id == movieId);
    if (i < 0) return;
    await _repo.upsert(change(items[i]), _uid);
    await _reload();
  }

  Future<void> _reload() async => state = AsyncData(await _repo.getAll());
}
