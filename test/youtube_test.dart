import 'package:flutter_test/flutter_test.dart';
import 'package:movie_watchlist/core/youtube.dart';

void main() {
  const id = 'dQw4w9WgXcQ';

  group('parseYoutubeId', () {
    test('nhan ma 11 ky tu truc tiep', () {
      expect(parseYoutubeId(id), id);
      expect(parseYoutubeId('  $id  '), id);
    });

    test('nhan cac dang link pho bien', () {
      expect(parseYoutubeId('https://www.youtube.com/watch?v=$id&t=10s'), id);
      expect(parseYoutubeId('https://youtu.be/$id?si=abc'), id);
      expect(parseYoutubeId('https://www.youtube.com/embed/$id'), id);
      expect(parseYoutubeId('https://www.youtube.com/shorts/$id'), id);
    });

    test('tu choi link khong phai YouTube hoac sai dinh dang', () {
      expect(parseYoutubeId('https://example.com/watch?v=$id'), isNull);
      expect(parseYoutubeId('https://www.youtube.com/watch?v=ngan'), isNull);
      expect(parseYoutubeId('abc'), isNull);
      expect(parseYoutubeId(''), isNull);
    });
  });
}
