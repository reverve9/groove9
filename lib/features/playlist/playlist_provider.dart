import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../shared/models/track.dart';
import 'playlist_service.dart';

final playlistServiceProvider = Provider<PlaylistService>((ref) {
  return PlaylistService(Supabase.instance.client);
});

final playlistsProvider = FutureProvider<List<PlaylistInfo>>((ref) {
  return ref.watch(playlistServiceProvider).getPlaylists();
});

final playlistTracksProvider =
    FutureProvider.family<List<PlexTrack>, String>((ref, playlistId) {
  return ref.watch(playlistServiceProvider).getPlaylistTracks(playlistId);
});
