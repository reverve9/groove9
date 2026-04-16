import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../shared/services/hidden_items_service.dart';
import '../../shared/services/plex_provider.dart';
import '../auth/auth_provider.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authServiceProvider).currentUser;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
        title: const Text('설정'),
      ),
      body: ListView(
        children: [
          // 계정
          _sectionHeader('계정'),
          ListTile(
            leading: const Icon(Icons.person_outline),
            title: const Text('이메일'),
            subtitle: Text(user?.email ?? '-',
                style: const TextStyle(color: AppColors.textSecondary)),
          ),
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.red),
            title:
                const Text('로그아웃', style: TextStyle(color: Colors.red)),
            onTap: () {
              ref.read(authServiceProvider).signOut();
            },
          ),
          const Divider(),

          // 라이브러리 관리
          _sectionHeader('라이브러리'),
          _HiddenItemsSection(),
          const Divider(),

          // 앱 정보
          _sectionHeader('정보'),
          const ListTile(
            leading: Icon(Icons.info_outline),
            title: Text('Groove9'),
            subtitle: Text('v1.0.0',
                style: TextStyle(color: AppColors.textSecondary)),
          ),
        ],
      ),
    );
  }

  Widget _sectionHeader(String title) {
    return Padding(
      padding:
          const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, AppSpacing.xs),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }
}

class _HiddenItemsSection extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hiddenArtistsAsync = ref.watch(hiddenArtistKeysProvider);
    final hiddenAlbumsAsync = ref.watch(hiddenAlbumKeysProvider);

    final artistCount = hiddenArtistsAsync.valueOrNull?.length ?? 0;
    final albumCount = hiddenAlbumsAsync.valueOrNull?.length ?? 0;
    final total = artistCount + albumCount;

    return ListTile(
      leading: const Icon(Icons.visibility_off_outlined),
      title: const Text('숨긴 항목'),
      subtitle: Text(
        total == 0 ? '숨긴 항목 없음' : '아티스트 $artistCount, 앨범 $albumCount',
        style: const TextStyle(color: AppColors.textSecondary),
      ),
      trailing: total > 0
          ? const Icon(Icons.chevron_right, color: AppColors.textSecondary)
          : null,
      onTap: total > 0
          ? () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => const _HiddenItemsListScreen()),
              )
          : null,
    );
  }
}

class _HiddenItemsListScreen extends ConsumerWidget {
  const _HiddenItemsListScreen();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final service = ref.read(hiddenItemsServiceProvider);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('숨긴 항목'),
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _fetchAllHiddenItems(service),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final items = snapshot.data ?? [];
          if (items.isEmpty) {
            return const Center(
              child: Text('숨긴 항목이 없습니다',
                  style: TextStyle(color: AppColors.textSecondary)),
            );
          }
          return ListView.builder(
            itemCount: items.length,
            itemBuilder: (context, index) {
              final item = items[index];
              final isArtist = item['item_type'] == 'artist';
              return ListTile(
                leading: Icon(
                  isArtist ? Icons.person : Icons.album,
                  color: AppColors.textSecondary,
                ),
                title: Text(item['title'] as String),
                subtitle: Text(
                  isArtist ? '아티스트' : '앨범',
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.textSecondary),
                ),
                trailing: TextButton(
                  onPressed: () async {
                    await _unhide(service, item['id'] as String);
                    ref.invalidate(hiddenArtistKeysProvider);
                    ref.invalidate(hiddenAlbumKeysProvider);
                    if (context.mounted) {
                      Navigator.pop(context);
                    }
                  },
                  child: const Text('복원'),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Future<List<Map<String, dynamic>>> _fetchAllHiddenItems(
      HiddenItemsService service) async {
    return service.getAllHiddenItems();
  }

  Future<void> _unhide(HiddenItemsService service, String id) async {
    return service.unhide(id);
  }
}
