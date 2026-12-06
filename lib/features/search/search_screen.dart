import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/error_text.dart';
import '../../widgets/movie_widgets.dart';
import '../../widgets/state_views.dart';
import 'search_controller.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});
  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _controller = TextEditingController();
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String v) {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400),
        () => ref.read(searchProvider.notifier).search(v));
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(searchProvider);
    final empty = _controller.text.trim().isEmpty;
    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _controller,
          onChanged: _onChanged,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: 'Tìm phim...',
            border: InputBorder.none,
            suffixIcon: empty
                ? null
                : IconButton(
                    tooltip: 'Xoá',
                    icon: const Icon(Icons.clear),
                    onPressed: () {
                      _controller.clear();
                      _onChanged('');
                    }),
          ),
        ),
      ),
      body: state.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(
          message: describeError(e),
          onRetry: () => ref.read(searchProvider.notifier).search(_controller.text),
        ),
        data: (movies) {
          if (movies.isEmpty) {
            return EmptyView(
              icon: Icons.search,
              title: empty ? 'Nhập tên phim để tìm kiếm' : 'Không tìm thấy phim phù hợp',
            );
          }
          return ListView.builder(
            itemCount: movies.length,
            itemBuilder: (_, i) {
              final m = movies[i];
              return ListTile(
                leading: SizedBox(width: 44, child: PosterImage(url: m.posterUrl)),
                title: Text(m.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: Text('${m.year} · ★ ${m.voteAverage.toStringAsFixed(1)}'),
                onTap: () => context.push('/movie/${m.id}'),
              );
            },
          );
        },
      ),
    );
  }
}
