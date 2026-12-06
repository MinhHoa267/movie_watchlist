import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers.dart';
import '../../data/models/movie.dart';

final searchProvider =
    NotifierProvider<SearchNotifier, AsyncValue<List<Movie>>>(SearchNotifier.new);

class SearchNotifier extends Notifier<AsyncValue<List<Movie>>> {
  int _ticket = 0;

  @override
  AsyncValue<List<Movie>> build() => const AsyncData([]);

  Future<void> search(String query) async {
    final q = query.trim();
    final ticket = ++_ticket;
    if (q.isEmpty) {
      state = const AsyncData([]);
      return;
    }
    state = const AsyncLoading();
    final result =
        await AsyncValue.guard(() => ref.read(movieRepositoryProvider).search(q));
    if (ticket == _ticket) state = result; // bo qua ket qua cu (race condition)
  }
}
