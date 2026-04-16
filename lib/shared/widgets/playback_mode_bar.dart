import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../features/player/audio_service.dart';
import '../../features/player/player_provider.dart';

class PlaybackModeBar extends ConsumerWidget {
  const PlaybackModeBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final audioService = ref.read(audioServiceProvider);
    final repeatMode = audioService.repeatMode;
    final shuffleOn = audioService.shuffle;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.xs,
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () {
              audioService.toggleShuffle();
              (context as Element).markNeedsBuild();
            },
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.shuffle,
                  size: 16,
                  color: shuffleOn
                      ? AppColors.primary
                      : AppColors.textSecondary,
                ),
                const SizedBox(width: 4),
                Text(
                  'Shuffle',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: shuffleOn ? FontWeight.w600 : FontWeight.w400,
                    color: shuffleOn
                        ? AppColors.primary
                        : AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.lg),
          GestureDetector(
            onTap: () {
              audioService.toggleRepeat();
              (context as Element).markNeedsBuild();
            },
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  repeatMode == QueueRepeat.one
                      ? Icons.repeat_one
                      : Icons.repeat,
                  size: 16,
                  color: repeatMode != QueueRepeat.off
                      ? AppColors.primary
                      : AppColors.textSecondary,
                ),
                const SizedBox(width: 4),
                Text(
                  switch (repeatMode) {
                    QueueRepeat.off => 'Repeat',
                    QueueRepeat.all => 'Repeat All',
                    QueueRepeat.one => 'Repeat One',
                  },
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: repeatMode != QueueRepeat.off
                        ? FontWeight.w600
                        : FontWeight.w400,
                    color: repeatMode != QueueRepeat.off
                        ? AppColors.primary
                        : AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
