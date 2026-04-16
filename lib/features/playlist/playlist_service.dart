import 'package:supabase_flutter/supabase_flutter.dart';

import '../../shared/models/track.dart';

class PlaylistInfo {
  final String id;
  final String name;
  final String? description;
  final int trackCount;
  final DateTime createdAt;

  const PlaylistInfo({
    required this.id,
    required this.name,
    this.description,
    required this.trackCount,
    required this.createdAt,
  });
}

class PlaylistTrackRow {
  final String trackRatingKey;
  final String trackTitle;
  final String artistName;
  final String albumTitle;
  final String? thumb;
  final int duration;
  final String streamKey;
  final int position;

  const PlaylistTrackRow({
    required this.trackRatingKey,
    required this.trackTitle,
    required this.artistName,
    required this.albumTitle,
    this.thumb,
    required this.duration,
    required this.streamKey,
    required this.position,
  });

  PlexTrack toPlexTrack() {
    return PlexTrack(
      ratingKey: trackRatingKey,
      parentRatingKey: '',
      grandparentRatingKey: '',
      title: trackTitle,
      artistName: artistName,
      albumTitle: albumTitle,
      index: position,
      duration: duration,
      thumb: thumb,
      streamKey: streamKey,
    );
  }
}

class PlaylistService {
  final SupabaseClient _client;

  PlaylistService(this._client);

  String get _userId => _client.auth.currentUser!.id;

  Future<List<PlaylistInfo>> getPlaylists() async {
    final data = await _client
        .from('playlists')
        .select()
        .eq('user_id', _userId)
        .order('created_at');

    final playlists = <PlaylistInfo>[];
    for (final row in data) {
      final countResult = await _client
          .from('playlist_tracks')
          .select('id')
          .eq('playlist_id', row['id']);

      playlists.add(PlaylistInfo(
        id: row['id'],
        name: row['name'],
        description: row['description'],
        trackCount: countResult.length,
        createdAt: DateTime.parse(row['created_at']),
      ));
    }
    return playlists;
  }

  Future<PlaylistInfo> createPlaylist(String name, {String? description}) async {
    final data = await _client.from('playlists').insert({
      'user_id': _userId,
      'name': name,
      'description': description,
    }).select().single();

    return PlaylistInfo(
      id: data['id'],
      name: data['name'],
      description: data['description'],
      trackCount: 0,
      createdAt: DateTime.parse(data['created_at']),
    );
  }

  Future<void> renamePlaylist(String playlistId, String name) async {
    await _client
        .from('playlists')
        .update({'name': name})
        .eq('id', playlistId);
  }

  Future<void> deletePlaylist(String playlistId) async {
    await _client.from('playlists').delete().eq('id', playlistId);
  }

  Future<List<PlexTrack>> getPlaylistTracks(String playlistId) async {
    final data = await _client
        .from('playlist_tracks')
        .select()
        .eq('playlist_id', playlistId)
        .order('position');

    return data.map((row) {
      return PlaylistTrackRow(
        trackRatingKey: row['track_rating_key'],
        trackTitle: row['track_title'],
        artistName: row['artist_name'],
        albumTitle: row['album_title'],
        thumb: row['thumb'],
        duration: row['duration'],
        streamKey: row['stream_key'],
        position: row['position'],
      ).toPlexTrack();
    }).toList();
  }

  Future<void> addTrackToPlaylist(String playlistId, PlexTrack track) async {
    final countResult = await _client
        .from('playlist_tracks')
        .select('id')
        .eq('playlist_id', playlistId);

    await _client.from('playlist_tracks').upsert({
      'playlist_id': playlistId,
      'track_rating_key': track.ratingKey,
      'track_title': track.title,
      'artist_name': track.trackArtist,
      'album_title': track.albumTitle,
      'thumb': track.thumb,
      'duration': track.duration,
      'stream_key': track.streamKey,
      'position': countResult.length,
    });
  }

  Future<void> removeTrackFromPlaylist(
      String playlistId, String trackRatingKey) async {
    await _client
        .from('playlist_tracks')
        .delete()
        .eq('playlist_id', playlistId)
        .eq('track_rating_key', trackRatingKey);
  }
}
