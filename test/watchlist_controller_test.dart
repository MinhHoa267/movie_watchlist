import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:movie_watchlist/core/providers.dart';
import 'package:movie_watchlist/data/models/movie.dart';
import 'package:movie_watchlist/data/repositories/auth_repository.dart';
import 'package:movie_watchlist/data/repositories/watchlist_repository.dart';
import 'package:movie_watchlist/data/services/notification_service.dart';
import 'package:movie_watchlist/features/watchlist/watchlist_controller.dart';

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

class MockNotifications extends Mock implements NotificationService {}

const _movie = Movie(id: 1, title: 'Inception');

void main() {
  late FakeWatchlistRepo repo;
  late MockNotifications notifications;
  late ProviderContainer container;

  setUp(() async {
    repo = FakeWatchlistRepo();
    notifications = MockNotifications();
    when(() => notifications.showAdded(any())).thenAnswer((_) async {});
    container = ProviderContainer(overrides: [
      watchlistRepositoryProvider.overrideWithValue(repo),
      notificationServiceProvider.overrideWithValue(notifications),
      authStateProvider.overrideWith((ref) => Stream<AppUser?>.value(null)),
    ]);
    await container.read(watchlistProvider.future);
  });

  tearDown(() => container.dispose());

  test('toggle: thêm rồi xoá phim khỏi watchlist', () async {
    final n = container.read(watchlistProvider.notifier);

    await n.toggle(_movie);
    expect(container.read(watchlistProvider).value!.map((e) => e.movie.id), [1]);

    await n.toggle(_movie);
    expect(container.read(watchlistProvider).value, isEmpty);
  });

  test('thêm phim sẽ gửi thông báo cục bộ đúng một lần', () async {
    await container.read(watchlistProvider.notifier).toggle(_movie);
    verify(() => notifications.showAdded('Inception')).called(1);
  });

  test('setRating và toggleWatched cập nhật đúng phim', () async {
    final n = container.read(watchlistProvider.notifier);
    await n.toggle(_movie);

    await n.setRating(1, 4);
    await n.toggleWatched(1);

    final item = container.read(watchlistProvider).value!.single;
    expect(item.myRating, 4);
    expect(item.watched, isTrue);
  });

  test('restore đưa phim vừa xoá trở lại (hoàn tác)', () async {
    final n = container.read(watchlistProvider.notifier);
    await n.toggle(_movie);
    final item = container.read(watchlistProvider).value!.single;

    await n.remove(1);
    expect(container.read(watchlistProvider).value, isEmpty);

    await n.restore(item);
    expect(container.read(watchlistProvider).value!.length, 1);
  });
}
