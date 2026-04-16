import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'hidden_items_service.dart';
import 'musicbrainz_service.dart';
import 'play_history_service.dart';
export 'musicbrainz_service.dart' show MbTrack;

import '../models/artist.dart';
import '../models/album.dart';
import '../models/genre.dart';
import '../models/track.dart';
import 'plex_api_client.dart';
import 'plex_service.dart';
import 'real_plex_service.dart';

/// Supabase app_config에서 Plex 설정을 가져오는 provider
final plexConfigProvider = FutureProvider<({String baseUrl, String token})>((ref) async {
  final supabase = Supabase.instance.client;
  final rows = await supabase.from('app_config').select().inFilter('key', ['plex_base_url', 'plex_token']);
  final map = {for (final r in rows) r['key'] as String: r['value'] as String};
  return (baseUrl: map['plex_base_url']!, token: map['plex_token']!);
});

final plexServiceProvider = Provider<PlexService>((ref) {
  final config = ref.watch(plexConfigProvider).valueOrNull;
  final baseUrl = config?.baseUrl ?? dotenv.env['PLEX_BASE_URL']!;
  final token = config?.token ?? dotenv.env['PLEX_TOKEN']!;
  final client = PlexApiClient(baseUrl: baseUrl, token: token);
  return RealPlexService(client);
});

final artistsProvider = FutureProvider<List<PlexArtist>>((ref) {
  return ref.watch(plexServiceProvider).getArtists();
});

final albumsProvider =
    FutureProvider.family<List<PlexAlbum>, String>((ref, artistId) {
  return ref.watch(plexServiceProvider).getAlbums(artistId);
});

final tracksProvider =
    FutureProvider.family<List<PlexTrack>, String>((ref, albumId) {
  return ref.watch(plexServiceProvider).getTracks(albumId);
});

final searchTracksProvider =
    FutureProvider.family<List<PlexTrack>, String>((ref, query) {
  return ref.watch(plexServiceProvider).searchTracks(query);
});

final genresProvider = FutureProvider<List<PlexGenre>>((ref) {
  return ref.watch(plexServiceProvider).getGenres();
});

final artistsByGenreProvider =
    FutureProvider.family<List<PlexArtist>, String>((ref, genreId) {
  return ref.watch(plexServiceProvider).getArtistsByGenre(genreId);
});

final albumsByGenreProvider =
    FutureProvider.family<List<PlexAlbum>, String>((ref, genreId) {
  return ref.watch(plexServiceProvider).getAlbumsByGenre(genreId);
});

final albumDetailProvider =
    FutureProvider.family<PlexAlbum, String>((ref, albumId) {
  return ref.watch(plexServiceProvider).getAlbumDetail(albumId);
});

final musicBrainzServiceProvider = Provider<MusicBrainzService>((ref) {
  return MusicBrainzService();
});

final musicBrainzIdProvider =
    FutureProvider.family<String?, String>((ref, albumId) {
  return ref.watch(plexServiceProvider).getMusicBrainzId(albumId);
});

final mbTracklistProvider =
    FutureProvider.family<List<MbTrack>, String>((ref, mbid) {
  return ref.watch(musicBrainzServiceProvider).getFullTracklist(mbid);
});

/// 앨범명+아티스트명으로 MusicBrainz 검색 → 트랙리스트
final mbSearchTracklistProvider = FutureProvider.family<List<MbTrack>,
    ({String albumTitle, String artistName})>((ref, params) {
  return ref
      .watch(musicBrainzServiceProvider)
      .searchAndGetTracklist(params.albumTitle, params.artistName);
});

/// 앨범의 incomplete 상태 캐시 (albumId → {localCount, totalCount})
final albumCompletenessProvider =
    StateProvider<Map<String, ({int local, int total})>>((ref) => {});

final allAlbumsProvider = FutureProvider<List<PlexAlbum>>((ref) {
  return ref.watch(plexServiceProvider).getAllAlbums();
});

