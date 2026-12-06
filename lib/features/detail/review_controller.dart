import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers.dart';
import '../../data/models/movie.dart';
import '../../data/models/review.dart';
import '../watchlist/watchlist_controller.dart';

/// Danh sach binh luan cua mot phim, cap nhat thoi gian thuc tu Firestore.
final reviewsProvider = StreamProvider.family<List<Review>, int>(
    (ref, movieId) => ref.watch(reviewRepositoryProvider).watch(movieId));

final reviewFormProvider =
    NotifierProvider<ReviewFormNotifier, AsyncValue<void>>(ReviewFormNotifier.new);

/// ViewModel cua o "viet binh luan": kiem tra du lieu roi gui len Firestore.
/// state: AsyncData = ranh, AsyncLoading = dang gui, AsyncError = co loi de hien thi.
class ReviewFormNotifier extends Notifier<AsyncValue<void>> {
  static const maxLength = 500;

  @override
  AsyncValue<void> build() => const AsyncData(null);

  /// Tra ve true neu gui thanh cong. [existing] la review cu cua chinh nguoi dung (khi sua).
  Future<bool> submit({
    required Movie movie,
    required int rating,
    required String text,
    Review? existing,
  }) async {
    final user = ref.read(authStateProvider).valueOrNull;
    final body = text.trim();
    if (user == null) return _fail('Hãy đăng nhập Google để bình luận.');
    if (rating < 1 || rating > 5) return _fail('Hãy chọn số sao từ 1 đến 5.');
    if (body.isEmpty) return _fail('Hãy nhập nội dung bình luận.');
    if (body.length > maxLength) return _fail('Bình luận tối đa $maxLength ký tự.');

    state = const AsyncLoading();
    try {
      final now = DateTime.now().millisecondsSinceEpoch;
      await ref.read(reviewRepositoryProvider).save(Review(
            movieId: movie.id,
            uid: user.uid,
            userName: user.name ?? user.email ?? 'Người dùng',
            userPhoto: user.photoUrl,
            rating: rating,
            text: body,
            createdAt: existing?.createdAt ?? now,
            updatedAt: now,
          ));

      // Ket hop voi diem ca nhan: phim dang trong watchlist thi cap nhat sao luon.
      final watchlist = await ref.read(watchlistProvider.future);
      if (watchlist.any((e) => e.movie.id == movie.id)) {
        await ref.read(watchlistProvider.notifier).setRating(movie.id, rating.toDouble());
      }
      state = const AsyncData(null);
      return true;
    } catch (e, st) {
      state = AsyncError(e, st);
      return false;
    }
  }

  Future<bool> delete(int movieId) async {
    final user = ref.read(authStateProvider).valueOrNull;
    if (user == null) return _fail('Hãy đăng nhập Google.');
    state = const AsyncLoading();
    try {
      await ref.read(reviewRepositoryProvider).delete(movieId, user.uid);
      state = const AsyncData(null);
      return true;
    } catch (e, st) {
      state = AsyncError(e, st);
      return false;
    }
  }

  bool _fail(String message) {
    state = AsyncError(StateError(message), StackTrace.current);
    return false;
  }
}
