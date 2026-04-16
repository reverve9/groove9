import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../shared/models/track.dart';
import '../../shared/services/plex_provider.dart';
import '../../shared/widgets/equalizer_icon.dart';
import '../../shared/widgets/groove_artwork.dart';
import '../../shared/widgets/playback_mode_bar.dart';
import '../../shared/widgets/track_actions_sheet.dart';
import '../player/player_provider.dart';

class AlbumScreen extends ConsumerWidget {
  final String albumId;

  const AlbumScreen({super.key, required this.albumId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tracksAsync = ref.watch(tracksProvider(albumId));
    final albumAsync = ref.watch(albumDetailProvider(albumId));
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
        title: const Text('Music'),
      ),
      body: tracksAsync.when(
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
        data: (localTracks) {
          if (localTracks.isEmpty) {
            return const Center(child: Text('트랙이 없습니다'));
          }

          final album = albumAsync.valueOrNull;
          final firstTrack = localTracks.first;
          final plexService = ref.read(plexServiceProvider);
          final artworkUrl = (album?.thumb ?? firstTrack.thumb) != null
              ? plexService.getArtworkUrl(album?.thumb ?? firstTrack.thumb!)
              : null;

          final albumTitle = album?.title ?? firstTrack.albumTitle;
          final artistName = album?.parentTitle ?? firstTrack.artistName;
          final totalDuration =
              localTracks.fold<int>(0, (sum, t) => sum + t.duration);
          final totalMinutes = totalDuration ~/ 60000;

          return LayoutBuilder(builder: (context, constraints) {
            final w = constraints.maxWidth;
            final scale = (w / 800).clamp(0.7, 1.3);
            final artworkSize = (w * 0.25).clamp(140.0, 220.0);
            final titleSize = (19 * scale).clamp(14.0, 24.0);
            final artistSize = (14 * scale).clamp(11.0, 18.0);
            final metaSize = (14 * scale).clamp(11.0, 17.0);
            final trackTitleSize = (14 * scale).clamp(13.0, 18.0);
            final trackNumSize = (14 * scale).clamp(13.0, 17.0);
            final trackTimeSize = (12 * scale).clamp(12.0, 15.0);

            return _AlbumContent(
              albumId: albumId,
              localTracks: localTracks,
              artworkUrl: artworkUrl,
              albumTitle: albumTitle,
              artistName: artistName,
              album: album,
              totalMinutes: totalMinutes,
              artworkSize: artworkSize,
              titleSize: titleSize,
              artistSize: artistSize,
              metaSize: metaSize,
              trackTitleSize: trackTitleSize,
              trackNumSize: trackNumSize,
              trackTimeSize: trackTimeSize,
              currentTrack: currentTrack,
              isPlaying: isPlaying,
              position: position,
              duration: duration,
            );
          });
        },
      ),
    );
  }
}

class _AlbumContent extends ConsumerWidget {
  final String albumId;
  final List<PlexTrack> localTracks;
  final String? artworkUrl;
  final String albumTitle;
  final String artistName;
  final dynamic album;
  final int totalMinutes;
  final double artworkSize;
  final double titleSize;
  final double artistSize;
  final double metaSize;
  final double trackTitleSize;
  final double trackNumSize;
  final double trackTimeSize;
  final PlexTrack? currentTrack;
  final bool isPlaying;
  final Duration position;
  final Duration duration;

  const _AlbumContent({
    required this.albumId,
    required this.localTracks,
    this.artworkUrl,
    required this.albumTitle,
    required this.artistName,
    this.album,
    required this.totalMinutes,
    required this.artworkSize,
    required this.titleSize,
    required this.artistSize,
    required this.metaSize,
    required this.trackTitleSize,
    required this.trackNumSize,
    required this.trackTimeSize,
    this.currentTrack,
    required this.isPlaying,
    required this.position,
    required this.duration,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mbidAsync = ref.watch(musicBrainzIdProvider(albumId));
    final mbid = mbidAsync.valueOrNull;

    List<MbTrack>? mbTracks;
    if (mbid != null) {
      // 1순위: Plex GUID의 MusicBrainz ID로 조회
      final mbTracksAsync = ref.watch(mbTracklistProvider(mbid));
      mbTracks = mbTracksAsync.valueOrNull;
    }

    // 2순위: mbid 없거나 트랙리스트 비어있으면 앨범명+아티스트명으로 검색
    if (mbTracks == null || mbTracks.isEmpty) {
      final searchAsync = ref.watch(mbSearchTracklistProvider((
        albumTitle: albumTitle,
        artistName: artistName,
      )));
      final searchResult = searchAsync.valueOrNull;
      if (searchResult != null && searchResult.isNotEmpty) {
        mbTracks = searchResult;
      }
    }

    // incomplete 캐시 업데이트 (중복 방지)
    if (mbTracks != null && mbTracks.isNotEmpty) {
      final existing = ref.read(albumCompletenessProvider)[albumId];
      if (existing == null) {
        final localCount = localTracks.length;
        final totalCount = mbTracks.length;
        final id = albumId;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          ref.read(albumCompletenessProvider.notifier).update((state) {
            final newState =
                Map<String, ({int local, int total})>.from(state);
            newState[id] = (local: localCount, total: totalCount);
            return newState;
          });
        });
      }
    }

