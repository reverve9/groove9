import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../shared/models/album.dart';
import '../../shared/models/track.dart';
import '../../shared/services/plex_provider.dart';
import '../../shared/widgets/equalizer_icon.dart';
import '../../shared/widgets/groove_artwork.dart';
import '../../shared/widgets/playback_mode_bar.dart';
import '../../shared/widgets/track_actions_sheet.dart';
import '../player/player_provider.dart';
import '../playlist/playlist_provider.dart';
import '../playlist/playlist_service.dart';

enum LibraryTab { library, playlist, recommend }
enum ContentType { artist, album, song }

int _gridColumns(double width) {
  return (width / (800 / 6)).clamp(2, 12).toInt();
}

void _showHideDialog(BuildContext context, WidgetRef ref, String ratingKey,
    String itemType, String title) {
  showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('라이브러리에서 숨기기'),
      content: Text('"$title"을(를) 숨길까요?'),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx), child: const Text('취소')),
        FilledButton(
          onPressed: () async {
            await ref.read(hiddenItemsServiceProvider).hide(
                  ratingKey: ratingKey,
                  itemType: itemType,
                  title: title,
                );
            if (itemType == 'artist') {
              ref.invalidate(hiddenArtistKeysProvider);
            } else {
              ref.invalidate(hiddenAlbumKeysProvider);
            }
            if (ctx.mounted) Navigator.pop(ctx);
          },
          child: const Text('숨기기'),
        ),
      ],
    ),
  );
}

// ─── Main Screen ────────────────────────────────────────────

class LibraryScreen extends ConsumerStatefulWidget {
  final String? initialGenreName;

  const LibraryScreen({super.key, this.initialGenreName});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  LibraryTab _currentTab = LibraryTab.library;
  ContentType _contentType = ContentType.artist;
  String? _selectedGenreId;
  bool _genreInitialized = false;
  final _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // 장르명으로 초기 장르 ID 설정
    if (!_genreInitialized && widget.initialGenreName != null) {
      final genresAsync = ref.watch(genresProvider);
      genresAsync.whenData((genres) {
        final match = genres.cast().firstWhere(
            (g) => g.title == widget.initialGenreName,
            orElse: () => null);
        if (match != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            setState(() {
              _selectedGenreId = match.id;
              _contentType = ContentType.album;
              _genreInitialized = true;
            });
          });
        }
      });
    }

    return Scaffold(
      appBar: AppBar(
        titleSpacing: AppSpacing.lg,
        title: Row(
          children: [
            const Text('Groove9'),
            const Spacer(),
            if (_currentTab == LibraryTab.library)
              SizedBox(
                width: 240,
                height: 32,
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.surfaceAlt,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: Row(
                    children: [
                      const SizedBox(width: 10),
                      const Icon(Icons.search,
                          size: 16, color: AppColors.textSecondary),
                      const SizedBox(width: 6),
                      Expanded(
                        child: TextField(
                          controller: _searchController,
                          decoration: InputDecoration(
                            hintText: switch (_contentType) {
                              ContentType.artist => '아티스트 검색...',
                              ContentType.album => '앨범 검색...',
                              ContentType.song => '곡 검색...',
                            },
                            hintStyle: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 13),
                            border: InputBorder.none,
                            isDense: true,
                            contentPadding: EdgeInsets.zero,
                          ),
                          style: const TextStyle(
                              fontSize: 13, color: AppColors.textPrimary),
                          onChanged: (v) =>
                              setState(() => _searchQuery = v.trim()),
                        ),
                      ),
                      if (_searchQuery.isNotEmpty)
                        GestureDetector(
                          onTap: () {
                            _searchController.clear();
                            setState(() => _searchQuery = '');
                          },
                          child: const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 8),
                            child: Icon(Icons.close,
                                size: 14, color: AppColors.textSecondary),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings, size: 20),
            onPressed: () => context.push('/settings'),
          ),
        ],
      ),
      body: Column(
        children: [
          _SectionTabs(
            currentTab: _currentTab,
            onTabChanged: (tab) {
              setState(() {
                _currentTab = tab;
                if (tab != LibraryTab.library) {
                  _searchController.clear();
                  _searchQuery = '';
                }
                if (tab == LibraryTab.recommend) {
                  ref.invalidate(recentlyPlayedAlbumsProvider);
                  ref.invalidate(mostPlayedArtistsProvider);
                  ref.invalidate(playedGenreCountsProvider);
                  ref.invalidate(genreMixProvider);
                }
                if (tab == LibraryTab.library) {
                  ref.invalidate(playedGenreCountsProvider);
                }
              });
            },
          ),
          if (_currentTab == LibraryTab.library)
            _FilterBar(
              contentType: _contentType,
              selectedGenreId: _selectedGenreId,
              onContentTypeChanged: (t) => setState(() => _contentType = t),
              onGenreChanged: (id) => setState(() => _selectedGenreId = id),
            ),
          Expanded(
            child: switch (_currentTab) {
              LibraryTab.library => _searchQuery.isNotEmpty
                  ? _SearchResults(
                      query: _searchQuery,
                      contentType: _contentType,
                      genreId: _selectedGenreId,
                    )
                  : _LibraryContent(
                      contentType: _contentType,
                      genreId: _selectedGenreId,
                    ),
              LibraryTab.playlist => const _PlaylistView(),
              LibraryTab.recommend => const _RecommendView(),
            },
          ),
        ],
      ),
    );
  }
}

