class AppConfig {
  /// Truyen qua: flutter run --dart-define=TMDB_API_KEY=xxxx
  static const tmdbApiKey = String.fromEnvironment('TMDB_API_KEY');
  static const tmdbBaseUrl = 'https://api.themoviedb.org/3';
  static const imageBase = 'https://image.tmdb.org/t/p/';

  /// Mac dinh app dung du lieu, anh va trailer nam san trong app (assets/), KHONG can mang.
  /// Muon dung TMDB that: --dart-define=USE_TMDB=true --dart-define=TMDB_API_KEY=...
  static const useTmdb = bool.fromEnvironment('USE_TMDB', defaultValue: false);

  /// Trailer chi phat doan dau dai bao nhieu giay (xem trailer_player.dart).
  static const trailerPreviewSeconds = 30;
}
