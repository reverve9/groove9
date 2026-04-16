import '../models/artist.dart';
import '../models/album.dart';
import '../models/genre.dart';
import '../models/track.dart';
import 'plex_api_client.dart';
import 'plex_service.dart';

class RealPlexService implements PlexService {
  final PlexApiClient _client;
  String? _musicSectionId;

  RealPlexService(this._client);

  Future<String> _getMusicSectionId() async {
    if (_musicSectionId != null) return _musicSectionId!;

    final data = await _client.get('/library/sections');
    final directories = data['MediaContainer']['Directory'] as List<dynamic>;
    final musicSection = directories.firstWhere(
      (d) => d['type'] == 'artist',
      orElse: () => throw Exception('Music 라이브러리를 찾을 수 없습니다'),
    );
    _musicSectionId = musicSection['key'] as String;
    return _musicSectionId!;
  }

  @override
  Future<List<PlexArtist>> getArtists() async {
    final sectionId = await _getMusicSectionId();
    final data = await _client.get('/library/sections/$sectionId/all?type=8&sort=titleSort');
    final metadata =
        data['MediaContainer']['Metadata'] as List<dynamic>? ?? [];
    return metadata
        .map((json) => PlexArtist.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<List<PlexAlbum>> getAlbums(String artistId) async {
    final data = await _client.get('/library/metadata/$artistId/children');
    final metadata =
        data['MediaContainer']['Metadata'] as List<dynamic>? ?? [];
    return metadata
        .map((json) => PlexAlbum.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<List<PlexAlbum>> getAllAlbums() async {
    final sectionId = await _getMusicSectionId();
    final data = await _client.get('/library/sections/$sectionId/all?type=9&sort=titleSort');
    final metadata =
        data['MediaContainer']['Metadata'] as List<dynamic>? ?? [];
    return metadata
        .map((json) => PlexAlbum.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<List<PlexTrack>> getTracks(String albumId) async {
    final data = await _client.get('/library/metadata/$albumId/children');
    final metadata =
        data['MediaContainer']['Metadata'] as List<dynamic>? ?? [];
    return metadata
        .map((json) => PlexTrack.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<List<PlexArtist>> searchArtists(String query, {String? genreId}) async {
    final sectionId = await _getMusicSectionId();
    final encoded = Uri.encodeQueryComponent(query);
    var url = '/library/sections/$sectionId/all?type=8&title=$encoded&sort=titleSort';
    if (genreId != null) url += '&genre=$genreId';
    final data = await _client.get(url);
    final metadata = data['MediaContainer']['Metadata'] as List<dynamic>? ?? [];
    return metadata.map((json) => PlexArtist.fromJson(json as Map<String, dynamic>)).toList();
  }

  @override
  Future<List<PlexAlbum>> searchAlbums(String query, {String? genreId}) async {
    final sectionId = await _getMusicSectionId();
    final encoded = Uri.encodeQueryComponent(query);
    var url = '/library/sections/$sectionId/all?type=9&title=$encoded&sort=titleSort';
    if (genreId != null) url += '&genre=$genreId';
    final data = await _client.get(url);
    final metadata = data['MediaContainer']['Metadata'] as List<dynamic>? ?? [];
    return metadata.map((json) => PlexAlbum.fromJson(json as Map<String, dynamic>)).toList();
  }

  @override
  Future<List<PlexTrack>> searchTracks(String query, {String? genreId}) async {
    final sectionId = await _getMusicSectionId();
    final encoded = Uri.encodeQueryComponent(query);
    var url = '/library/sections/$sectionId/all?type=10&title=$encoded&sort=titleSort';
    if (genreId != null) url += '&genre=$genreId';
    final data = await _client.get(url);
    final metadata = data['MediaContainer']['Metadata'] as List<dynamic>? ?? [];
    return metadata.map((json) => PlexTrack.fromJson(json as Map<String, dynamic>)).toList();
  }

  @override
  Future<List<PlexGenre>> getGenres() async {
    final sectionId = await _getMusicSectionId();
    final data = await _client.get('/library/sections/$sectionId/genre');
    final directories =
        data['MediaContainer']['Directory'] as List<dynamic>? ?? [];
    return directories
        .map((json) => PlexGenre.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<List<PlexArtist>> getArtistsByGenre(String genreId) async {
    final sectionId = await _getMusicSectionId();
    final data = await _client
        .get('/library/sections/$sectionId/all?type=8&genre=$genreId&sort=titleSort');
    final metadata =
        data['MediaContainer']['Metadata'] as List<dynamic>? ?? [];
    return metadata
        .map((json) => PlexArtist.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<List<PlexAlbum>> getAlbumsByGenre(String genreId) async {
    final sectionId = await _getMusicSectionId();
    final data = await _client
        .get('/library/sections/$sectionId/all?type=9&genre=$genreId&sort=titleSort');
    final metadata =
        data['MediaContainer']['Metadata'] as List<dynamic>? ?? [];
    return metadata
        .map((json) => PlexAlbum.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<PlexAlbum> getAlbumDetail(String albumId) async {
    final data = await _client.get('/library/metadata/$albumId');
    final metadata = data['MediaContainer']['Metadata'] as List<dynamic>;
    return PlexAlbum.fromJson(metadata.first as Map<String, dynamic>);
  }

  @override
  Future<List<PlexTrack>> getAllTracks() async {
    final sectionId = await _getMusicSectionId();
    final data = await _client.get('/library/sections/$sectionId/all?type=10&sort=titleSort');
    final metadata =
        data['MediaContainer']['Metadata'] as List<dynamic>? ?? [];
    return metadata
        .map((json) => PlexTrack.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<List<PlexTrack>> getTracksByGenre(String genreId) async {
    final sectionId = await _getMusicSectionId();
    final data = await _client
        .get('/library/sections/$sectionId/all?type=10&genre=$genreId&sort=titleSort');
    final metadata =
        data['MediaContainer']['Metadata'] as List<dynamic>? ?? [];
    return metadata
        .map((json) => PlexTrack.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<void> scrobble(String ratingKey) {
    return _client.scrobble(ratingKey);
  }

  @override
  Future<List<PlexAlbum>> getRecentlyPlayedAlbums({int limit = 20}) async {
    final sectionId = await _getMusicSectionId();
    final data = await _client.get(
        '/library/sections/$sectionId/all?type=9&sort=lastViewedAt:desc'
        '&X-Plex-Container-Start=0&X-Plex-Container-Size=$limit');
    final metadata =
        data['MediaContainer']['Metadata'] as List<dynamic>? ?? [];
    return metadata
        .map((json) => PlexAlbum.fromJson(json as Map<String, dynamic>))
        .where((album) => album.lastViewedAt != null)
        .toList();
  }

  @override
  Future<List<PlexTrack>> getMostPlayedTracks({int limit = 500}) async {
    final sectionId = await _getMusicSectionId();
    final data = await _client.get(
        '/library/sections/$sectionId/all?type=10&sort=viewCount:desc'
        '&X-Plex-Container-Start=0&X-Plex-Container-Size=$limit');
    final metadata =
        data['MediaContainer']['Metadata'] as List<dynamic>? ?? [];
    return metadata
        .map((json) => PlexTrack.fromJson(json as Map<String, dynamic>))
        .where((track) => (track.viewCount ?? 0) > 0)
        .toList();
  }

  @override
  Future<String?> getMusicBrainzId(String albumId) {
    return _client.getMusicBrainzId(albumId);
  }

  @override
  String getStreamUrl(String trackKey) {
    return _client.buildUrl(trackKey);
  }

  @override
  String getArtworkUrl(String thumb) {
    return _client.buildUrl(thumb);
  }
}
