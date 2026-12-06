/// Mot binh luan kem danh gia sao. Moi nguoi dung chi co 1 review / 1 phim
/// (id tai lieu Firestore chinh la uid) nen "sua" = ghi de.
class Review {
  const Review({
    required this.movieId,
    required this.uid,
    required this.userName,
    required this.rating,
    required this.text,
    required this.createdAt,
    required this.updatedAt,
    this.userPhoto,
  });

  final int movieId;
  final String uid;
  final String userName;
  final String? userPhoto;
  final int rating; // 1..5
  final String text;
  final int createdAt; // epoch millis
  final int updatedAt;

  Map<String, dynamic> toJson() => {
        'uid': uid,
        'userName': userName,
        'userPhoto': userPhoto,
        'rating': rating,
        'text': text,
        'createdAt': createdAt,
        'updatedAt': updatedAt,
      };

  factory Review.fromJson(int movieId, Map<String, dynamic> j) => Review(
        movieId: movieId,
        uid: j['uid'] as String,
        userName: (j['userName'] ?? 'Người dùng') as String,
        userPhoto: j['userPhoto'] as String?,
        rating: (j['rating'] as num).toInt(),
        text: (j['text'] ?? '') as String,
        createdAt: (j['createdAt'] as num?)?.toInt() ?? 0,
        updatedAt: (j['updatedAt'] as num?)?.toInt() ?? 0,
      );
}