// ─── Section Tabs ───────────────────────────────────────────

class _SectionTabs extends StatelessWidget {
  final LibraryTab currentTab;
  final ValueChanged<LibraryTab> onTabChanged;

  const _SectionTabs({required this.currentTab, required this.onTabChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.surface,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: [
          _tab('라이브러리', LibraryTab.library),
          const SizedBox(width: AppSpacing.xl),
          _tab('플레이리스트', LibraryTab.playlist),
          const SizedBox(width: AppSpacing.xl),
          _tab('추천', LibraryTab.recommend),
        ],
      ),
    );
  }

  Widget _tab(String label, LibraryTab tab) {
    final isActive = currentTab == tab;
    return GestureDetector(
      onTap: () => onTabChanged(tab),
      child: Container(
        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: isActive ? AppColors.primary : Colors.transparent,
              width: 2,
            ),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 15,
            fontWeight: isActive ? FontWeight.w700 : FontWeight.w400,
            color: isActive ? AppColors.textPrimary : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

// ─── Filter Bar ─────────────────────────────────────────────

class _FilterBar extends ConsumerWidget {
  final ContentType contentType;
  final String? selectedGenreId;
  final ValueChanged<ContentType> onContentTypeChanged;
  final ValueChanged<String?> onGenreChanged;

  const _FilterBar({
    required this.contentType,
    required this.selectedGenreId,
    required this.onContentTypeChanged,
    required this.onGenreChanged,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final genresAsync = ref.watch(genresProvider);

    return Container(
      color: AppColors.surface,
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 장르 해시태그
          genresAsync.when(
            loading: () => const SizedBox.shrink(),
            error: (_, _) => const SizedBox.shrink(),
            data: (genres) {
              // Supabase 재생 기록 기반 장르 빈도 → All 다음부터 빈도순 정렬
              final genreCount =
                  ref.watch(playedGenreCountsProvider).valueOrNull ?? {};
              final sorted = [...genres]..sort((a, b) {
                  final ca = genreCount[a.title] ?? 0;
                  final cb = genreCount[b.title] ?? 0;
                  return cb.compareTo(ca);
                });

              return Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  _hashTag('All', selectedGenreId == null,
                      () => onGenreChanged(null)),
                  ...sorted.map((g) => _hashTag(
                      g.title,
                      selectedGenreId == g.id,
                      () => onGenreChanged(g.id))),
                ],
              );
            },
          ),
          const SizedBox(height: AppSpacing.md),
          // 콘텐츠 타입 탭 필터
          Container(
            decoration: BoxDecoration(
              color: AppColors.surfaceAlt,
              borderRadius: BorderRadius.circular(6),
            ),
            padding: const EdgeInsets.all(3),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _tabFilter('아티스트', contentType == ContentType.artist,
                    () => onContentTypeChanged(ContentType.artist)),
                _tabFilter('앨범', contentType == ContentType.album,
                    () => onContentTypeChanged(ContentType.album)),
                _tabFilter('곡', contentType == ContentType.song,
                    () => onContentTypeChanged(ContentType.song)),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
      ),
    );
  }

  Widget _tabFilter(String label, bool isActive, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 28,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isActive ? AppColors.primary : AppColors.surfaceAlt,
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: isActive ? Colors.white : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _hashTag(String label, bool isActive, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: isActive
              ? AppColors.primary.withAlpha(20)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(
            color: isActive ? AppColors.primary : AppColors.border,
            width: 1,
          ),
        ),
        child: Text(
          '#$label',
          style: TextStyle(
            fontSize: 13,
            fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
            color: isActive ? AppColors.primary : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

// ─── Recommend ──────────────────────────────────────────────

class _RecommendView extends ConsumerWidget {
  const _RecommendView();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recentAsync = ref.watch(recentlyPlayedAlbumsProvider);
    final artistsAsync = ref.watch(mostPlayedArtistsProvider);
    final genreMixAsync = ref.watch(genreMixProvider);
    final hiddenAlbums = ref.watch(hiddenAlbumKeysProvider).valueOrNull ?? {};
    final hiddenArtists =
        ref.watch(hiddenArtistKeysProvider).valueOrNull ?? {};

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        // 최근 재생
        _sectionHeader('최근 재생'),
        recentAsync.when(
          loading: () => _loadingRow(),
          error: (e, _) => _errorRow(),
          data: (albums) {
            final filtered = albums
                .where((a) => !hiddenAlbums.contains(a.albumRatingKey))
                .toList();
            return filtered.isEmpty
                ? _emptyRow('재생 기록이 없습니다')
                : _recentRow(filtered, ref, context);
          },
        ),

        const SizedBox(height: AppSpacing.xl),

        // 자주 듣는 아티스트
        _sectionHeader('자주 듣는 아티스트'),
        artistsAsync.when(
          loading: () => _loadingRow(),
          error: (e, _) => _errorRow(),
          data: (artists) {
            final filtered = artists
                .where((a) => !hiddenArtists.contains(a.artistId))
                .toList();
            return filtered.isEmpty
                ? _emptyRow('재생 통계가 없습니다')
                : _topArtistRow(filtered, ref, context);
          },
        ),

        const SizedBox(height: AppSpacing.xl),

        // 장르 믹스
        genreMixAsync.when(
          loading: () => _loadingRow(),
          error: (e, _) => _errorRow(),
          data: (sections) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final section in sections) ...[
                _sectionHeader('${section.genreTitle} 믹스'),
                _albumRow(
                    section.albums
                        .where(
                            (a) => !hiddenAlbums.contains(a.ratingKey))
                        .toList(),
                    ref,
                    context),
                const SizedBox(height: AppSpacing.xl),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _sectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
        ),
      ),
    );
  }

  Widget _albumRow(
      List<PlexAlbum> albums, WidgetRef ref, BuildContext context) {
    final plexService = ref.read(plexServiceProvider);
    return SizedBox(
      height: 170,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: albums.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.md),
        itemBuilder: (context, index) {
          final album = albums[index];
          final artworkUrl = album.thumb != null
              ? plexService.getArtworkUrl(album.thumb!)
              : null;
          return GestureDetector(
            onTap: () => context.push('/albums/${album.ratingKey}'),
            child: SizedBox(
              width: 120,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 120,
                    height: 120,
                    child: GrooveArtwork(
                      imageUrl: artworkUrl,
                      borderRadius: AppRadius.sm,
                      placeholderIcon: Icons.album,
                      placeholderIconSize: 24,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(album.title,
                      style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textPrimary),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                  Text(album.parentTitle,
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.textSecondary),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _recentRow(
      List<
              ({
                String albumRatingKey,
                String albumTitle,
                String artistName,
                String? thumb,
                DateTime playedAt
              })>
          albums,
      WidgetRef ref,
      BuildContext context) {
    final plexService = ref.read(plexServiceProvider);
    return SizedBox(
      height: 170,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: albums.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.md),
        itemBuilder: (context, index) {
          final album = albums[index];
          final artworkUrl = album.thumb != null
              ? plexService.getArtworkUrl(album.thumb!)
              : null;
          return GestureDetector(
            onTap: () => context.push('/albums/${album.albumRatingKey}'),
            child: SizedBox(
              width: 120,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 120,
                    height: 120,
                    child: GrooveArtwork(
                      imageUrl: artworkUrl,
                      borderRadius: AppRadius.sm,
                      placeholderIcon: Icons.album,
                      placeholderIconSize: 24,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(album.albumTitle,
                      style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textPrimary),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                  Text(album.artistName,
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.textSecondary),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _topArtistRow(
      List<
              ({
                String artistId,
                String artistName,
                String? thumb,
                int playCount
              })>
          artists,
      WidgetRef ref,
      BuildContext context) {
    final plexService = ref.read(plexServiceProvider);
    return SizedBox(
      height: 160,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: artists.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.md),
        itemBuilder: (context, index) {
          final artist = artists[index];
          final artworkUrl = artist.thumb != null
              ? plexService.getArtworkUrl(artist.thumb!)
              : null;
          return GestureDetector(
            onTap: artist.artistId.isNotEmpty
                ? () => context.push('/artists/${artist.artistId}')
                : null,
            child: SizedBox(
            width: 110,
            child: Column(
              children: [
                SizedBox(
                  width: 110,
                  height: 110,
                  child: ClipOval(
                    child: GrooveArtwork(
                      imageUrl: artworkUrl,
                      borderRadius: 0,
                      placeholderIconSize: 24,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(artist.artistName,
                    style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textPrimary),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center),
                Text('${artist.playCount}회 재생',
                    style: const TextStyle(
                        fontSize: 12, color: AppColors.textSecondary),
                    textAlign: TextAlign.center),
              ],
            ),
          ));
        },
      ),
    );
  }

  Widget _loadingRow() {
    return const SizedBox(
      height: 170,
      child: Center(child: CircularProgressIndicator()),
    );
  }

  Widget _emptyRow(String message) {
    return SizedBox(
      height: 80,
      child: Center(
        child: Text(message,
            style: const TextStyle(color: AppColors.textSecondary)),
      ),
    );
  }

  Widget _errorRow() {
    return const SizedBox(
      height: 80,
      child: Center(
        child: Text('데이터를 불러올 수 없습니다',
            style: TextStyle(color: AppColors.textSecondary)),
      ),
    );
  }
}

// ─── Playlist View (sidebar + tracks) ───────────────────────

class _PlaylistView extends ConsumerStatefulWidget {
  const _PlaylistView();

  @override
  ConsumerState<_PlaylistView> createState() => _PlaylistViewState();
}

class _PlaylistViewState extends ConsumerState<_PlaylistView> {
  String? _selectedPlaylistId;
  String _selectedPlaylistName = '';

  @override
  Widget build(BuildContext context) {
    final playlistsAsync = ref.watch(playlistsProvider);
    final currentTrackAsync = ref.watch(currentTrackProvider);
    final currentTrack = currentTrackAsync.valueOrNull;
    final playerStateAsync = ref.watch(playerStateProvider);
    final isPlaying = playerStateAsync.valueOrNull?.playing ?? false;
    final positionAsync = ref.watch(positionProvider);
    final durationAsync = ref.watch(durationProvider);
    final position = positionAsync.valueOrNull ?? Duration.zero;
    final duration = durationAsync.valueOrNull ?? Duration.zero;

    final isWide = MediaQuery.of(context).size.width >= 600;

    // 모바일: 목록 ↔ 트랙 전환 / 데스크톱: 사이드바 + 트랙
    if (!isWide && _selectedPlaylistId != null) {
      return Column(
        children: [
          // 뒤로가기 헤더
          Container(
            color: AppColors.surface,
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back, size: 20),
                  onPressed: () => setState(() {
                    _selectedPlaylistId = null;
                    _selectedPlaylistName = '';
                  }),
                ),
                Expanded(
                  child: Text(_selectedPlaylistName,
                      style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: _buildTrackList(currentTrack, isPlaying, position, duration),
          ),
        ],
      );
    }

    final playlistListWidget = Container(
      color: AppColors.surface,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg, AppSpacing.md, AppSpacing.sm, AppSpacing.sm),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('내 플레이리스트',
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary)),
                IconButton(
                  icon: const Icon(Icons.add, size: 18),
                  color: AppColors.primary,
                  onPressed: _showCreateDialog,
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: playlistsAsync.when(
              loading: () =>
                  const Center(child: CircularProgressIndicator()),
              error: (_, _) => const SizedBox.shrink(),
              data: (playlists) {
                if (playlists.isEmpty) {
                  return const Center(
                      child: Text('플레이리스트가\n없습니다',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary)));
                }
                return ListView.builder(
                  padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.xs),
                  itemCount: playlists.length,
                  itemBuilder: (context, index) {
                    final pl = playlists[index];
                    final isSelected = _selectedPlaylistId == pl.id;
                    return ListTile(
                      dense: true,
                      visualDensity: VisualDensity.compact,
                      selected: isSelected,
                      selectedTileColor: AppColors.primary.withAlpha(20),
                      leading: Icon(Icons.queue_music,
                          size: 18,
                          color: isSelected
                              ? AppColors.primary
                              : AppColors.textSecondary),
                      title: Text(pl.name,
                          style: TextStyle(
                              fontSize: 13,
                              color: isSelected
                                  ? AppColors.primary
                                  : AppColors.textPrimary,
                              fontWeight: isSelected
                                  ? FontWeight.w600
                                  : FontWeight.normal),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                      subtitle: Text('${pl.trackCount}곡',
                          style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary)),
                      onTap: () => setState(() {
                        _selectedPlaylistId = pl.id;
                        _selectedPlaylistName = pl.name;
                      }),
                      onLongPress: () => _showPlaylistActions(pl),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );

    if (!isWide) {
      return playlistListWidget;
    }

    return Row(
      children: [
        SizedBox(width: 220, child: playlistListWidget),
        const VerticalDivider(width: 1, thickness: 0.5),
        Expanded(
          child: _selectedPlaylistId == null
              ? const Center(
                  child: Text('플레이리스트를 선택하세요',
                      style: TextStyle(color: AppColors.textSecondary)))
              : _buildTrackList(currentTrack, isPlaying, position, duration),
        ),
      ],
    );
  }

  Widget _buildTrackList(
      PlexTrack? currentTrack, bool isPlaying, Duration position, Duration duration) {
    final tracksAsync = ref.watch(playlistTracksProvider(_selectedPlaylistId!));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Text(_selectedPlaylistName,
              style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary)),
        ),
        const Divider(height: 1),
        const PlaybackModeBar(),
        const Divider(height: 1),
        Expanded(
          child: tracksAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => Center(
                child: Text('오류가 발생했습니다\n$error',
                    textAlign: TextAlign.center)),
            data: (tracks) {
              if (tracks.isEmpty) {
                return const Center(
                    child: Text('트랙이 없습니다',
                        style: TextStyle(color: AppColors.textSecondary)));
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
                          ? const Center(child: EqualizerIcon(size: 20))
                          : GrooveArtwork(
                              imageUrl: artworkUrl,
                              width: 44,
                              height: 44,
                              borderRadius: AppRadius.sm,
                              placeholderIconSize: 20),
                    ),
                    title: Text(track.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 14,
                            color: isCurrent
                                ? AppColors.primary
                                : AppColors.textPrimary,
                            fontWeight: isCurrent
                                ? FontWeight.w600
                                : FontWeight.normal)),
                    subtitle: Text(
                        '${track.artistName} · ${track.albumTitle}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.textSecondary)),
                    trailing: Text(
                        isCurrent && isPlaying
                            ? '-${_fmt(duration - position)}'
                            : track.durationFormatted,
                        style: TextStyle(
                            fontSize: 12,
                            color: isCurrent
                                ? AppColors.primary
                                : AppColors.textSecondary)),
                    onTap: () => ref
                        .read(audioServiceProvider)
                        .playTrack(track, queue: tracks),
                    onLongPress: () => _showTrackActions(track),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  String _fmt(Duration d) {
    if (d.isNegative) return '0:00';
    return '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';
  }

  void _showTrackActions(PlexTrack track) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
          borderRadius:
              BorderRadius.vertical(top: Radius.circular(AppRadius.lg))),
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Text(track.title,
                  style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary))),
          const Divider(height: 1),
          ListTile(
            leading:
                const Icon(Icons.remove_circle_outline, color: Colors.red),
            title: const Text('플레이리스트에서 삭제',
                style: TextStyle(fontSize: 14, color: Colors.red)),
            onTap: () async {
              await ref
                  .read(playlistServiceProvider)
                  .removeTrackFromPlaylist(
                      _selectedPlaylistId!, track.ratingKey);
              ref.invalidate(playlistTracksProvider(_selectedPlaylistId!));
              ref.invalidate(playlistsProvider);
              if (ctx.mounted) Navigator.pop(ctx);
            },
          ),
        ]),
      ),
    );
  }

  void _showPlaylistActions(PlaylistInfo pl) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
          borderRadius:
              BorderRadius.vertical(top: Radius.circular(AppRadius.lg))),
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Text(pl.name,
                  style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary))),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.edit, color: AppColors.textPrimary),
            title: const Text('이름 변경',
                style:
                    TextStyle(fontSize: 14, color: AppColors.textPrimary)),
            onTap: () {
              Navigator.pop(ctx);
              _showRenameDialog(pl);
            },
          ),
          ListTile(
            leading: const Icon(Icons.delete_outline, color: Colors.red),
            title: const Text('삭제',
                style: TextStyle(fontSize: 14, color: Colors.red)),
            onTap: () async {
              await ref.read(playlistServiceProvider).deletePlaylist(pl.id);
              ref.invalidate(playlistsProvider);
              if (_selectedPlaylistId == pl.id) {
                setState(() {
                  _selectedPlaylistId = null;
                  _selectedPlaylistName = '';
                });
              }
              if (ctx.mounted) Navigator.pop(ctx);
            },
          ),
        ]),
      ),
    );
  }

  void _showRenameDialog(PlaylistInfo pl) {
    final controller = TextEditingController(text: pl.name);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('이름 변경'),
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
                borderSide: BorderSide.none),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('취소')),
          FilledButton(
            onPressed: () async {
              final name = controller.text.trim();
              if (name.isEmpty) return;
              await ref
                  .read(playlistServiceProvider)
                  .renamePlaylist(pl.id, name);
              ref.invalidate(playlistsProvider);
              if (_selectedPlaylistId == pl.id) {
                setState(() => _selectedPlaylistName = name);
              }
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('변경'),
          ),
        ],
      ),
    );
  }

  void _showCreateDialog() {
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
                borderSide: BorderSide.none),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('취소')),
          FilledButton(
            onPressed: () async {
              final name = controller.text.trim();
              if (name.isEmpty) return;
              await ref.read(playlistServiceProvider).createPlaylist(name);
              ref.invalidate(playlistsProvider);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('만들기'),
          ),
        ],
      ),
    );
  }
}

