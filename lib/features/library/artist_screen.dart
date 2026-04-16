import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../shared/services/plex_provider.dart';
import '../../shared/widgets/groove_artwork.dart';

class ArtistScreen extends ConsumerWidget {
  final String artistId;

  const ArtistScreen({super.key, required this.artistId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final albumsAsync = ref.watch(albumsProvider(artistId));
    final artistsAsync = ref.watch(artistsProvider);

    final artistName = artistsAsync.whenOrNull(
      data: (artists) =>
          artists.where((a) => a.ratingKey == artistId).firstOrNull?.title,
    );

    return Scaffold(
      appBar: AppBar(title: Text(artistName ?? '아티스트')),
      body: albumsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 48),
              const SizedBox(height: AppSpacing.lg),
              Text('오류가 발생했습니다\n$error', textAlign: TextAlign.center),
            ],
          ),
        ),
        data: (albums) => ListView.builder(
          padding: const EdgeInsets.all(AppSpacing.lg),
          itemCount: albums.length,
          itemBuilder: (context, index) {
            final album = albums[index];
            final plexService = ref.read(plexServiceProvider);
            final artworkUrl = album.thumb != null
                ? plexService.getArtworkUrl(album.thumb!)
                : null;

            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs,
                ),
                leading: GrooveArtwork(
                  imageUrl: artworkUrl,
                  width: 56,
                  height: 56,
                  borderRadius: AppRadius.sm,
                  placeholderIcon: Icons.album,
                  placeholderIconSize: 28,
                ),
                title: Text(
                  album.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: AppColors.textPrimary),
                ),
                subtitle: Text(
                  [
                    if (album.year != null) '${album.year}',
                    if (album.leafCount != null) '${album.leafCount}곡',
                  ].join(' · '),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                ),
                trailing:
                    const Icon(Icons.chevron_right, color: AppColors.textSecondary),
                onTap: () => context.push('/albums/${album.ratingKey}'),
              ),
            );
          },
        ),
      ),
    );
  }
}