final allTracksProvider = FutureProvider<List<PlexTrack>>((ref) {
  return ref.watch(plexServiceProvider).getAllTracks();
});

final tracksByGenreProvider =
    FutureProvider.family<List<PlexTrack>, String>((ref, genreId) {
  return ref.watch(plexServiceProvider).getTracksByGenre(genreId);
});

// ─── 재생 기록 + 추천 탭 providers ──────────────────────────────

final playHistoryServiceProvider = Provider<PlayHistoryService>((ref) {
  return PlayHistoryService(Supabase.instance.client);
});

final hiddenItemsServiceProvider = Provider<HiddenItemsService>((ref) {
  return HiddenItemsService(Supabase.instance.client);
});

final hiddenArtistKeysProvider = FutureProvider<Set<String>>((ref) {
  return ref.watch(hiddenItemsServiceProvider).getHiddenArtistKeys();
});

final hiddenAlbumKeysProvider = FutureProvider<Set<String>>((ref) {
  return ref.watch(hiddenItemsServiceProvider).getHiddenAlbumKeys();
});

final recentlyPlayedAlbumsProvider = FutureProvider<
    List<
        ({
          String albumRatingKey,
          String albumTitle,
          String artistName,
          String? thumb,
          DateTime playedAt
        })>>((ref) {
  return ref.watch(playHistoryServiceProvider).getRecentAlbums(limit: 20);
});

final mostPlayedArtistsProvider = FutureProvider<
    List<({String artistId, String artistName, String? thumb, int playCount})>>(
    (ref) async {
  final topArtists =
      await ref.watch(playHistoryServiceProvider).getTopArtists(limit: 10);
  final allArtists = await ref.watch(artistsProvider.future);

  // 이름 → ratingKey 매핑
  final nameToKey = <String, String>{};
  for (final a in allArtists) {
    nameToKey[a.title] = a.ratingKey;
  }

  return topArtists
      .map((a) => (
            artistId: nameToKey[a.artistName] ?? '',
            artistName: a.artistName,
            thumb: a.thumb,
            playCount: a.playCount,
          ))
      .toList();
});

/// 재생 기록 앨범의 장르 빈도 (캐시된 앨범 데이터와 교차 참조)
final playedGenreCountsProvider = FutureProvider<Map<String, int>>((ref) async {
  final history = ref.watch(playHistoryServiceProvider);
  final recentAlbums = await history.getRecentAlbums(limit: 200);
  final allAlbums = await ref.watch(allAlbumsProvider.future);

  final albumGenreMap = <String, List<String>>{
    for (final a in allAlbums) a.ratingKey: a.genres,
  };

  final genreCount = <String, int>{};
  for (final played in recentAlbums) {
    final genres = albumGenreMap[played.albumRatingKey] ?? [];
    for (final g in genres) {
      genreCount[g] = (genreCount[g] ?? 0) + 1;
    }
  }
  return genreCount;
});

final genreMixProvider = FutureProvider<
    List<({String genreTitle, String genreId, List<PlexAlbum> albums})>>(
    (ref) async {
  final plex = ref.watch(plexServiceProvider);
  final genreCount = await ref.watch(playedGenreCountsProvider.future);
  final genres = await plex.getGenres();

  final topGenreNames = (genreCount.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value)))
      .take(5)
      .map((e) => e.key)
      .toList();

  final genreIdMap = {for (final g in genres) g.title: g.id};

  final results =
      <({String genreTitle, String genreId, List<PlexAlbum> albums})>[];
  for (final name in topGenreNames) {
    final id = genreIdMap[name];
    if (id == null) continue;
    final albums = await plex.getAlbumsByGenre(id);
    final shuffled = [...albums]..shuffle();
    results.add((
      genreTitle: name,
      genreId: id,
      albums: shuffled.take(10).toList()
    ));
  }

  return results;
});
