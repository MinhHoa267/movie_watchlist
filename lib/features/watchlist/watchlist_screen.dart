import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/error_text.dart';
import '../../data/models/movie.dart';
import '../../widgets/movie_widgets.dart';
import '../../widgets/state_views.dart';
import 'watchlist_controller.dart';

enum WatchFilter { all, todo, done }

class WatchlistScreen extends ConsumerStatefulWidget {
  const WatchlistScreen({super.key});
  @override
  ConsumerState<WatchlistScreen> createState() => _WatchlistScreenState();
}

class _WatchlistScreenState extends ConsumerState<WatchlistScreen> {
  WatchFilter _filter = WatchFilter.all;

  List<WatchItem> _apply(List<WatchItem> items) => switch (_filter) {
        WatchFilter.all => items,
        WatchFilter.todo => items.where((e) => !e.watched).toList(),
        WatchFilter.done => items.where((e) => e.watched).toList(),
      };

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(watchlistProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Watchlist')),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: SegmentedButton<WatchFilter>(
            segments: const [
              ButtonSegment(value: WatchFilter.all, label: Text('Tất cả')),
              ButtonSegment(value: WatchFilter.todo, label: Text('Chưa xem')),
              ButtonSegment(value: WatchFilter.done, label: Text('Đã xem')),
            ],
            selected: {_filter},
            onSelectionChanged: (s) => setState(() => _filter = s.first),
          ),
        ),
        Expanded(
          child: state.when(
            loading: () => const LoadingView(),
            error: (e, _) => ErrorView(
              message: describeError(e),
              onRetry: () => ref.invalidate(watchlistProvider),
            ),
            data: (all) {
              final items = _apply(all);
              if (items.isEmpty) {
                return EmptyView(
                  icon: Icons.bookmark_border,
                  title: all.isEmpty ? 'Watchlist đang trống' : 'Không có phim ở mục này',
                  subtitle: all.isEmpty ? 'Hãy thêm phim từ màn hình Khám phá.' : null,
                );
              }
              return ListView.builder(
                itemCount: items.length,
                itemBuilder: (_, i) => _WatchTile(item: items[i]),
              );
            },
          ),
        ),
      ]),
    );
  }
}

class _WatchTile extends ConsumerWidget {
  const _WatchTile({required this.item});
  final WatchItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final m = item.movie;
    return Dismissible(
      key: ValueKey(m.id),
      direction: DismissDirection.endToStart,
      background: Container(
        color: Theme.of(context).colorScheme.errorContainer,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: const Icon(Icons.delete),
      ),
      onDismissed: (_) {
        ref.read(watchlistProvider.notifier).remove(m.id);
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(SnackBar(
            content: Text('Đã xoá "${m.title}"'),
            action: SnackBarAction(
                label: 'Hoàn tác',
                onPressed: () => ref.read(watchlistProvider.notifier).restore(item)),
          ));
      },
      child: ListTile(
        leading: SizedBox(width: 44, child: PosterImage(url: m.posterUrl)),
        title: Text(m.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Row(children: [
          Text(m.year),
          const SizedBox(width: 8),
          if (item.myRating > 0) StarRating(value: item.myRating, size: 14),
        ]),
        trailing: IconButton(
          tooltip: item.watched ? 'Đánh dấu chưa xem' : 'Đánh dấu đã xem',
          icon: Icon(item.watched ? Icons.check_circle : Icons.check_circle_outline),
          onPressed: () => ref.read(watchlistProvider.notifier).toggleWatched(m.id),
        ),
        onTap: () => context.push('/movie/${m.id}'),
      ),
    );
  }
}
