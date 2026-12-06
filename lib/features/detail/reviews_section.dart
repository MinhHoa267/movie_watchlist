import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/error_text.dart';
import '../../core/providers.dart';
import '../../data/models/movie.dart';
import '../../data/models/review.dart';
import '../../widgets/movie_widgets.dart';
import 'review_controller.dart';

/// Khu vuc "Binh luan & danh gia" o cuoi man hinh Chi tiet.
class ReviewsSection extends ConsumerStatefulWidget {
  const ReviewsSection({super.key, required this.movie});
  final Movie movie;

  @override
  ConsumerState<ReviewsSection> createState() => _ReviewsSectionState();
}

class _ReviewsSectionState extends ConsumerState<ReviewsSection> {
  final _text = TextEditingController();
  int _rating = 0;
  bool _editing = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _startEdit(Review r) => setState(() {
        _editing = true;
        _rating = r.rating;
        _text.text = r.text;
      });

  void _resetForm() => setState(() {
        _editing = false;
        _rating = 0;
        _text.clear();
      });

  Future<void> _submit(Review? mine) async {
    final ok = await ref.read(reviewFormProvider.notifier).submit(
          movie: widget.movie,
          rating: _rating,
          text: _text.text,
          existing: mine,
        );
    if (ok && mounted) {
      _resetForm();
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Đã lưu bình luận của bạn')));
    }
  }

  Future<void> _confirmDelete() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xoá bình luận?'),
        content: const Text('Bình luận và số sao của bạn cho phim này sẽ bị xoá.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Huỷ')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Xoá')),
        ],
      ),
    );
    if (yes == true) await ref.read(reviewFormProvider.notifier).delete(widget.movie.id);
  }

  Future<void> _signIn() async {
    try {
      await ref.read(authRepositoryProvider).signInWithGoogle();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(describeError(e))));
      }
    }
  }

  String _date(int ms) {
    final d = DateTime.fromMillisecondsSinceEpoch(ms);
    return '${d.day}/${d.month}/${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final user = ref.watch(authStateProvider).valueOrNull;
    final reviewsAsync = ref.watch(reviewsProvider(widget.movie.id));
    final form = ref.watch(reviewFormProvider);

    final reviews = reviewsAsync.valueOrNull ?? const <Review>[];
    final mine = user == null ? null : reviews.where((r) => r.uid == user.uid).firstOrNull;
    final others = reviews.where((r) => r.uid != user?.uid).toList();
    final average = reviews.isEmpty
        ? 0.0
        : reviews.map((r) => r.rating).reduce((a, b) => a + b) / reviews.length;

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(child: Text('Bình luận & đánh giá', style: theme.textTheme.titleLarge)),
        if (reviews.isNotEmpty) ...[
          const Icon(Icons.star, color: Colors.amber, size: 20),
          Text(' ${average.toStringAsFixed(1)} (${reviews.length})',
              style: theme.textTheme.titleSmall),
        ],
      ]),
      const SizedBox(height: 12),

      // ----- Khu viet / xem binh luan cua minh -----
      if (user == null)
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Đăng nhập Google để bình luận và chấm sao cho phim này.'),
              const SizedBox(height: 8),
              FilledButton.tonalIcon(
                  onPressed: _signIn,
                  icon: const Icon(Icons.login),
                  label: const Text('Đăng nhập')),
            ]),
          ),
        )
      else if (mine != null && !_editing)
        Card(
          color: theme.colorScheme.primaryContainer,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Text('Bình luận của bạn', style: theme.textTheme.titleSmall),
                const Spacer(),
                StarsDisplay(value: mine.rating.toDouble()),
              ]),
              const SizedBox(height: 6),
              Text(mine.text),
              const SizedBox(height: 6),
              Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                TextButton.icon(
                    onPressed: form.isLoading ? null : () => _startEdit(mine),
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text('Sửa')),
                TextButton.icon(
                    onPressed: form.isLoading ? null : _confirmDelete,
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Xoá')),
              ]),
            ]),
          ),
        )
      else
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(_editing ? 'Sửa bình luận' : 'Viết bình luận',
                  style: theme.textTheme.titleSmall),
              StarRating(
                  value: _rating.toDouble(),
                  onChanged: (v) => setState(() => _rating = v.round())),
              TextField(
                controller: _text,
                maxLines: 3,
                maxLength: ReviewFormNotifier.maxLength,
                decoration: const InputDecoration(
                    hintText: 'Bạn nghĩ gì về bộ phim này?', border: OutlineInputBorder()),
              ),
              if (form.hasError)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(describeError(form.error!),
                      style: TextStyle(color: theme.colorScheme.error)),
                ),
              Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                if (_editing)
                  TextButton(
                      onPressed: form.isLoading ? null : _resetForm,
                      child: const Text('Huỷ')),
                FilledButton.icon(
                  onPressed: form.isLoading ? null : () => _submit(mine),
                  icon: form.isLoading
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.send),
                  label: Text(_editing ? 'Lưu' : 'Gửi'),
                ),
              ]),
            ]),
          ),
        ),
      const SizedBox(height: 12),

      // ----- Danh sach binh luan cua nguoi khac -----
      reviewsAsync.when(
        loading: () => const Padding(
            padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator())),
        error: (e, _) => Text(describeError(e), style: TextStyle(color: theme.colorScheme.error)),
        data: (_) {
          if (others.isEmpty && mine == null) {
            return const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(child: Text('Chưa có bình luận nào. Hãy là người đầu tiên!')));
          }
          return Column(children: [for (final r in others) _ReviewTile(review: r, date: _date(r.updatedAt))]);
        },
      ),
    ]);
  }
}

class _ReviewTile extends StatelessWidget {
  const _ReviewTile({required this.review, required this.date});
  final Review review;
  final String date;

  @override
  Widget build(BuildContext context) {
    final initial = review.userName.isEmpty ? '?' : review.userName[0].toUpperCase();
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        backgroundImage: review.userPhoto != null ? NetworkImage(review.userPhoto!) : null,
        child: review.userPhoto == null ? Text(initial) : null,
      ),
      title: Row(children: [
        Flexible(child: Text(review.userName, overflow: TextOverflow.ellipsis)),
        const SizedBox(width: 8),
        StarsDisplay(value: review.rating.toDouble(), size: 14),
      ]),
      subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(review.text),
        Text(date, style: Theme.of(context).textTheme.bodySmall),
      ]),
    );
  }
}
