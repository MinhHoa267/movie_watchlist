# 🎬 Movie Watchlist (Flutter) — bản nâng cấp

Duyệt phim từ TMDB, tự thêm/sửa/xoá phim của riêng mình, xem trailer 30 giây,
bình luận kèm chấm sao, watchlist đồng bộ Firestore, dùng được offline.

## Dữ liệu có sẵn trong app (không cần TMDB, không cần mạng)
Mặc định app đọc **phim, ảnh poster, ảnh nền và trailer 30 giây** nằm ngay trong thư mục `assets/`,
nên chạy được khi không có internet và không cần API key.

```
assets/
  data/movies.json      danh sách phim (tên, mô tả, thể loại, mục popular/upcoming/now_playing...)
  posters/p1001.jpg     poster
  backdrops/b1001.jpg   ảnh nền ở màn Chi tiết
  trailers/t1001.mp4    trailer 30 giây (phát bằng gói video_player)
```
Bộ phim mẫu (10 phim hư cấu, ảnh và video do script tạo ra) chỉ để chạy thử. Để dùng phim thật của bạn:
1. Chép ảnh vào `assets/posters/`, `assets/backdrops/` và video `.mp4` (≈30 giây) vào `assets/trailers/`.
2. Thêm một khối vào `assets/data/movies.json`, **id là số dương và không trùng nhau**:
```json
{
  "id": 2001, "title": "Tên phim", "overview": "Mô tả...",
  "posterPath": "assets/posters/ten_file.jpg",
  "backdropPath": "assets/backdrops/ten_file.jpg",
  "releaseDate": "2026-12-25", "voteAverage": 8.0, "runtime": 120,
  "genres": ["Hành động"],
  "trailerKey": "assets/trailers/ten_file.mp4",
  "categories": ["popular", "now_playing"]
}
```
3. **Dừng hẳn rồi chạy lại** (F5). Sửa file trong `assets/` không áp dụng bằng hot reload.

Chỉ dùng ảnh và video bạn có quyền sử dụng. Video trailer không quá dài để app nhẹ (≈100–300 KB cho 30 giây ở 360p).
Muốn quay lại dùng TMDB: chạy với `--dart-define=USE_TMDB=true --dart-define=TMDB_API_KEY=...`.

Phim tự thêm ở tab **Của tôi** vẫn có thể nhập link trailer YouTube (cần mạng). Đăng nhập Google và bình luận
dùng Firebase nên vẫn cần mạng, còn xem phim, poster và trailer thì không.

## Tính năng
| Nhóm | Mô tả |
|---|---|
| Khám phá / Tìm kiếm | 3 tab Popular · Upcoming · Now playing, tìm kiếm có debounce, cache SQLite khi offline |
| **Phim của tôi (CRUD)** | **Thêm / sửa / xoá** phim tự tạo: tên, năm, thời lượng, thể loại, mô tả, link poster, link trailer YouTube. Đồng bộ Firestore khi đăng nhập |
| **Trailer 30 giây** | Màn Chi tiết phát trailer YouTube nhúng trong app, tự dừng ở giây thứ 30 |
| **Bình luận + sao** | Mỗi người 1 bình luận/phim (1–5 sao + nội dung ≤ 500 ký tự), thêm/sửa/xoá, thấy bình luận người khác theo thời gian thực, hiện điểm trung bình |
| Watchlist | Lọc, đánh dấu đã xem, điểm riêng, vuốt xoá + hoàn tác |
| Tài khoản | Đăng nhập Google (Firebase Auth), thống kê |

## Cài đặt khi nâng cấp từ bản cũ
1. Chép đè các thư mục/file trong zip vào dự án (**giữ nguyên** `android/`, `.vscode/`, `lib/firebase_options.dart`).
2. Chạy `flutter pub get` (thêm gói `youtube_player_iframe`).
3. **Cập nhật Firestore Security Rules**: Firebase Console → Firestore → tab Rules → dán nội dung `firestore.rules` → Publish.
   Thiếu bước này thì bình luận và đồng bộ phim tự thêm sẽ báo "Không có quyền truy cập".
4. Dừng app hẳn rồi chạy lại bằng F5 (không dùng hot reload vì đổi gói và database).

Database SQLite tự nâng cấp từ phiên bản 1 lên 2 (thêm bảng `custom_movies`), dữ liệu watchlist cũ được giữ nguyên.

## Cấu trúc mới
```
lib/
  core/youtube.dart                      parse link/ID YouTube
  data/models/review.dart                model bình luận
  data/repositories/custom_movie_repository.dart   CRUD phim tự thêm (SQLite + Firestore)
  data/repositories/review_repository.dart         bình luận (Firestore realtime)
  features/mymovies/                     danh sách, form thêm/sửa, controller
  features/detail/trailer_player.dart    trình phát trailer 30 giây
  features/detail/reviews_section.dart   khu bình luận + sao
  features/detail/review_controller.dart ViewModel bình luận
```

## Dữ liệu lưu ở đâu
| Dữ liệu | Nơi lưu |
|---|---|
| Phim tự thêm | SQLite bảng `custom_movies` + Firestore `users/{uid}/custom_movies/{id}` |
| Bình luận + sao | Firestore `movies/{movieId}/reviews/{uid}` (công khai đọc, chỉ chủ nhân sửa/xoá) |
| Watchlist | SQLite bảng `watchlist` + Firestore `users/{uid}/watchlist/{movieId}` |
| Cache phim TMDB | SQLite `category_cache`, `movie_cache` |

Phim tự thêm có **id âm** (`-<thời điểm tạo>`) để không bao giờ trùng id TMDB.

## Test
```bash
flutter test
```
Gồm: watchlist, tìm kiếm, repository (cache/offline, phim tự thêm), CRUD phim tự thêm, bình luận + sao,
parse link YouTube, và widget test (đăng nhập, thẻ phim, khu bình luận).

## Hạn chế đã biết
- Trailer có sẵn dài đúng 30 giây. Trailer YouTube (phim tự thêm hoặc chế độ TMDB) thường dài hơn nên app **chỉ phát 30 giây đầu**. Đổi số giây ở `AppConfig.trailerPreviewSeconds`.
- Một số video YouTube chặn nhúng nên không phát được trong app.
- Phim TMDB là dữ liệu chỉ-đọc: chỉ phim tự thêm mới sửa/xoá được.
- Xoá phim trên một thiết bị khi đang offline có thể bị đồng bộ kéo lại từ thiết bị khác.
- Bình luận cần đăng nhập Google và cần mạng khi tải lần đầu (đã xem rồi thì đọc được từ cache Firestore).
