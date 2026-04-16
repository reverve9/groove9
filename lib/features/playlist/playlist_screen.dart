import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../shared/models/track.dart';
import '../../shared/services/plex_provider.dart';
import '../../shared/widgets/equalizer_icon.dart';
import '../../shared/widgets/groove_artwork.dart';
import '../player/player_provider.dart';
import 'playlist_provider.dart';

class PlaylistScreen extends ConsumerWidget {
  final String playlistId;
  final String playlistName;

  const PlaylistScreen({
    super.key,
    required this.playlistId,
    required this.playlistName,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tracksAsync = ref.watch(playlistTracksProvider(playlistId));
    final currentTrackAsync = ref.watch(currentTrackProvider);
    final currentTrack = currentTrackAsync.valueOrNull;
    final playerStateAsync = ref.watch(playerStateProvider);
    final isPlaying = playerStateAsync.valueOrNull?.playing ?? false;
    final positionAsync = ref.watch(positionProvider);
    final durationAsync = ref.watch(durationProvider);
    final position = positionAsync.valueOrNull ?? Duration.zero;
    final duration = durationAsync.valueOrNull ?? Duration.zero;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
        title: Text(playlistName),
      ),
      body: tracksAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Text('오류가 발생했습니다\n$error', textAlign: TextAlign.center),
        ),
        data: (tracks) {
          if (tracks.isEmpty) {
            return const Center(
              child: Text(
                '트랙이 없습니다',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            );
          }

          return ListView.builder(
            itemCount: tracks.length,
            itemBuilder: (context, index) {
              final track = tracks[index];
              final isCurrent = currentTrack?.ratingKey == track.ratingKey;
              final plexService = ref.read(plexServiceProvider);
              final artworkUrl = track.thumb != null
                  ? plexService.getArtworkUrl(track.thumb!)
                  : null;

              return ListTile(
                leading: SizedBox(
                  width: 44,
                  height: 44,
                  child: isCurrent && isPlaying
                      ? Center(child: EqualizerIcon(size: 20))
                      : GrooveArtwork(
                          imageUrl: artworkUrl,
                          width: 44,
                          height: 44,
                          borderRadius: AppRadius.sm,
                          placeholderIconSize: 20,
                        ),
                ),
                title: Text(
                  track.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    color: isCurrent
                        ? AppColors.primary
                        : AppColors.textPrimary,
                    fontWeight:
                        isCurrent ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
                subtitle: Text(
                  '${track.trackArtist} · ${track.albumTitle}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                trailing: Text(
                  isCurrent && isPlaying
                      ? '-${_formatRemaining(duration - position)}'
                      : track.durationFormatted,
                  style: TextStyle(
                    fontSize: 12,
                    color: isCurrent
                        ? AppColors.primary
                        : AppColors.textSecondary,
                  ),
                ),
                onTap: () {
                  ref
                      .read(audioServiceProvider)
                      .playTrack(track, queue: tracks);
                },
                onLongPress: () => _showPlaylistTrackActions(
                    context, ref, track),
              );
            },
          );
        },
      ),
    );
  }

  void _showPlaylistTrackActions(
      BuildContext context, WidgetRef ref, PlexTrack track) {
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
              child: Text(
                track.title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.remove_circle_outline,
                  color: Colors.red),
              title: const Text(
                '플레이리스트에서 삭제',
                style: TextStyle(fontSize: 14, color: Colors.red),
              ),
              onTap: () async {
                await ref
                    .read(playlistServiceProvider)
                    .removeTrackFromPlaylist(playlistId, track.ratingKey);
                ref.invalidate(playlistTracksProvider(playlistId));
                ref.invalidate(playlistsProvider);
                if (ctx.mounted) Navigator.pop(ctx);
              },
            ),
          ],
        ),
      ),
    );
  }

  String _formatRemaining(Duration d) {
    if (d.isNegative) return '0:00';
    final minutes = d.inMinutes;
    final seconds = d.inSeconds % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }
}
