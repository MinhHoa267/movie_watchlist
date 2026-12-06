import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/config.dart';
import '../../core/error_text.dart';
import '../../core/providers.dart';
import '../../data/models/movie.dart';
import '../../widgets/movie_widgets.dart';
import '../../widgets/state_views.dart';
import '../mymovies/custom_movie_controller.dart';
import '../watchlist/watchlist_controller.dart';
import 'local_trailer_player.dart';
import 'reviews_section.dart';
import 'trailer_player.dart';

enum _MovieMenu { edit, delete }

class DetailScreen extends ConsumerWidget {
  const DetailScreen({super.key, required this.movieId});
  final int movieId;

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref, Movie movie) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Xoá "${movie.title}"?'),
        content: const Text('Phim sẽ bị xoá khỏi danh sách của bạn và cả watchlist.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Huỷ')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Xoá')),
        ],
      ),
    );
    if (yes != true || !context.mounted) return;
    // Lay san cac doi tuong can dung truoc khi roi man hinh.
    final notifier = ref.read(customMoviesProvider.notifier);
    final messenger = ScaffoldMessenger.of(context);
    context.pop();
    await notifier.delete(movie.id);
    messenger.showSnackBar(SnackBar(content: Text('Đã xoá "${movie.title}"')));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(movieDetailProvider(movieId));
    final movie = async.valueOrNull;

    return Scaffold(
      appBar: AppBar(
        actions: [
          // Chi phim tu them moi duoc sua/xoa (phim TMDB la du lieu doc-chi).
          if (movie != null && movie.isCustom)
            PopupMenuButton<_MovieMenu>(
              tooltip: 'Tuỳ chọn',
              onSelected: (a) {
                if (a == _MovieMenu.edit) context.push('/mymovies/edit/${movie.id}');
                if (a == _MovieMenu.delete) _confirmDelete(context, ref, movie);
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: _MovieMenu.edit, child: Text('Sửa phim')),
                PopupMenuItem(value: _MovieMenu.delete, child: Text('Xoá phim')),
              ],
            ),
        ],
      ),
      body: async.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(
          message: describeError(e),
          onRetry: () => ref.invalidate(movieDetailProvider(movieId)),
        ),
        data: (m) => _DetailBody(movie: m),
      ),
    );
  }
}

class _DetailBody extends ConsumerWidget {
  const _DetailBody({required this.movie});
  final Movie movie;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final WatchItem? item = ref
        .watch(watchlistProvider)
        .valueOrNull
        ?.where((e) => e.movie.id == movie.id)
        .firstOrNull;
    final notifier = ref.read(watchlistProvider.notifier);

    return ListView(children: [
      AspectRatio(
        aspectRatio: 16 / 9,
        child: PosterImage(url: movie.backdropUrl ?? movie.posterUrl),
      ),
      Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(movie.title, style: theme.textTheme.headlineSmall),
          const SizedBox(height: 8),
          Wrap(spacing: 12, crossAxisAlignment: WrapCrossAlignment.center, children: [
            if (movie.isCustom) const Chip(label: Text('Phim của tôi')),
            Text(movie.year),
            if (movie.runtime != null) Text('${movie.runtime} phút'),
            if (movie.voteAverage > 0)
              Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.star, size: 18, color: Colors.amber),
                Text(' ${movie.voteAverage.toStringAsFixed(1)}'),
              ]),
          ]),
          if (movie.genres.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(spacing: 8, children: [
              for (final g in movie.genres) Chip(label: Text(g)),
            ]),
          ],
          const SizedBox(height: 12),
          Text(movie.overview.isEmpty ? 'Chưa có mô tả.' : movie.overview),

          // ----- Trailer -----
          const SizedBox(height: 20),
          Text('Trailer (${AppConfig.trailerPreviewSeconds} giây đầu)',
              style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          _TrailerSection(movieId: movie.id),

          // ----- Watchlist -----
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: item == null
                ? FilledButton.icon(
                    onPressed: () => notifier.toggle(movie),
                    icon: const Icon(Icons.bookmark_add_outlined),
                    label: const Text('Thêm vào watchlist'))
                : OutlinedButton.icon(
                    onPressed: () => notifier.toggle(movie),
                    icon: const Icon(Icons.bookmark_remove),
                    label: const Text('Xoá khỏi watchlist')),
          ),
          if (item != null) ...[
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Đã xem'),
              value: item.watched,
              onChanged: (_) => notifier.toggleWatched(movie.id),
            ),
          ],

          // ----- Binh luan + sao -----
          const SizedBox(height: 24),
          const Divider(),
          const SizedBox(height: 12),
          ReviewsSection(movie: movie),
        ]),
      ),
    ]);
  }
}

/// Tai ma trailer roi hien player; xu ly du 3 truong hop: dang tai / loi / khong co trailer.
class _TrailerSection extends ConsumerWidget {
  const _TrailerSection({required this.movieId});
  final int movieId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(trailerKeyProvider(movieId));
    return async.when(
      loading: () => const AspectRatio(aspectRatio: 16 / 9, child: LoadingView()),
      error: (e, _) => _TrailerMessage(
        icon: Icons.cloud_off,
        text: 'Không tải được trailer.\n${describeError(e)}',
        onRetry: () => ref.invalidate(trailerKeyProvider(movieId)),
      ),
      data: (key) {
        if (key == null) {
          return const _TrailerMessage(
            icon: Icons.videocam_off_outlined,
            text: 'Chưa có trailer cho phim này',
          );
        }
        // Video nam trong app (assets/...) -> phat offline; con lai la ma YouTube.
        // ValueKey: doi phim thi tao lai player.
        if (key.startsWith('assets/')) {
          return LocalTrailerPlayer(key: ValueKey(key), asset: key);
        }
        return TrailerPlayer(key: ValueKey(key), videoId: key);
      },
    );
  }
}

/// Khung thong bao gon cho khu trailer. Tu co gian theo noi dung nen khong bi tran.
class _TrailerMessage extends StatelessWidget {
  const _TrailerMessage({required this.icon, required this.text, this.onRetry});
  final IconData icon;
  final String text;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 36, color: scheme.outline),
        const SizedBox(height: 8),
        Text(text, textAlign: TextAlign.center),
        if (onRetry != null) ...[
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('Thử lại'),
          ),
        ],
      ]),
    );
  }
}