    return _buildListView(context, ref, mbTracks);
  }

  PlexTrack? _matchLocal(MbTrack mb, Map<int, PlexTrack> byPos) {
    // 1순위: 제목 일치
    final byTitle = localTracks.cast<PlexTrack?>().firstWhere(
        (t) => t!.title.toLowerCase() == mb.title.toLowerCase(),
        orElse: () => null);
    if (byTitle != null) return byTitle;
    // 2순위: 포지션 일치
    return byPos[mb.position];
  }

  Widget _buildListView(
      BuildContext context, WidgetRef ref, List<MbTrack>? mbTracks) {
    final localByPosition = {
      for (final t in localTracks) t.index: t,
    };

    // MusicBrainz 트랙이 있으면 전체 리스트, 없으면 로컬만
    final useMb = mbTracks != null && mbTracks.isNotEmpty;

    // MB 모드: 화면 표시 순서와 동일한 재생 큐 생성
    final mbQueue = useMb
        ? mbTracks
            .map((mb) => _matchLocal(mb, localByPosition))
            .whereType<PlexTrack>()
            .toList()
        : localTracks;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        // 상단: 자켓 + 메타
        Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: artworkSize,
                height: artworkSize,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: GrooveArtwork(
                        imageUrl: artworkUrl,
                        borderRadius: AppRadius.md,
                        placeholderIcon: Icons.album,
                        placeholderIconSize: artworkSize * 0.3,
                      ),
                    ),
                    if (useMb && localTracks.length < mbTracks.length)
                      Positioned(
                        top: 6,
                        right: 6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 5, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.red.withAlpha(200),
                            borderRadius: BorderRadius.circular(3),
                          ),
                          child: Text(
                            '${localTracks.length}/${mbTracks.length}',
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.xl),
              Expanded(
                child: SizedBox(
                  height: artworkSize,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.start,
                    children: [
                      Text(
                        albumTitle,
                        style: TextStyle(
                          fontSize: titleSize,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      GestureDetector(
                        onTap: () {
                          final parentKey =
                              album?.parentRatingKey ?? '';
                          if (parentKey.isNotEmpty) {
                            context.push('/artists/$parentKey');
                          }
                        },
                        child: Text(
                          artistName,
                          style: TextStyle(
                            fontSize: artistSize,
                            fontWeight: FontWeight.w500,
                            color: AppColors.primary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      if (album?.year != null)
                        _metaRow('Year', '${album!.year}', metaSize),
                      if (album?.genres.isNotEmpty == true) ...[
                        const SizedBox(height: 2),
                        _metaRowTappable(
                          'Genre',
                          album!.genres.join(', '),
                          metaSize,
                          () => context.go('/?genreName=${Uri.encodeComponent(album!.genres.first)}'),
                        ),
                      ],
                      if (album?.studio != null) ...[
                        const SizedBox(height: 2),
                        _metaRow('Label', album!.studio!, metaSize),
                      ],
                      const SizedBox(height: 2),
                      _metaRow(
                          'Tracks',
                          useMb
                              ? '${localTracks.length}/${mbTracks.length}'
                              : '${localTracks.length}',
                          metaSize),
                      const SizedBox(height: 2),
                      _metaRow('Duration', '$totalMinutes min', metaSize),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        const PlaybackModeBar(),
        const Divider(height: 1),
        // 트랙 리스트
        if (useMb)
          ...mbTracks.map((mbTrack) {
            // 로컬에 있는지 매칭 (제목 우선, 포지션 fallback)
            final localTrack = _matchLocal(mbTrack, localByPosition);
            final isLocal = localTrack != null;
            final isCurrent = isLocal &&
                currentTrack?.ratingKey == localTrack.ratingKey;

            return ListTile(
              dense: true,
              visualDensity: const VisualDensity(vertical: -3),
              enabled: isLocal,
              leading: SizedBox(
                width: 32,
                child: Center(
                  child: isCurrent && isPlaying
                      ? const EqualizerIcon(size: 18)
                      : Text(
                          '${mbTrack.position}',
                          style: TextStyle(
                            fontSize: trackNumSize,
                            color: isCurrent
                                ? AppColors.primary
                                : isLocal
                                    ? AppColors.textSecondary
                                    : AppColors.textSecondary
                                        .withAlpha(80),
                          ),
                        ),
                ),
              ),
              title: Text(
                mbTrack.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: trackTitleSize,
                  color: isCurrent
                      ? AppColors.primary
                      : isLocal
                          ? AppColors.textPrimary
                          : AppColors.textSecondary.withAlpha(100),
                  fontWeight:
                      isCurrent ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
              subtitle: isLocal &&
                      localTrack.originalTitle != null &&
                      localTrack.originalTitle != artistName
                  ? Text(
                      localTrack.trackArtist,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: trackTimeSize,
                        color: isCurrent
                            ? AppColors.primary.withAlpha(180)
                            : AppColors.textSecondary,
                      ),
                    )
                  : null,
              trailing: Text(
                isCurrent && isPlaying
                    ? '-${_fmt(duration - position)}'
                    : isLocal
                        ? localTrack.durationFormatted
                        : mbTrack.durationFormatted,
                style: TextStyle(
                  fontSize: trackTimeSize,
                  color: isCurrent
                      ? AppColors.primary
                      : isLocal
                          ? AppColors.textSecondary
                          : AppColors.textSecondary.withAlpha(80),
                ),
              ),
              onTap: isLocal
                  ? () => ref
                      .read(audioServiceProvider)
                      .playTrack(localTrack, queue: mbQueue)
                  : null,
              onLongPress: isLocal
                  ? () =>
                      showTrackActionsSheet(context, ref, localTrack)
                  : null,
            );
          })
        else
          ...localTracks.map((track) {
            final isCurrent =
                currentTrack?.ratingKey == track.ratingKey;

            return ListTile(
              dense: true,
              visualDensity: const VisualDensity(vertical: -3),
              leading: SizedBox(
                width: 32,
                child: Center(
                  child: isCurrent && isPlaying
                      ? const EqualizerIcon(size: 18)
                      : Text(
                          '${track.index}',
                          style: TextStyle(
                            fontSize: trackNumSize,
                            color: isCurrent
                                ? AppColors.primary
                                : AppColors.textSecondary,
                          ),
                        ),
                ),
              ),
              title: Text(
                track.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: trackTitleSize,
                  color: isCurrent
                      ? AppColors.primary
                      : AppColors.textPrimary,
                  fontWeight:
                      isCurrent ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
              subtitle: track.originalTitle != null &&
                      track.originalTitle != artistName
                  ? Text(
                      track.trackArtist,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: trackTimeSize,
                        color: isCurrent
                            ? AppColors.primary.withAlpha(180)
                            : AppColors.textSecondary,
                      ),
                    )
                  : null,
              trailing: Text(
                isCurrent && isPlaying
                    ? '-${_fmt(duration - position)}'
                    : track.durationFormatted,
                style: TextStyle(
                  fontSize: trackTimeSize,
                  color: isCurrent
                      ? AppColors.primary
                      : AppColors.textSecondary,
                ),
              ),
              onTap: () => ref
                  .read(audioServiceProvider)
                  .playTrack(track, queue: localTracks),
              onLongPress: () =>
                  showTrackActionsSheet(context, ref, track),
            );
          }),
      ],
    );
  }

  String _fmt(Duration d) {
    if (d.isNegative) return '0:00';
    return '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';
  }

  Widget _metaRowTappable(
      String label, String value, double fontSize, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Row(
        children: [
          SizedBox(
            width: 80,
            child: Text(label,
                style: TextStyle(
                    fontSize: fontSize, color: AppColors.textSecondary)),
          ),
          Expanded(
            child: Text(value,
                style: TextStyle(
                  fontSize: fontSize,
                  fontWeight: FontWeight.w500,
                  color: AppColors.primary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
    );
  }

  Widget _metaRow(String label, String value, double fontSize) {
    return Row(
      children: [
        SizedBox(
          width: 80,
          child: Text(
            label,
            style: TextStyle(fontSize: fontSize, color: AppColors.textSecondary),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w500,
              color: AppColors.textPrimary,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
