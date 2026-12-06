import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/review.dart';

/// Binh luan + sao cua moi phim, luu chung cho moi nguoi dung o
/// movies/{movieId}/reviews/{uid}. Firestore bat persistence nen mat mang
/// van doc duoc ban da luu va ghi se duoc xep hang cho gui sau.
class ReviewRepository {
  ReviewRepository(this._firestore);
  final FirebaseFirestore? _firestore;

  CollectionReference<Map<String, dynamic>>? _col(int movieId) =>
      _firestore?.collection('movies').doc('$movieId').collection('reviews');

  /// Dong du lieu thoi gian thuc, moi sua/xoa xuat hien ngay tren man hinh.
  Stream<List<Review>> watch(int movieId) {
    final col = _col(movieId);
    if (col == null) return Stream.value(const []);
    return col
        .orderBy('updatedAt', descending: true)
        .limit(50)
        .snapshots()
        .map((s) => s.docs.map((d) => Review.fromJson(movieId, d.data())).toList());
  }

  Future<void> save(Review review) async {
    final col = _col(review.movieId);
    if (col == null) throw StateError('Firebase chưa được cấu hình.');
    // Mat mang: lenh ghi nam trong hang doi, khong doi server tra loi qua lau.
    await col
        .doc(review.uid)
        .set(review.toJson())
        .timeout(const Duration(seconds: 6), onTimeout: () {});
  }

  Future<void> delete(int movieId, String uid) async {
    final col = _col(movieId);
    if (col == null) throw StateError('Firebase chưa được cấu hình.');
    await col
        .doc(uid)
        .delete()
        .timeout(const Duration(seconds: 6), onTimeout: () {});
  }
}
