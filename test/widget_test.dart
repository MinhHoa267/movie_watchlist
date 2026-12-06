import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movie_watchlist/core/providers.dart';
import 'package:movie_watchlist/data/models/movie.dart';
import 'package:movie_watchlist/data/repositories/auth_repository.dart';
import 'package:movie_watchlist/features/auth/login_screen.dart';
import 'package:movie_watchlist/features/detail/reviews_section.dart';
import 'package:movie_watchlist/widgets/movie_widgets.dart';

import 'helpers/fakes.dart';

void main() {
  testWidgets('LoginScreen: hiện 2 lựa chọn và nút khách bật guestProvider',
      (tester) async {
    await tester.pumpWidget(
        const ProviderScope(child: MaterialApp(home: LoginScreen())));

    expect(find.text('Đăng nhập với Google'), findsOneWidget);
    expect(find.text('Dùng thử không cần đăng nhập'), findsOneWidget);

    await tester.tap(find.text('Dùng thử không cần đăng nhập'));
    await tester.pump();

    final container = ProviderScope.containerOf(tester.element(find.byType(LoginScreen)));
    expect(container.read(guestProvider), isTrue);
  });

  testWidgets('MovieCard: hiện tên, điểm và gọi onTap', (tester) async {
    var tapped = false;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SizedBox(
          width: 180,
          height: 320,
          child: MovieCard(
            movie: const Movie(id: 1, title: 'Dune', voteAverage: 8.2, releaseDate: '2021-10-01'),
            onTap: () => tapped = true,
          ),
        ),
      ),
    ));

    expect(find.text('Dune'), findsOneWidget);
    expect(find.text('8.2'), findsOneWidget);

    await tester.tap(find.byType(MovieCard));
    expect(tapped, isTrue);
  });

  Widget reviewsApp({AppUser? user, FakeReviewRepo? repo}) => ProviderScope(
        overrides: [
          authStateProvider.overrideWith((ref) => Stream<AppUser?>.value(user)),
          reviewRepositoryProvider.overrideWithValue(repo ?? FakeReviewRepo()),
          watchlistRepositoryProvider.overrideWithValue(FakeWatchlistRepo()),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              padding: EdgeInsets.all(16),
              child: ReviewsSection(movie: Movie(id: 7, title: 'Interstellar')),
            ),
          ),
        ),
      );

  testWidgets('ReviewsSection: khách thấy lời nhắc đăng nhập, không có ô nhập', (tester) async {
    await tester.pumpWidget(reviewsApp());
    await tester.pump();
    await tester.pump();

    expect(find.text('Đăng nhập Google để bình luận và chấm sao cho phim này.'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(find.text('Chưa có bình luận nào. Hãy là người đầu tiên!'), findsOneWidget);
  });

  testWidgets('ReviewsSection: đã đăng nhập bấm Gửi khi chưa chọn sao thì báo lỗi',
      (tester) async {
    await tester.pumpWidget(reviewsApp(user: const AppUser(uid: 'u1', name: 'Hòa')));
    await tester.pump();
    await tester.pump();

    expect(find.text('Viết bình luận'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Phim rất hay');
    await tester.tap(find.text('Gửi'));
    await tester.pump();

    expect(find.text('Hãy chọn số sao từ 1 đến 5.'), findsOneWidget);
  });
}
