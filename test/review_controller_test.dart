import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movie_watchlist/core/providers.dart';
import 'package:movie_watchlist/data/models/movie.dart';
import 'package:movie_watchlist/data/repositories/auth_repository.dart';
import 'package:movie_watchlist/features/detail/review_controller.dart';

import 'helpers/fakes.dart';

const _movie = Movie(id: 7, title: 'Interstellar');
const _user = AppUser(uid: 'u1', name: 'Hòa', email: 'hoa@example.com');

void main() {
  late FakeReviewRepo reviews;
  late FakeWatchlistRepo watchlist;

  Future<ProviderContainer> makeContainer({AppUser? user}) async {
    final c = ProviderContainer(overrides: [
      authStateProvider.overrideWith((ref) => Stream<AppUser?>.value(user)),
      reviewRepositoryProvider.overrideWithValue(reviews),
      watchlistRepositoryProvider.overrideWithValue(watchlist),
    ]);
    addTearDown(c.dispose);
    await c.read(authStateProvider.future); // cho Stream phat nguoi dung
    return c;
  }

  setUp(() {
    reviews = FakeReviewRepo();
    watchlist = FakeWatchlistRepo();
  });

  test('chua dang nhap: khong gui duoc va bao loi than thien', () async {
    final c = await makeContainer(user: null);

    final ok = await c.read(reviewFormProvider.notifier).submit(movie: _movie, rating: 5, text: 'Hay');

    expect(ok, isFalse);
    expect(c.read(reviewFormProvider).hasError, isTrue);
    expect(reviews.saved, isEmpty);
  });

  test('thieu sao hoac noi dung rong: khong gui', () async {
    final c = await makeContainer(user: _user);
    final n = c.read(reviewFormProvider.notifier);

    expect(await n.submit(movie: _movie, rating: 0, text: 'Hay'), isFalse);
    expect((c.read(reviewFormProvider).error as StateError).message, contains('sao'));

    expect(await n.submit(movie: _movie, rating: 4, text: '   '), isFalse);
    expect((c.read(reviewFormProvider).error as StateError).message, contains('nội dung'));

    expect(await n.submit(movie: _movie, rating: 4, text: 'a' * 501), isFalse);
    expect(reviews.saved, isEmpty);
  });

  test('gui thanh cong: luu dung uid, ten, sao va cat khoang trang', () async {
    final c = await makeContainer(user: _user);

    final ok = await c.read(reviewFormProvider.notifier)
        .submit(movie: _movie, rating: 4, text: '  Phim rất hay!  ');

    expect(ok, isTrue);
    final r = reviews.saved.single;
    expect(r.uid, 'u1');
    expect(r.userName, 'Hòa');
    expect(r.rating, 4);
    expect(r.text, 'Phim rất hay!');
    expect(c.read(reviewFormProvider).hasError, isFalse);
  });

  test('sua binh luan: giu createdAt cu, ghi de ban cu cua cung nguoi dung', () async {
    final c = await makeContainer(user: _user);
    final n = c.read(reviewFormProvider.notifier);

    await n.submit(movie: _movie, rating: 3, text: 'Tạm ổn');
    final first = reviews.saved.single;

    await n.submit(movie: _movie, rating: 5, text: 'Xem lại thấy hay hơn', existing: first);

    expect(reviews.saved.length, 1); // khong tao them ban thu hai
    expect(reviews.saved.single.rating, 5);
    expect(reviews.saved.single.createdAt, first.createdAt);
  });

  test('ket hop voi watchlist: phim da trong watchlist thi cap nhat sao ca nhan', () async {
    watchlist.items[7] = const WatchItem(movie: _movie, addedAt: 1);
    final c = await makeContainer(user: _user);

    await c.read(reviewFormProvider.notifier).submit(movie: _movie, rating: 5, text: 'Tuyệt');

    expect(watchlist.items[7]!.myRating, 5);
  });

  test('loi tu Firestore duoc dua vao state de giao dien hien thi', () async {
    reviews.failWith = Exception('permission-denied');
    final c = await makeContainer(user: _user);

    final ok = await c.read(reviewFormProvider.notifier).submit(movie: _movie, rating: 4, text: 'Hay');

    expect(ok, isFalse);
    expect(c.read(reviewFormProvider).hasError, isTrue);
  });

  test('xoa binh luan cua chinh minh', () async {
    final c = await makeContainer(user: _user);
    final n = c.read(reviewFormProvider.notifier);
    await n.submit(movie: _movie, rating: 4, text: 'Hay');

    final ok = await n.delete(_movie.id);

    expect(ok, isTrue);
    expect(reviews.saved, isEmpty);
    expect(reviews.deleted, ['7/u1']);
  });
}
