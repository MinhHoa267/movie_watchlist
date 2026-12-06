import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/error_text.dart';
import '../../data/models/movie.dart';
import '../../widgets/movie_widgets.dart';
import '../../widgets/state_views.dart';
import 'custom_movie_controller.dart';

enum _Action { edit, delete }

/// Man "Phim cua toi": danh sach phim tu them, co them / sua / xoa.
class MyMoviesScreen extends ConsumerWidget {
  const MyMoviesScreen({super.key});

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref, Movie m) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Xoá "${m.title}"?'),
        content: const Text('Phim cũng sẽ bị gỡ khỏi watchlist của bạn.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Huỷ')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Xoá')),
        ],
      ),
    );
    if (yes != true) return;
    await ref.read(customMoviesProvider.notifier).delete(m.id);
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Đã xoá "${m.title}"')));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(customMoviesProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Phim của tôi')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/mymovies/new'),
        icon: const Icon(Icons.add),
        label: const Text('Thêm phim'),
      ),
      body: state.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(
          message: describeError(e),
          onRetry: () => ref.invalidate(customMoviesProvider),
        ),
        data: (movies) {
          if (movies.isEmpty) {
            return const EmptyView(
              icon: Icons.video_library_outlined,
              title: 'Bạn chưa thêm phim nào',
              subtitle: 'Bấm "Thêm phim" để tự tạo phim kèm poster và trailer YouTube.',
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.only(bottom: 88),
            itemCount: movies.length,
            itemBuilder: (_, i) {
              final m = movies[i];
              return ListTile(
                leading: SizedBox(width: 44, child: PosterImage(url: m.posterUrl)),
                title: Text(m.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: Text(
                  [m.year, if (m.genres.isNotEmpty) m.genres.join(', ')].join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: PopupMenuButton<_Action>(
                  tooltip: 'Tuỳ chọn cho ${m.title}',
                  onSelected: (a) {
                    if (a == _Action.edit) context.push('/mymovies/edit/${m.id}');
                    if (a == _Action.delete) _confirmDelete(context, ref, m);
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: _Action.edit, child: Text('Sửa')),
                    PopupMenuItem(value: _Action.delete, child: Text('Xoá')),
                  ],
                ),
                onTap: () => context.push('/movie/${m.id}'),
              );
            },
          );
        },
      ),
    );
  }
}
