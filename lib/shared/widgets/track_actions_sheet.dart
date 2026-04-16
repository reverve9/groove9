import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../shared/models/track.dart';
import '../../features/playlist/playlist_provider.dart';

void showTrackActionsSheet(
    BuildContext context, WidgetRef ref, PlexTrack track) {
  showModalBottomSheet(
    context: context,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
    ),
    builder: (ctx) => _TrackActionsSheet(track: track),
  );
}

class _TrackActionsSheet extends ConsumerWidget {
  final PlexTrack track;

  const _TrackActionsSheet({required this.track});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 헤더
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        track.title,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${track.artistName} · ${track.albumTitle}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          // 플레이리스트에 추가
          ListTile(
            leading: const Icon(Icons.playlist_add, color: AppColors.textPrimary),
            title: const Text(
              '플레이리스트에 추가',
              style: TextStyle(fontSize: 14, color: AppColors.textPrimary),
            ),
            onTap: () {
              Navigator.pop(context);
              _showPlaylistPicker(context, ref);
            },
          ),
        ],
      ),
    );
  }

  void _showPlaylistPicker(BuildContext context, WidgetRef ref) {
    final playlistsAsync = ref.read(playlistsProvider);

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    '플레이리스트 선택',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  // 새 플레이리스트 만들기
                  GestureDetector(
                    onTap: () {
                      Navigator.pop(ctx);
                      _showCreateAndAdd(context, ref);
                    },
                    child: const Text(
                      '+ 새로 만들기',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.primary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            playlistsAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(AppSpacing.xl),
                child: CircularProgressIndicator(),
              ),
              error: (_, _) => const Padding(
                padding: EdgeInsets.all(AppSpacing.xl),
                child: Text('오류가 발생했습니다'),
              ),
              data: (playlists) {
                if (playlists.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.all(AppSpacing.xl),
                    child: Text(
                      '플레이리스트가 없습니다',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  );
                }
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: playlists.map((pl) {
                    return ListTile(
                      leading: const Icon(Icons.queue_music, color: AppColors.primary),
                      title: Text(
                        pl.name,
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      subtitle: Text(
                        '${pl.trackCount}곡',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      onTap: () async {
                        await ref
                            .read(playlistServiceProvider)
                            .addTrackToPlaylist(pl.id, track);
                        ref.invalidate(playlistsProvider);
                        ref.invalidate(playlistTracksProvider(pl.id));
                        if (ctx.mounted) {
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('${pl.name}에 추가됨'),
                              duration: const Duration(seconds: 2),
                            ),
                          );
                        }
                      },
                    );
                  }).toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showCreateAndAdd(BuildContext context, WidgetRef ref) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('새 플레이리스트'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(
            hintText: '플레이리스트 이름',
            hintStyle: const TextStyle(color: AppColors.textSecondary),
            filled: true,
            fillColor: AppColors.surfaceAlt,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppRadius.sm),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('취소'),
          ),
          FilledButton(
            onPressed: () async {
              final name = controller.text.trim();
              if (name.isEmpty) return;
              final pl = await ref
                  .read(playlistServiceProvider)
                  .createPlaylist(name);
              await ref
                  .read(playlistServiceProvider)
                  .addTrackToPlaylist(pl.id, track);
              ref.invalidate(playlistsProvider);
              if (ctx.mounted) {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('$name에 추가됨'),
                    duration: const Duration(seconds: 2),
                  ),
                );
              }
            },
            child: const Text('만들고 추가'),
          ),
        ],
      ),
    );
  }
}
