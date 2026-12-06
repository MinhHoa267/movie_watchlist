import 'package:cloud_firestore/cloud_firestore.dart';
import '../local/app_database.dart';
import '../models/movie.dart';

/// CRUD phim do nguoi dung tu them. Local-first (SQLite) + dong bo Firestore
/// o users/{uid}/custom_movies/{id} khi da dang nhap.
class CustomMovieRepository {
  CustomMovieRepository(this._db, this._firestore);
  final AppDatabase _db;
  final FirebaseFirestore? _firestore;

  DocumentReference<Map<String, dynamic>>? _userDoc(String? uid) {
    if (uid == null || _firestore == null) return null;
    return _firestore.collection('users').doc(uid);
  }

  CollectionReference<Map<String, dynamic>>? _customCol(String? uid) =>
      _userDoc(uid)?.collection('custom_movies');

  CollectionReference<Map<String, dynamic>>? _watchCol(String? uid) =>
      _userDoc(uid)?.collection('watchlist');

  Future<List<Movie>> getAll() async =>
      (await _db.getCustomMovies()).map((e) => e.movie).toList();

  /// Them moi hoac cap nhat (id da duoc dat truoc khi goi).
  Future<void> save(Movie movie, String? uid) async {
    final entry = CustomEntry(movie, DateTime.now().millisecondsSinceEpoch);
    await _db.upsertCustom(entry);
    await _db.updateWatchMovie(movie); // cap nhat ban sao trong watchlist (neu co)

    _customCol(uid)
        ?.doc('${movie.id}')
        .set({'movie': movie.toJson(), 'updatedAt': entry.updatedAt}).catchError((_) {});
    // update() chi thanh cong khi tai lieu watchlist da ton tai -> loi thi bo qua.
    _watchCol(uid)
        ?.doc('${movie.id}')
        .update({'movie': movie.toJson()}).catchError((_) {});
  }

  /// Xoa phim va cac thu lien quan (watchlist) o ca may lan Firestore.
  Future<void> delete(int id, String? uid) async {
    await _db.deleteCustom(id);
    await _db.deleteWatch(id);
    _customCol(uid)?.doc('$id').delete().catchError((_) {});
    _watchCol(uid)?.doc('$id').delete().catchError((_) {});
  }

  /// Gop theo thoi diem sua: ban nao moi hon thang. Chi co o mot phia thi chep sang phia kia.
  Future<void> syncWithRemote(String uid) async {
    final col = _customCol(uid);
    if (col == null) return;
    try {
      final snap = await col.get().timeout(const Duration(seconds: 8));
      final remote = <int, CustomEntry>{};
      for (final d in snap.docs) {
        final data = d.data();
        remote[int.parse(d.id)] = CustomEntry(
          Movie.fromJson(Map<String, dynamic>.from(data['movie'] as Map)),
          (data['updatedAt'] as num?)?.toInt() ?? 0,
        );
      }
      final local = {for (final e in await _db.getCustomMovies()) e.movie.id: e};

      for (final e in remote.entries) {
        final l = local[e.key];
        if (l == null || e.value.updatedAt > l.updatedAt) {
          await _db.upsertCustom(e.value);
        }
      }
      for (final e in local.entries) {
        final r = remote[e.key];
        if (r == null || e.value.updatedAt > r.updatedAt) {
          col.doc('${e.key}').set({
            'movie': e.value.movie.toJson(),
            'updatedAt': e.value.updatedAt,
          }).catchError((_) {});
        }
      }
    } catch (_) {
      // Offline: giu du lieu tren may.
    }
  }
}