// ─── Library Content ────────────────────────────────────────

class _LibraryContent extends ConsumerWidget {
  final ContentType contentType;
  final String? genreId;

  const _LibraryContent({required this.contentType, this.genreId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    switch (contentType) {
      case ContentType.album:
        return _AlbumGrid(genreId: genreId);
      case ContentType.artist:
        return _ArtistGrid(genreId: genreId);
      case ContentType.song:
        return const Center(
          child: Text('곡을 검색해주세요',
              style: TextStyle(color: AppColors.textSecondary)),
        );
    }
  }
}

// ─── Artist Grid ────────────────────────────────────────────

class _ArtistGrid extends ConsumerWidget {
  final String? genreId;
  const _ArtistGrid({this.genreId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final artistsAsync = genreId != null
        ? ref.watch(artistsByGenreProvider(genreId!))
        : ref.watch(artistsProvider);

    return artistsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => Center(
          child: Text('오류가 발생했습니다\n$error', textAlign: TextAlign.center)),
      data: (artists) {
        final hiddenKeys =
            ref.watch(hiddenArtistKeysProvider).valueOrNull ?? {};
        final visible =
            artists.where((a) => !hiddenKeys.contains(a.ratingKey)).toList();
        final sorted = [...visible]..sort((a, b) {
            final au = a.title.startsWith('<') || a.title.startsWith('[');
            final bu = b.title.startsWith('<') || b.title.startsWith('[');
            if (au && !bu) return 1;
            if (!au && bu) return -1;
            return 0;
          });
        return LayoutBuilder(builder: (context, constraints) {
          final columns = _gridColumns(constraints.maxWidth);
          return GridView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(AppSpacing.sm),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              crossAxisSpacing: AppSpacing.sm,
              mainAxisSpacing: AppSpacing.sm,
              childAspectRatio: 0.82,
            ),
            itemCount: sorted.length,
            itemBuilder: (context, index) {
              final artist = sorted[index];
              final plexService = ref.read(plexServiceProvider);
              final artworkUrl = artist.thumb != null
                  ? plexService.getArtworkUrl(artist.thumb!)
                  : null;

              return GestureDetector(
                onTap: () => context.push('/artists/${artist.ratingKey}'),
                onLongPress: () => _showHideDialog(
                    context, ref, artist.ratingKey, 'artist', artist.title),
                onSecondaryTap: () => _showHideDialog(
                    context, ref, artist.ratingKey, 'artist', artist.title),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AspectRatio(
                      aspectRatio: 1,
                      child: GrooveArtwork(
                          imageUrl: artworkUrl,
                          borderRadius: AppRadius.sm,
                          placeholderIconSize: 24),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(artist.title,
                        style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textPrimary),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center),
                  ],
                ),
              );
            },
          );
        });
      },
    );
  }
}

