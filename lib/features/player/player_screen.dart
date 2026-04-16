import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:just_audio/just_audio.dart';

import '../../core/theme/app_theme.dart';
import 'audio_service.dart' show QueueRepeat;
import '../../shared/services/plex_provider.dart';
import '../../shared/widgets/groove_artwork.dart';
import 'player_provider.dart';

class PlayerScreen extends ConsumerWidget {
  const PlayerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final audioService = ref.read(audioServiceProvider);
    final track = audioService.currentTrack;

    if (track == null) {
      return const Scaffold(
        body: Center(child: Text('재생 중인 트랙이 없습니다')),
      );
    }

    final plexService = ref.read(plexServiceProvider);
    final artworkUrl = track.thumb != null
        ? plexService.getArtworkUrl(track.thumb!)
        : null;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.keyboard_arrow_down),
          onPressed: () => context.pop(),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxl),
        child: Column(
          children: [
            const SizedBox(height: AppSpacing.lg),
            Expanded(
              child: GrooveArtwork(
                imageUrl: artworkUrl,
                borderRadius: AppRadius.xl,
                placeholderIconSize: 80,
              ),
            ),
            const SizedBox(height: AppSpacing.xxl),
            Text(
              track.title,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              track.trackArtist,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: AppColors.textSecondary,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.xl),
            _ProgressBar(),
            const SizedBox(height: AppSpacing.xl),
            _PlayerControls(),
            const SizedBox(height: AppSpacing.xxl),
          ],
        ),
      ),
    );
  }
}

class _ProgressBar extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final positionAsync = ref.watch(positionProvider);
    final durationAsync = ref.watch(durationProvider);

    final position = positionAsync.valueOrNull ?? Duration.zero;
    final duration = durationAsync.valueOrNull ?? Duration.zero;

    return Column(
      children: [
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            trackHeight: 3,
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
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
              ref
                  .read(audioServiceProvider)
                  .seekTo(Duration(milliseconds: value.toInt()));
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(_formatDuration(position),
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: AppColors.textSecondary)),
              Text(_formatDuration(duration),
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: AppColors.textSecondary)),
            ],
          ),
        ),
      ],
    );
  }

  String _formatDuration(Duration d) {
    final minutes = d.inMinutes;
    final seconds = d.inSeconds % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }
}

class _PlayerControls extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playerStateAsync = ref.watch(playerStateProvider);
    final audioService = ref.read(audioServiceProvider);

    final isPlaying = playerStateAsync.valueOrNull?.playing ?? false;
    final processingState =
        playerStateAsync.valueOrNull?.processingState ?? ProcessingState.idle;
    final isLoading = processingState == ProcessingState.loading ||
        processingState == ProcessingState.buffering;

    final repeatMode = audioService.repeatMode;
    final shuffleOn = audioService.shuffle;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // 셔플
        IconButton(
          iconSize: 22,
          icon: Icon(
            Icons.shuffle,
            color: shuffleOn ? AppColors.primary : AppColors.textSecondary,
          ),
          onPressed: () {
            audioService.toggleShuffle();
            (context as Element).markNeedsBuild();
          },
        ),
        const SizedBox(width: AppSpacing.sm),
        IconButton(
          iconSize: 40,
          icon: Icon(Icons.skip_previous, color: AppColors.textPrimary),
          onPressed: () => audioService.skipToPrevious(),
        ),
        const SizedBox(width: AppSpacing.lg),
        IconButton(
          iconSize: 64,
          icon: isLoading
              ? const SizedBox(
                  width: 48,
                  height: 48,
                  child: CircularProgressIndicator(strokeWidth: 3),
                )
              : Icon(
                  isPlaying
                      ? Icons.pause_circle_filled
                      : Icons.play_circle_filled,
                  color: AppColors.primary,
                ),
          onPressed: isLoading
              ? null
              : () {
                  if (isPlaying) {
                    audioService.pause();
                  } else {
                    audioService.resume();
                  }
                },
        ),
        const SizedBox(width: AppSpacing.lg),
        IconButton(
          iconSize: 40,
          icon: Icon(Icons.skip_next, color: AppColors.textPrimary),
          onPressed:
              audioService.hasNext ? () => audioService.skipNext() : null,
        ),
        const SizedBox(width: AppSpacing.sm),
        // 반복
        IconButton(
          iconSize: 22,
          icon: Icon(
            repeatMode == QueueRepeat.one
                ? Icons.repeat_one
                : Icons.repeat,
            color: repeatMode != QueueRepeat.off
                ? AppColors.primary
                : AppColors.textSecondary,
          ),
          onPressed: () {
            audioService.toggleRepeat();
            (context as Element).markNeedsBuild();
          },
        ),
      ],
    );
  }
}
