import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../shared/services/plex_provider.dart';
import '../../shared/widgets/groove_artwork.dart';
import 'player_provider.dart';

class MiniPlayer extends ConsumerWidget {
  const MiniPlayer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trackAsync = ref.watch(currentTrackProvider);
    final track = trackAsync.valueOrNull;

    if (track == null) return const SizedBox.shrink();

    final playerStateAsync = ref.watch(playerStateProvider);
    final isPlaying = playerStateAsync.valueOrNull?.playing ?? false;
    final audioService = ref.read(audioServiceProvider);
    final plexService = ref.read(plexServiceProvider);
    final artworkUrl =
        track.thumb != null ? plexService.getArtworkUrl(track.thumb!) : null;

    final positionAsync = ref.watch(positionProvider);
    final durationAsync = ref.watch(durationProvider);
    final position = positionAsync.valueOrNull ?? Duration.zero;
    final duration = durationAsync.valueOrNull ?? Duration.zero;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // 프로그레스 바 (seek 가능)
        SizedBox(
          height: 16,
          child: SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 3,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 5),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 10),
              activeTrackColor: AppColors.primary,
              inactiveTrackColor: AppColors.border,
              thumbColor: AppColors.primary,
            ),
            child: Slider(
              value: duration.inMilliseconds > 0
                  ? position.inMilliseconds
                      .clamp(0, duration.inMilliseconds)
                      .toDouble()
                  : 0,
              max: duration.inMilliseconds > 0
                  ? duration.inMilliseconds.toDouble()
                  : 1,
              onChanged: (value) {
                audioService.seekTo(Duration(milliseconds: value.toInt()));
              },
            ),
          ),
        ),
        // 트랙 정보 (탭하면 앨범 상세)
        GestureDetector(
          onTap: () {
            final parentKey = track.parentRatingKey;
            if (parentKey.isNotEmpty) {
              context.push('/albums/$parentKey');
            }
          },
          child: Container(
            height: 52,
            color: AppColors.surface,
            child: Row(
              children: [
                const SizedBox(width: AppSpacing.md),
                GrooveArtwork(
                  imageUrl: artworkUrl,
                  width: 40,
                  height: 40,
                  borderRadius: AppRadius.sm,
                  placeholderIconSize: 20,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        track.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style:
                            Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                      ),
                      Text(
                        track.trackArtist,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                      ),
                    ],
                  ),
                ),
                Text(
                  '-${_formatRemaining(duration - position)}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
                IconButton(
                  icon: Icon(
                    isPlaying ? Icons.pause : Icons.play_arrow,
                    color: AppColors.textPrimary,
                  ),
                  onPressed: () {
                    if (isPlaying) {
                      audioService.pause();
                    } else {
                      audioService.resume();
                    }
                  },
                ),
                const SizedBox(width: AppSpacing.xs),
              ],
            ),
          ),
        ),
      ],
    );
  }

  String _formatRemaining(Duration d) {
    if (d.isNegative) return '0:00';
    final minutes = d.inMinutes;
    final seconds = d.inSeconds % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }
}
