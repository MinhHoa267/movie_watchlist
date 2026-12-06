import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/error_text.dart';
import '../../core/providers.dart';
import '../watchlist/watchlist_controller.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).valueOrNull;
    final items = ref.watch(watchlistProvider).valueOrNull ?? const [];
    final watched = items.where((e) => e.watched).length;

    return Scaffold(
      appBar: AppBar(title: const Text('Tài khoản')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Center(
          child: CircleAvatar(
            radius: 44,
            backgroundImage: user?.photoUrl != null ? NetworkImage(user!.photoUrl!) : null,
            child: user?.photoUrl == null ? const Icon(Icons.person, size: 44) : null,
          ),
        ),
        const SizedBox(height: 12),
        Center(
            child: Text(user?.name ?? 'Khách',
                style: Theme.of(context).textTheme.titleLarge)),
        if (user?.email != null) Center(child: Text(user!.email!)),
        const SizedBox(height: 24),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
              _Stat(label: 'Trong list', value: '${items.length}'),
              _Stat(label: 'Đã xem', value: '$watched'),
            ]),
          ),
        ),
        const SizedBox(height: 16),
        if (user == null) ...[
          const Text('Bạn đang ở chế độ khách: dữ liệu chỉ lưu trên máy này.'),
          const SizedBox(height: 12),
          FilledButton.icon(
            icon: const Icon(Icons.login),
            label: const Text('Đăng nhập Google để đồng bộ'),
            onPressed: () async {
              try {
                await ref.read(authRepositoryProvider).signInWithGoogle();
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context)
                      .showSnackBar(SnackBar(content: Text(describeError(e))));
                }
              }
            },
          ),
        ] else
          OutlinedButton.icon(
            icon: const Icon(Icons.logout),
            label: const Text('Đăng xuất'),
            onPressed: () async {
              await ref.read(authRepositoryProvider).signOut();
              ref.read(guestProvider.notifier).state = false;
            },
          ),
        if (user == null)
          TextButton(
            onPressed: () => ref.read(guestProvider.notifier).state = false,
            child: const Text('Thoát chế độ khách'),
          ),
      ]),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Semantics(
        label: '$label: $value',
        child: Column(children: [
          Text(value, style: Theme.of(context).textTheme.headlineSmall),
          Text(label),
        ]),
      );
}
