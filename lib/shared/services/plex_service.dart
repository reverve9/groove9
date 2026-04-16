import '../models/artist.dart';
import '../models/album.dart';
import '../models/genre.dart';
import '../models/track.dart';

abstract class PlexService {
  Future<List<PlexArtist>> getArtists();
  Future<List<PlexAlbum>> getAlbums(String artistId);
  Future<List<PlexAlbum>> getAllAlbums();
  Future<List<PlexTrack>> getTracks(String albumId);
  Future<List<PlexArtist>> searchArtists(String query, {String? genreId});
  Future<List<PlexAlbum>> searchAlbums(String query, {String? genreId});
  Future<List<PlexTrack>> searchTracks(String query, {String? genreId});
  Future<List<PlexGenre>> getGenres();
  Future<List<PlexArtist>> getArtistsByGenre(String genreId);
  Future<List<PlexAlbum>> getAlbumsByGenre(String genreId);
  Future<PlexAlbum> getAlbumDetail(String albumId);
  Future<List<PlexTrack>> getAllTracks();
  Future<List<PlexTrack>> getTracksByGenre(String genreId);
  Future<String?> getMusicBrainzId(String albumId);
  Future<void> scrobble(String ratingKey);
  Future<List<PlexAlbum>> getRecentlyPlayedAlbums({int limit = 20});
  Future<List<PlexTrack>> getMostPlayedTracks({int limit = 500});
  String getStreamUrl(String trackKey);
  String getArtworkUrl(String thumb);
}
