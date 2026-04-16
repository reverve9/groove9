import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/track.dart';

class PlayHistoryService {
  final SupabaseClient _client;

  PlayHistoryService(this._client);

  /// 재생 기록 저장
  Future<void> recordPlay(PlexTrack track) async {
    await _client.from('play_history').insert({
      'user_id': _client.auth.currentUser!.id,
      'track_rating_key': track.ratingKey,
      'track_title': track.title,
      'artist_name': track.trackArtist,
      'album_title': track.albumTitle,
      'album_rating_key': track.parentRatingKey,
      'thumb': track.thumb,
      'duration': track.duration,
    });
  }

  /// 최근 재생 앨범 (중복 제거, 최신순)
  Future<List<({String albumRatingKey, String albumTitle, String artistName, String? thumb, DateTime playedAt})>>
      getRecentAlbums({int limit = 20}) async {
    final rows = await _client
        .from('play_history')
        .select('album_rating_key, album_title, artist_name, thumb, played_at')
        .eq('user_id', _client.auth.currentUser!.id)
        .order('played_at', ascending: false)
        .limit(200);

    // 앨범 중복 제거 (최신 기록만)
    final seen = <String>{};
    final results = <({String albumRatingKey, String albumTitle, String artistName, String? thumb, DateTime playedAt})>[];
    for (final row in rows) {
      final key = row['album_rating_key'] as String;
      if (seen.contains(key)) continue;
      seen.add(key);
      results.add((
        albumRatingKey: key,
        albumTitle: row['album_title'] as String,
        artistName: row['artist_name'] as String,
        thumb: row['thumb'] as String?,
        playedAt: DateTime.parse(row['played_at'] as String),
      ));
      if (results.length >= limit) break;
    }
    return results;
  }

  /// 자주 듣는 아티스트 (재생 횟수 집계)
  Future<List<({String artistName, String? thumb, int playCount})>>
      getTopArtists({int limit = 10}) async {
    final rows = await _client
        .from('play_history')
        .select('artist_name, thumb')
        .eq('user_id', _client.auth.currentUser!.id);

    final artistMap = <String, ({String? thumb, int count})>{};
    for (final row in rows) {
      final name = row['artist_name'] as String;
      final existing = artistMap[name];
      if (existing != null) {
        artistMap[name] = (thumb: existing.thumb ?? row['thumb'] as String?, count: existing.count + 1);
      } else {
        artistMap[name] = (thumb: row['thumb'] as String?, count: 1);
      }
    }

    final sorted = artistMap.entries.toList()
      ..sort((a, b) => b.value.count.compareTo(a.value.count));

    return sorted
        .take(limit)
        .map((e) => (
              artistName: e.key,
              thumb: e.value.thumb,
              playCount: e.value.count,
            ))
        .toList();
  }

  /// 자주 듣는 장르 (재생 앨범의 장르 빈도)
  Future<Map<String, int>> getTopGenreCounts() async {
    final rows = await _client
        .from('play_history')
        .select('genre')
        .eq('user_id', _client.auth.currentUser!.id)
        .not('genre', 'is', null);

    final genreCount = <String, int>{};
    for (final row in rows) {
      final genre = row['genre'] as String?;
      if (genre == null || genre.isEmpty) continue;
      genreCount[genre] = (genreCount[genre] ?? 0) + 1;
    }
    return genreCount;
  }
}
