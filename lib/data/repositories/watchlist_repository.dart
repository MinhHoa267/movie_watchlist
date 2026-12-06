import 'package:cloud_firestore/cloud_firestore.dart';
import '../local/app_database.dart';
import '../models/movie.dart';

/// Local-first: SQLite la nguon hien thi (chay duoc offline).
/// Neu da dang nhap thi dong bo len Firestore (best-effort).
class WatchlistRepository {
  WatchlistRepository(this._db, this._firestore);
  final AppDatabase _db;
  final FirebaseFirestore? _firestore;

  CollectionReference<Map<String, dynamic>>? _col(String? uid) {
    if (uid == null || _firestore == null) return null;
    return _firestore.collection('users').doc(uid).collection('watchlist');
  }

  Future<List<WatchItem>> getAll() => _db.getWatchlist();

  Future<void> upsert(WatchItem item, String? uid) async {
    await _db.upsertWatch(item);
    // Khong await: Firestore offline se tu dong gui lai khi co mang.
    _col(uid)?.doc('${item.movie.id}').set(item.toJson()).catchError((_) {});
  }

  Future<void> remove(int movieId, String? uid) async {
    await _db.deleteWatch(movieId);
    _col(uid)?.doc('$movieId').delete().catchError((_) {});
  }

  /// Gop du lieu: ban ghi chi co o mot phia se duoc chep sang phia con lai.
  Future<void> syncWithRemote(String uid) async {
    final col = _col(uid);
    if (col == null) return;
    try {
      final snap = await col.get().timeout(const Duration(seconds: 8));
      final remote = {
        for (final d in snap.docs) int.parse(d.id): WatchItem.fromJson(d.data()),
      };
      final local = {for (final i in await _db.getWatchlist()) i.movie.id: i};
      for (final e in remote.entries) {
        if (!local.containsKey(e.key)) await _db.upsertWatch(e.value);
      }
      for (final e in local.entries) {
        if (!remote.containsKey(e.key)) {
          col.doc('${e.key}').set(e.value.toJson()).catchError((_) {});
        }
      }
    } catch (_) {
      // Offline hoac loi mang: giu du lieu cuc bo.
    }
  }
}