// ─── Album Grid ─────────────────────────────────────────────

class _AlbumGrid extends ConsumerWidget {
  final String? genreId;
  const _AlbumGrid({this.genreId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final albumsAsync = genreId != null
        ? ref.watch(albumsByGenreProvider(genreId!))
        : ref.watch(allAlbumsProvider);

    return albumsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => Center(
          child: Text('오류가 발생했습니다\n$error', textAlign: TextAlign.center)),
      data: (albums) {
        final hiddenKeys =
            ref.watch(hiddenAlbumKeysProvider).valueOrNull ?? {};
        final visible =
            albums.where((a) => !hiddenKeys.contains(a.ratingKey)).toList();
        final completenessMap = ref.watch(albumCompletenessProvider);
        final sorted = [...visible]..sort((a, b) {
            final au = a.title.startsWith('<') || a.title.startsWith('[');
            final bu = b.title.startsWith('<') || b.title.startsWith('[');
            if (au && !bu) return 1;
            if (!au && bu) return -1;
            if (au && bu) return 0;
            final ac = completenessMap[a.ratingKey];
            final ai = ac != null && ac.local < ac.total;
            final bc = completenessMap[b.ratingKey];
            final bi = bc != null && bc.local < bc.total;
            if (ai && !bi) return 1;
            if (!ai && bi) return -1;
            return 0;
          });
        return LayoutBuilder(builder: (context, constraints) {
          final columns = _gridColumns(constraints.maxWidth);
          return GridView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(AppSpacing.sm),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              crossAxisSpacing: AppSpacing.sm,
              mainAxisSpacing: AppSpacing.sm,
              childAspectRatio: 0.82,
            ),
            itemCount: sorted.length,
            itemBuilder: (context, index) {
              final album = sorted[index];
              final plexService = ref.read(plexServiceProvider);
              final artworkUrl = album.thumb != null
                  ? plexService.getArtworkUrl(album.thumb!)
                  : null;

              final completeness =
                  ref.watch(albumCompletenessProvider)[album.ratingKey];
              final isIncomplete = completeness != null &&
                  completeness.local < completeness.total;

              return GestureDetector(
                onTap: () => context.push('/albums/${album.ratingKey}'),
                onLongPress: () => _showHideDialog(
                    context, ref, album.ratingKey, 'album', album.title),
                onSecondaryTap: () => _showHideDialog(
                    context, ref, album.ratingKey, 'album', album.title),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AspectRatio(
                      aspectRatio: 1,
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: GrooveArtwork(
                                imageUrl: artworkUrl,
                                borderRadius: AppRadius.sm,
                                placeholderIcon: Icons.album,
                                placeholderIconSize: 24),
                          ),
                          if (isIncomplete)
                            Positioned(
                              top: 4,
                              right: 4,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 4, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.red.withAlpha(200),
                                  borderRadius: BorderRadius.circular(3),
                                ),
                                child: Text(
                                  '${completeness.local}/${completeness.total}',
                                  style: const TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(album.title,
                        style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textPrimary),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center),
                  ],
                ),
              );
            },
          );
        });
      },
    );
  }
}

