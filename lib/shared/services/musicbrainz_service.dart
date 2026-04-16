import 'dart:convert';

import 'package:dio/dio.dart';

class MbTrack {
  final int position;
  final String title;
  final int? durationMs;

  const MbTrack({
    required this.position,
    required this.title,
    this.durationMs,
  });

  String get durationFormatted {
    if (durationMs == null) return '-:--';
    final totalSeconds = durationMs! ~/ 1000;
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }
}

class MusicBrainzService {
  final Dio _dio = Dio(BaseOptions(
    baseUrl: 'https://musicbrainz.org/ws/2',
    headers: {
      'User-Agent': 'Groove9/1.0 (personal music app)',
      'Accept': 'application/json',
    },
    responseType: ResponseType.bytes,
  ));

  final Map<String, List<MbTrack>> _cache = {};

  Future<List<MbTrack>> getFullTracklist(String mbid) async {
    if (_cache.containsKey(mbid)) return _cache[mbid]!;

    try {
      final response =
          await _dio.get<List<int>>('/release/$mbid', queryParameters: {
        'inc': 'recordings',
        'fmt': 'json',
      });

      final body = utf8.decode(response.data!);
      final data = jsonDecode(body) as Map<String, dynamic>;
      final tracks = _parseTracks(data);

      _cache[mbid] = tracks;
      return tracks;
    } catch (_) {
      return [];
    }
  }

  /// 앨범명 + 아티스트명으로 MusicBrainz 검색 → 전체 트랙리스트 반환
  Future<List<MbTrack>> searchAndGetTracklist(
      String albumTitle, String artistName) async {
    final cacheKey = '$artistName::$albumTitle';
    if (_cache.containsKey(cacheKey)) return _cache[cacheKey]!;

    try {
      // 1단계: release 검색
      final query = 'release:"$albumTitle" AND artist:"$artistName"';
      final searchResponse =
          await _dio.get<List<int>>('/release', queryParameters: {
        'query': query,
        'fmt': 'json',
        'limit': 5,
      });

      final searchBody = utf8.decode(searchResponse.data!);
      final searchData = jsonDecode(searchBody) as Map<String, dynamic>;
      final releases = searchData['releases'] as List<dynamic>?;
      if (releases == null || releases.isEmpty) return [];

      // score가 가장 높은 release 선택
      final best = releases.first;
      final mbid = best['id'] as String;

      // 2단계: 해당 release의 전체 트랙리스트 조회
      return getFullTracklist(mbid);
    } catch (_) {
      return [];
    }
  }

  List<MbTrack> _parseTracks(Map<String, dynamic> data) {
    final tracks = <MbTrack>[];
    for (final medium in data['media'] as List<dynamic>) {
      for (final track in medium['tracks'] as List<dynamic>) {
        tracks.add(MbTrack(
          position: track['position'] as int,
          title: track['title'] as String,
          durationMs: track['length'] as int?,
        ));
      }
    }
    return tracks;
  }
}
