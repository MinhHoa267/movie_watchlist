import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/local/app_database.dart';
import '../data/models/movie.dart';
import '../data/remote/local_movie_api.dart';
import '../data/remote/tmdb_api.dart';
import '../data/repositories/auth_repository.dart';
import '../data/repositories/custom_movie_repository.dart';
import '../data/repositories/movie_repository.dart';
import '../data/repositories/review_repository.dart';
import '../data/repositories/watchlist_repository.dart';
import '../data/services/notification_service.dart';
import 'config.dart';

/// Duoc override trong main() sau khi thu khoi tao Firebase.
final firebaseReadyProvider = Provider<bool>((_) => false);

/// Firestore that neu Firebase san sang, nguoc lai null (che do khach).
FirebaseFirestore? _firestoreOrNull(Ref ref) =>
    ref.watch(firebaseReadyProvider) ? FirebaseFirestore.instance : null;

final databaseProvider = Provider<AppDatabase>((_) => AppDatabase());
/// Mac dinh: du lieu + anh + trailer nam san trong app. Chi goi TMDB khi bat USE_TMDB=true.
final tmdbApiProvider =
    Provider<TmdbApi>((_) => AppConfig.useTmdb ? TmdbApi.create() : LocalMovieApi());

final movieRepositoryProvider = Provider<MovieRepository>(
    (ref) => MovieRepository(ref.watch(tmdbApiProvider), ref.watch(databaseProvider)));

final watchlistRepositoryProvider = Provider<WatchlistRepository>(
    (ref) => WatchlistRepository(ref.watch(databaseProvider), _firestoreOrNull(ref)));

final customMovieRepositoryProvider = Provider<CustomMovieRepository>(
    (ref) => CustomMovieRepository(ref.watch(databaseProvider), _firestoreOrNull(ref)));

final reviewRepositoryProvider =
    Provider<ReviewRepository>((ref) => ReviewRepository(_firestoreOrNull(ref)));

final authRepositoryProvider = Provider<AuthRepository>((ref) =>
    ref.watch(firebaseReadyProvider) ? FirebaseAuthRepository() : NoopAuthRepository());

final authStateProvider = StreamProvider<AppUser?>(
    (ref) => ref.watch(authRepositoryProvider).authStateChanges());

/// true khi nguoi dung chon "dung thu khong can dang nhap".
final guestProvider = StateProvider<bool>((_) => false);

final notificationServiceProvider =
    Provider<NotificationService>((_) => NotificationService());

/// category: popular | upcoming | now_playing
final moviesProvider = FutureProvider.family<MoviesResult, String>(
    (ref, category) => ref.watch(movieRepositoryProvider).getMovies(category));

final movieDetailProvider = FutureProvider.family<Movie, int>(
    (ref, id) => ref.watch(movieRepositoryProvider).getDetail(id));

/// Ma YouTube cua trailer. Phim tu them (id am) lay tu du lieu cua phim,
/// phim TMDB hoi API /videos. Tra ve null neu khong co trailer.
final trailerKeyProvider = FutureProvider.family<String?, int>((ref, id) async {
  if (id < 0) {
    final movie = await ref.watch(movieDetailProvider(id).future);
    return movie.trailerKey;
  }
  return ref.watch(movieRepositoryProvider).getTrailerKey(id);
});
