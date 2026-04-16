import 'dart:convert';

import 'package:dio/dio.dart';

class PlexApiClient {
  final Dio _dio;
  final String baseUrl;
  final String token;

  PlexApiClient({required this.baseUrl, required this.token})
      : _dio = Dio(BaseOptions(
          baseUrl: baseUrl,
          headers: {
            'X-Plex-Token': token,
            'Accept': 'application/json',
          },
          // Plex 서버가 charset을 명시하지 않아 Latin-1로 디코딩되는 문제 방지
          responseType: ResponseType.bytes,
        ));

  Future<Map<String, dynamic>> get(String path) async {
    final response = await _dio.get<List<int>>(path);
    final body = utf8.decode(response.data!, allowMalformed: true);
    return jsonDecode(body) as Map<String, dynamic>;
  }

  String buildUrl(String path) {
    return '$baseUrl$path?X-Plex-Token=$token';
  }

  /// 재생 완료 보고 (viewCount 증가, lastViewedAt 갱신)
  Future<void> scrobble(String ratingKey) async {
    await _dio.get<List<int>>(
      '/:/scrobble?identifier=com.plexapp.plugins.library&key=$ratingKey',
    );
  }

  /// 앨범 상세에서 MusicBrainz ID 추출
  Future<String?> getMusicBrainzId(String albumId) async {
    final data = await get('/library/metadata/$albumId');
    final metadata = data['MediaContainer']['Metadata'] as List<dynamic>;
    final guids = metadata.first['Guid'] as List<dynamic>?;
    if (guids == null) return null;
    for (final g in guids) {
      final id = g['id'] as String?;
      if (id != null && id.startsWith('mbid://')) {
        return id.substring(7);
      }
    }
    return null;
  }
}