// ─── Search Results ─────────────────────────────────────────

class _SearchResults extends ConsumerWidget {
  final String query;
  final ContentType contentType;
  final String? genreId;

  const _SearchResults({
    required this.query,
    required this.contentType,
    this.genreId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plexService = ref.read(plexServiceProvider);

    switch (contentType) {
      case ContentType.artist:
        final baseArtistsAsync = genreId != null
            ? ref.watch(artistsByGenreProvider(genreId!))
            : ref.watch(artistsProvider);
        return baseArtistsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Center(child: Text('오류: $error')),
          data: (baseArtists) {
            final hiddenKeys =
                ref.watch(hiddenArtistKeysProvider).valueOrNull ?? {};
            final q = query.toLowerCase();
            final artists = baseArtists.where((a) {
              if (hiddenKeys.contains(a.ratingKey)) return false;
              return a.title.toLowerCase().contains(q) ||
                  a.genres.any((g) => g.toLowerCase().contains(q));
            }).toList();
            if (artists.isEmpty) return _emptyResult();
            return LayoutBuilder(builder: (context, constraints) {
              final columns = _gridColumns(constraints.maxWidth);
              return GridView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(AppSpacing.sm),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  crossAxisSpacing: AppSpacing.sm,
                  mainAxisSpacing: AppSpacing.sm,
                  childAspectRatio: 0.82,
                ),
                itemCount: artists.length,
                itemBuilder: (context, index) {
                  final artist = artists[index];
                  final plexService = ref.read(plexServiceProvider);
                  final artworkUrl = artist.thumb != null
                      ? plexService.getArtworkUrl(artist.thumb!)
                      : null;
                  return GestureDetector(
                    onTap: () =>
                        context.push('/artists/${artist.ratingKey}'),
                    onLongPress: () => _showHideDialog(context, ref,
                        artist.ratingKey, 'artist', artist.title),
                    onSecondaryTap: () => _showHideDialog(context, ref,
                        artist.ratingKey, 'artist', artist.title),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AspectRatio(
                          aspectRatio: 1,
                          child: GrooveArtwork(
                              imageUrl: artworkUrl,
                              borderRadius: AppRadius.sm,
                              placeholderIconSize: 24),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(artist.title,
                            style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: AppColors.textPrimary),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center),
                      ],
                    ),
                  );
                },
              );
            });
          },
        );

      case ContentType.song:
        final tracksAsync = ref.watch(searchTracksProvider(query));
        return tracksAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Center(child: Text('오류: $error')),
          data: (tracks) {
            if (tracks.isEmpty) return _emptyResult();
            final audioService = ref.read(audioServiceProvider);
            final currentTrack =
                ref.watch(currentTrackProvider).valueOrNull;
            final playerState =
                ref.watch(playerStateProvider).valueOrNull;
            final isPlaying = playerState?.playing ?? false;
            return ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              itemCount: tracks.length,
              itemBuilder: (context, index) {
                final track = tracks[index];
                final isCurrent =
                    currentTrack?.ratingKey == track.ratingKey;
                final artworkUrl = track.thumb != null
                    ? plexService.getArtworkUrl(track.thumb!)
                    : null;
                return ListTile(
                  dense: true,
                  visualDensity: const VisualDensity(vertical: -2),
                  leading: SizedBox(
                    width: 40,
                    height: 40,
                    child: isCurrent && isPlaying
                        ? const Center(child: EqualizerIcon(size: 18))
                        : GrooveArtwork(
                            imageUrl: artworkUrl,
                            width: 40,
                            height: 40,
                            borderRadius: AppRadius.sm,
                            placeholderIcon: Icons.music_note,
                            placeholderIconSize: 18,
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
                    style: TextStyle(
                      fontSize: 12,
                      color: isCurrent
                          ? AppColors.primary.withAlpha(180)
                          : AppColors.textSecondary,
                    ),
                  ),
                  trailing: Text(
                    track.durationFormatted,
                    style: TextStyle(
                      fontSize: 12,
                      color: isCurrent
                          ? AppColors.primary
                          : AppColors.textSecondary,
                    ),
                  ),
                  onTap: () =>
                      audioService.playTrack(track, queue: tracks),
                  onLongPress: () =>
                      showTrackActionsSheet(context, ref, track),
                );
              },
            );
          },
        );

      case ContentType.album:
        // 장르 필터 활성 시 해당 장르 앨범만, 아니면 전체 앨범
        final baseAlbumsAsync = genreId != null
            ? ref.watch(albumsByGenreProvider(genreId!))
            : ref.watch(allAlbumsProvider);
        return baseAlbumsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Center(child: Text('오류: $error')),
          data: (baseAlbums) {
            final hiddenKeys =
                ref.watch(hiddenAlbumKeysProvider).valueOrNull ?? {};
            final q = query.toLowerCase();
            final albums = baseAlbums.where((a) {
              if (hiddenKeys.contains(a.ratingKey)) return false;
              return a.title.toLowerCase().contains(q) ||
                  a.parentTitle.toLowerCase().contains(q) ||
                  a.genres.any((g) => g.toLowerCase().contains(q)) ||
                  (a.studio?.toLowerCase().contains(q) ?? false);
            }).toList();
            if (albums.isEmpty) return _emptyResult();
            return LayoutBuilder(builder: (context, constraints) {
              final columns = _gridColumns(constraints.maxWidth);
              return GridView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(AppSpacing.sm),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  crossAxisSpacing: AppSpacing.sm,
                  mainAxisSpacing: AppSpacing.sm,
                  childAspectRatio: 0.82,
                ),
                itemCount: albums.length,
                itemBuilder: (context, index) {
                  final album = albums[index];
                  final artworkUrl = album.thumb != null
                      ? plexService.getArtworkUrl(album.thumb!)
                      : null;
                  final completeness =
                      ref.watch(albumCompletenessProvider)[album.ratingKey];
                  final isIncomplete = completeness != null &&
                      completeness.local < completeness.total;
                  return GestureDetector(
                    onTap: () =>
                        context.push('/albums/${album.ratingKey}'),
                    onLongPress: () => _showHideDialog(context, ref,
                        album.ratingKey, 'album', album.title),
                    onSecondaryTap: () => _showHideDialog(context, ref,
                        album.ratingKey, 'album', album.title),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AspectRatio(
                          aspectRatio: 1,
                          child: Stack(
                            children: [
                              Positioned.fill(
                                child: GrooveArtwork(
                                    imageUrl: artworkUrl,
                                    borderRadius: AppRadius.sm,
                                    placeholderIcon: Icons.album,
                                    placeholderIconSize: 24),
                              ),
                              if (isIncomplete)
                                Positioned(
                                  top: 4,
                                  right: 4,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 4, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: Colors.red.withAlpha(200),
                                      borderRadius: BorderRadius.circular(3),
                                    ),
                                    child: Text(
                                      '${completeness.local}/${completeness.total}',
                                      style: const TextStyle(
                                        fontSize: 9,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(album.title,
                            style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: AppColors.textPrimary),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center),
                      ],
                    ),
                  );
                },
              );
            });
          },
        );

    }
  }

  Widget _emptyResult() {
    return const Center(
      child: Text('검색 결과가 없습니다',
          style: TextStyle(color: AppColors.textSecondary)),
    );
  }
}


