import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/error_text.dart';
import '../../core/providers.dart';
import '../../widgets/movie_widgets.dart';
import '../../widgets/state_views.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  static const tabs = [
    ('popular', 'Phổ biến'),
    ('upcoming', 'Sắp chiếu'),
    ('now_playing', 'Đang chiếu'),
  ];

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: tabs.length,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Khám phá phim'),
          bottom: TabBar(tabs: [for (final t in tabs) Tab(text: t.$2)]),
        ),
        body: TabBarView(children: [for (final t in tabs) MovieGrid(category: t.$1)]),
      ),
    );
  }
}

class MovieGrid extends ConsumerWidget {
  const MovieGrid({super.key, required this.category});
  final String category;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(moviesProvider(category));
    return async.when(
      loading: () => const LoadingView(),
      error: (e, _) => ErrorView(
        message: describeError(e),
        onRetry: () => ref.invalidate(moviesProvider(category)),
      ),
      data: (result) {
        if (result.movies.isEmpty) {
          return const EmptyView(icon: Icons.movie_filter, title: 'Chưa có phim nào');
        }
        return RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(moviesProvider(category));
            await ref.read(moviesProvider(category).future);
          },
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              if (result.fromCache)
                SliverToBoxAdapter(
                  child: MaterialBanner(
                    content: const Text('Đang xem dữ liệu đã lưu (offline).'),
                    leading: const Icon(Icons.offline_bolt),
                    actions: [
                      TextButton(
                          onPressed: () => ref.invalidate(moviesProvider(category)),
                          child: const Text('Tải lại')),
                    ],
                  ),
                ),
              SliverPadding(
                padding: const EdgeInsets.all(12),
                sliver: SliverGrid.builder(
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 190,
                    childAspectRatio: 0.55,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                  ),
                  itemCount: result.movies.length,
                  itemBuilder: (_, i) {
                    final m = result.movies[i];
                    return MovieCard(movie: m, onTap: () => context.push('/movie/${m.id}'));
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
