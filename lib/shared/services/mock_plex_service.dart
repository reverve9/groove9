import '../models/artist.dart';
import '../models/album.dart';
import '../models/genre.dart';
import '../models/track.dart';
import 'plex_service.dart';

class MockPlexService implements PlexService {
  static const _artists = [
    {
      'ratingKey': '1',
      'title': '이하이',
      'thumb': '/library/metadata/1/thumb',
      'summary': '대한민국 R&B/소울 싱어송라이터',
      'genre': [
        {'tag': 'R&B'},
        {'tag': 'Soul'},
      ],
    },
    {
      'ratingKey': '2',
      'title': 'Radiohead',
      'thumb': '/library/metadata/2/thumb',
      'summary': 'English rock band from Abingdon',
      'genre': [
        {'tag': 'Alternative Rock'},
        {'tag': 'Art Rock'},
      ],
    },
    {
      'ratingKey': '3',
      'title': '넬 (Nell)',
      'thumb': '/library/metadata/3/thumb',
      'summary': '한국 얼터너티브 록 밴드',
      'genre': [
        {'tag': 'Alternative Rock'},
        {'tag': 'Indie'},
      ],
    },
    {
      'ratingKey': '4',
      'title': 'Nujabes',
      'thumb': '/library/metadata/4/thumb',
      'summary': 'Japanese hip-hop producer and DJ',
      'genre': [
        {'tag': 'Jazz Hip-Hop'},
        {'tag': 'Lo-Fi'},
      ],
    },
    {
      'ratingKey': '5',
      'title': '혁오 (Hyukoh)',
      'thumb': '/library/metadata/5/thumb',
      'summary': '한국 인디 록 밴드',
      'genre': [
        {'tag': 'Indie Rock'},
        {'tag': 'Psychedelic'},
      ],
    },
  ];

  static const _albums = [
    // 이하이
    {
      'ratingKey': '10',
      'parentRatingKey': '1',
      'title': '4 ONLY',
      'thumb': '/library/metadata/10/thumb',
      'year': 2021,
      'leafCount': 4,
    },
    {
      'ratingKey': '11',
      'parentRatingKey': '1',
      'title': 'SEOULITE',
      'thumb': '/library/metadata/11/thumb',
      'year': 2016,
      'leafCount': 5,
    },
    // Radiohead
    {
      'ratingKey': '20',
      'parentRatingKey': '2',
      'title': 'OK Computer',
      'thumb': '/library/metadata/20/thumb',
      'year': 1997,
      'leafCount': 4,
    },
    {
      'ratingKey': '21',
      'parentRatingKey': '2',
      'title': 'In Rainbows',
      'thumb': '/library/metadata/21/thumb',
      'year': 2007,
      'leafCount': 3,
    },
    // 넬
    {
      'ratingKey': '30',
      'parentRatingKey': '3',
      'title': 'Slip Away',
      'thumb': '/library/metadata/30/thumb',
      'year': 2012,
      'leafCount': 4,
    },
    {
      'ratingKey': '31',
      'parentRatingKey': '3',
      'title': 'Newton\'s Apple',
      'thumb': '/library/metadata/31/thumb',
      'year': 2014,
      'leafCount': 3,
    },
    // Nujabes
    {
      'ratingKey': '40',
      'parentRatingKey': '4',
      'title': 'Metaphorical Music',
      'thumb': '/library/metadata/40/thumb',
      'year': 2003,
      'leafCount': 3,
    },
    {
      'ratingKey': '41',
      'parentRatingKey': '4',
      'title': 'Modal Soul',
      'thumb': '/library/metadata/41/thumb',
      'year': 2005,
      'leafCount': 3,
    },
    // 혁오
    {
      'ratingKey': '50',
      'parentRatingKey': '5',
      'title': '23',
      'thumb': '/library/metadata/50/thumb',
      'year': 2017,
      'leafCount': 3,
    },
    {
      'ratingKey': '51',
      'parentRatingKey': '5',
      'title': 'through love',
      'thumb': '/library/metadata/51/thumb',
      'year': 2020,
      'leafCount': 3,
    },
  ];

  static const _tracks = [
    // 이하이 - 4 ONLY
    {
      'ratingKey': '100',
      'parentRatingKey': '10',
      'grandparentRatingKey': '1',
      'title': 'ONLY',
      'grandparentTitle': '이하이',
      'parentTitle': '4 ONLY',
      'index': 1,
      'duration': 213000,
      'thumb': '/library/metadata/10/thumb',
      'Media': [{'Part': [{'key': '/library/parts/100/file.mp3'}]}],
    },
    {
      'ratingKey': '101',
      'parentRatingKey': '10',
      'grandparentRatingKey': '1',
      'title': 'Red Lipstick',
      'grandparentTitle': '이하이',
      'parentTitle': '4 ONLY',
      'index': 2,
      'duration': 198000,
      'thumb': '/library/metadata/10/thumb',
      'Media': [{'Part': [{'key': '/library/parts/101/file.mp3'}]}],
    },
    {
      'ratingKey': '102',
      'parentRatingKey': '10',
      'grandparentRatingKey': '1',
      'title': 'Savior',
      'grandparentTitle': '이하이',
      'parentTitle': '4 ONLY',
      'index': 3,
      'duration': 225000,
      'thumb': '/library/metadata/10/thumb',
      'Media': [{'Part': [{'key': '/library/parts/102/file.mp3'}]}],
    },
    {
      'ratingKey': '103',
      'parentRatingKey': '10',
      'grandparentRatingKey': '1',
      'title': 'For You',
      'grandparentTitle': '이하이',
      'parentTitle': '4 ONLY',
      'index': 4,
      'duration': 240000,
      'thumb': '/library/metadata/10/thumb',
      'Media': [{'Part': [{'key': '/library/parts/103/file.mp3'}]}],
    },
    // 이하이 - SEOULITE
    {
      'ratingKey': '110',
      'parentRatingKey': '11',
      'grandparentRatingKey': '1',
      'title': '한숨',
      'grandparentTitle': '이하이',
      'parentTitle': 'SEOULITE',
      'index': 1,
      'duration': 257000,
      'thumb': '/library/metadata/11/thumb',
      'Media': [{'Part': [{'key': '/library/parts/110/file.mp3'}]}],
    },
    {
      'ratingKey': '111',
      'parentRatingKey': '11',
      'grandparentRatingKey': '1',
      'title': 'HOLD MY HAND',
      'grandparentTitle': '이하이',
      'parentTitle': 'SEOULITE',
      'index': 2,
      'duration': 210000,
      'thumb': '/library/metadata/11/thumb',
      'Media': [{'Part': [{'key': '/library/parts/111/file.mp3'}]}],
    },
    {
      'ratingKey': '112',
      'parentRatingKey': '11',
      'grandparentRatingKey': '1',
      'title': 'My Star',
      'grandparentTitle': '이하이',
      'parentTitle': 'SEOULITE',
      'index': 3,
      'duration': 232000,
      'thumb': '/library/metadata/11/thumb',
      'Media': [{'Part': [{'key': '/library/parts/112/file.mp3'}]}],
    },
    {
      'ratingKey': '113',
      'parentRatingKey': '11',
      'grandparentRatingKey': '1',
      'title': 'World Tour',
      'grandparentTitle': '이하이',
      'parentTitle': 'SEOULITE',
      'index': 4,
      'duration': 195000,
      'thumb': '/library/metadata/11/thumb',
      'Media': [{'Part': [{'key': '/library/parts/113/file.mp3'}]}],
    },
    {
      'ratingKey': '114',
      'parentRatingKey': '11',
      'grandparentRatingKey': '1',
      'title': 'Fxxk Wit Us',
      'grandparentTitle': '이하이',
      'parentTitle': 'SEOULITE',
      'index': 5,
      'duration': 188000,
      'thumb': '/library/metadata/11/thumb',
      'Media': [{'Part': [{'key': '/library/parts/114/file.mp3'}]}],
    },
    // Radiohead - OK Computer
    {
      'ratingKey': '200',
      'parentRatingKey': '20',
      'grandparentRatingKey': '2',
      'title': 'Paranoid Android',
      'grandparentTitle': 'Radiohead',
      'parentTitle': 'OK Computer',
      'index': 1,
      'duration': 383000,
      'thumb': '/library/metadata/20/thumb',
      'Media': [{'Part': [{'key': '/library/parts/200/file.mp3'}]}],
    },
    {
      'ratingKey': '201',
      'parentRatingKey': '20',
      'grandparentRatingKey': '2',
      'title': 'Karma Police',
      'grandparentTitle': 'Radiohead',
      'parentTitle': 'OK Computer',
      'index': 2,
      'duration': 264000,
      'thumb': '/library/metadata/20/thumb',
      'Media': [{'Part': [{'key': '/library/parts/201/file.mp3'}]}],
    },
    {
      'ratingKey': '202',
      'parentRatingKey': '20',
      'grandparentRatingKey': '2',
      'title': 'No Surprises',
      'grandparentTitle': 'Radiohead',
      'parentTitle': 'OK Computer',
      'index': 3,
      'duration': 229000,
      'thumb': '/library/metadata/20/thumb',
      'Media': [{'Part': [{'key': '/library/parts/202/file.mp3'}]}],
    },
    {
      'ratingKey': '203',
      'parentRatingKey': '20',
      'grandparentRatingKey': '2',
      'title': 'Lucky',
      'grandparentTitle': 'Radiohead',
      'parentTitle': 'OK Computer',
      'index': 4,
      'duration': 263000,
      'thumb': '/library/metadata/20/thumb',
      'Media': [{'Part': [{'key': '/library/parts/203/file.mp3'}]}],
    },
    // Radiohead - In Rainbows
    {
      'ratingKey': '210',
      'parentRatingKey': '21',
      'grandparentRatingKey': '2',
      'title': 'Reckoner',
      'grandparentTitle': 'Radiohead',
      'parentTitle': 'In Rainbows',
      'index': 1,
      'duration': 290000,
      'thumb': '/library/metadata/21/thumb',
      'Media': [{'Part': [{'key': '/library/parts/210/file.mp3'}]}],
    },
    {
      'ratingKey': '211',
      'parentRatingKey': '21',
      'grandparentRatingKey': '2',
      'title': 'Nude',
      'grandparentTitle': 'Radiohead',
      'parentTitle': 'In Rainbows',
      'index': 2,
      'duration': 268000,
      'thumb': '/library/metadata/21/thumb',
      'Media': [{'Part': [{'key': '/library/parts/211/file.mp3'}]}],
    },
    {
      'ratingKey': '212',
      'parentRatingKey': '21',
      'grandparentRatingKey': '2',
      'title': 'All I Need',
      'grandparentTitle': 'Radiohead',
      'parentTitle': 'In Rainbows',
      'index': 3,
      'duration': 227000,
      'thumb': '/library/metadata/21/thumb',
      'Media': [{'Part': [{'key': '/library/parts/212/file.mp3'}]}],
    },
    // 넬 - Slip Away
    {
      'ratingKey': '300',
      'parentRatingKey': '30',
      'grandparentRatingKey': '3',
      'title': '기억을 걷는 시간',
      'grandparentTitle': '넬 (Nell)',
      'parentTitle': 'Slip Away',
      'index': 1,
      'duration': 275000,
      'thumb': '/library/metadata/30/thumb',
      'Media': [{'Part': [{'key': '/library/parts/300/file.mp3'}]}],
    },
    {
      'ratingKey': '301',
      'parentRatingKey': '30',
      'grandparentRatingKey': '3',
      'title': 'White Night',
      'grandparentTitle': '넬 (Nell)',
      'parentTitle': 'Slip Away',
      'index': 2,
      'duration': 248000,
      'thumb': '/library/metadata/30/thumb',
      'Media': [{'Part': [{'key': '/library/parts/301/file.mp3'}]}],
    },
    {
      'ratingKey': '302',
      'parentRatingKey': '30',
      'grandparentRatingKey': '3',
      'title': 'Ocean of Light',
      'grandparentTitle': '넬 (Nell)',
      'parentTitle': 'Slip Away',
      'index': 3,
      'duration': 260000,
      'thumb': '/library/metadata/30/thumb',
      'Media': [{'Part': [{'key': '/library/parts/302/file.mp3'}]}],
    },
    {
      'ratingKey': '303',
      'parentRatingKey': '30',
      'grandparentRatingKey': '3',
      'title': 'Slip Away',
      'grandparentTitle': '넬 (Nell)',
      'parentTitle': 'Slip Away',
      'index': 4,
      'duration': 285000,
      'thumb': '/library/metadata/30/thumb',
      'Media': [{'Part': [{'key': '/library/parts/303/file.mp3'}]}],
    },
    // 넬 - Newton's Apple
    {
      'ratingKey': '310',
      'parentRatingKey': '31',
      'grandparentRatingKey': '3',
      'title': 'Green Nocturne',
      'grandparentTitle': '넬 (Nell)',
      'parentTitle': "Newton's Apple",
      'index': 1,
      'duration': 242000,
      'thumb': '/library/metadata/31/thumb',
      'Media': [{'Part': [{'key': '/library/parts/310/file.mp3'}]}],
    },
    {
      'ratingKey': '311',
      'parentRatingKey': '31',
      'grandparentRatingKey': '3',
      'title': 'Lost in Perspective',
      'grandparentTitle': '넬 (Nell)',
      'parentTitle': "Newton's Apple",
      'index': 2,
      'duration': 230000,
      'thumb': '/library/metadata/31/thumb',
      'Media': [{'Part': [{'key': '/library/parts/311/file.mp3'}]}],
    },
    {
      'ratingKey': '312',
      'parentRatingKey': '31',
      'grandparentRatingKey': '3',
      'title': 'Time Spent Walking Through Memories',
      'grandparentTitle': '넬 (Nell)',
      'parentTitle': "Newton's Apple",
      'index': 3,
      'duration': 267000,
      'thumb': '/library/metadata/31/thumb',
      'Media': [{'Part': [{'key': '/library/parts/312/file.mp3'}]}],
    },
    // Nujabes - Metaphorical Music
    {
      'ratingKey': '400',
      'parentRatingKey': '40',
      'grandparentRatingKey': '4',
      'title': 'Blessing It',
      'grandparentTitle': 'Nujabes',
      'parentTitle': 'Metaphorical Music',
      'index': 1,
      'duration': 312000,
      'thumb': '/library/metadata/40/thumb',
      'Media': [{'Part': [{'key': '/library/parts/400/file.mp3'}]}],
    },
    {
      'ratingKey': '401',
      'parentRatingKey': '40',
      'grandparentRatingKey': '4',
      'title': 'Kumomi',
      'grandparentTitle': 'Nujabes',
      'parentTitle': 'Metaphorical Music',
      'index': 2,
      'duration': 285000,
      'thumb': '/library/metadata/40/thumb',
      'Media': [{'Part': [{'key': '/library/parts/401/file.mp3'}]}],
    },
    {
      'ratingKey': '402',
      'parentRatingKey': '40',
      'grandparentRatingKey': '4',
      'title': 'Lady Brown',
      'grandparentTitle': 'Nujabes',
      'parentTitle': 'Metaphorical Music',
      'index': 3,
      'duration': 258000,
      'thumb': '/library/metadata/40/thumb',
      'Media': [{'Part': [{'key': '/library/parts/402/file.mp3'}]}],
    },
    // Nujabes - Modal Soul
    {
      'ratingKey': '410',
      'parentRatingKey': '41',
      'grandparentRatingKey': '4',
      'title': 'Feather',
      'grandparentTitle': 'Nujabes',
      'parentTitle': 'Modal Soul',
      'index': 1,
      'duration': 330000,
      'thumb': '/library/metadata/41/thumb',
      'Media': [{'Part': [{'key': '/library/parts/410/file.mp3'}]}],
    },
    {
      'ratingKey': '411',
      'parentRatingKey': '41',
      'grandparentRatingKey': '4',
      'title': 'Luv (sic.) pt.3',
      'grandparentTitle': 'Nujabes',
      'parentTitle': 'Modal Soul',
      'index': 2,
      'duration': 345000,
      'thumb': '/library/metadata/41/thumb',
      'Media': [{'Part': [{'key': '/library/parts/411/file.mp3'}]}],
    },
    {
      'ratingKey': '412',
      'parentRatingKey': '41',
      'grandparentRatingKey': '4',
      'title': 'Reflection Eternal',
      'grandparentTitle': 'Nujabes',
      'parentTitle': 'Modal Soul',
      'index': 3,
      'duration': 298000,
      'thumb': '/library/metadata/41/thumb',
      'Media': [{'Part': [{'key': '/library/parts/412/file.mp3'}]}],
    },
    // 혁오 - 23
    {
      'ratingKey': '500',
      'parentRatingKey': '50',
      'grandparentRatingKey': '5',
      'title': 'TOMBOY',
      'grandparentTitle': '혁오 (Hyukoh)',
      'parentTitle': '23',
      'index': 1,
      'duration': 202000,
      'thumb': '/library/metadata/50/thumb',
      'Media': [{'Part': [{'key': '/library/parts/500/file.mp3'}]}],
    },
    {
      'ratingKey': '501',
      'parentRatingKey': '50',
      'grandparentRatingKey': '5',
      'title': 'Wanli万里',
      'grandparentTitle': '혁오 (Hyukoh)',
      'parentTitle': '23',
      'index': 2,
      'duration': 238000,
      'thumb': '/library/metadata/50/thumb',
      'Media': [{'Part': [{'key': '/library/parts/501/file.mp3'}]}],
    },
    {
      'ratingKey': '502',
      'parentRatingKey': '50',
      'grandparentRatingKey': '5',
      'title': 'Gang Gang Schiele',
      'grandparentTitle': '혁오 (Hyukoh)',
      'parentTitle': '23',
      'index': 3,
      'duration': 215000,
      'thumb': '/library/metadata/50/thumb',
      'Media': [{'Part': [{'key': '/library/parts/502/file.mp3'}]}],
    },
    // 혁오 - through love
    {
      'ratingKey': '510',
      'parentRatingKey': '51',
      'grandparentRatingKey': '5',
      'title': 'Help',
      'grandparentTitle': '혁오 (Hyukoh)',
      'parentTitle': 'through love',
      'index': 1,
      'duration': 178000,
      'thumb': '/library/metadata/51/thumb',
      'Media': [{'Part': [{'key': '/library/parts/510/file.mp3'}]}],
    },
    {
      'ratingKey': '511',
      'parentRatingKey': '51',
      'grandparentRatingKey': '5',
      'title': 'World',
      'grandparentTitle': '혁오 (Hyukoh)',
      'parentTitle': 'through love',
      'index': 2,
      'duration': 195000,
      'thumb': '/library/metadata/51/thumb',
      'Media': [{'Part': [{'key': '/library/parts/511/file.mp3'}]}],
    },
    {
      'ratingKey': '512',
      'parentRatingKey': '51',
      'grandparentRatingKey': '5',
      'title': 'Love Ya!',
      'grandparentTitle': '혁오 (Hyukoh)',
      'parentTitle': 'through love',
      'index': 3,
      'duration': 210000,
      'thumb': '/library/metadata/51/thumb',
      'Media': [{'Part': [{'key': '/library/parts/512/file.mp3'}]}],
    },
  ];

  @override
  Future<List<PlexArtist>> getArtists() async {
    await Future.delayed(const Duration(milliseconds: 300));
    return _artists.map((json) => PlexArtist.fromJson(json)).toList();
  }

  @override
  Future<List<PlexAlbum>> getAlbums(String artistId) async {
    await Future.delayed(const Duration(milliseconds: 200));
    return _albums
        .where((a) => a['parentRatingKey'] == artistId)
        .map((json) => PlexAlbum.fromJson(json))
        .toList();
  }

  @override
  Future<List<PlexTrack>> getTracks(String albumId) async {
    await Future.delayed(const Duration(milliseconds: 200));
    return _tracks
        .where((t) => t['parentRatingKey'] == albumId)
        .map((json) => PlexTrack.fromJson(json))
        .toList();
  }

  @override
  Future<List<PlexArtist>> searchArtists(String query, {String? genreId}) async {
    final lowerQuery = query.toLowerCase();
    final artists = await getArtists();
    return artists.where((a) => a.title.toLowerCase().contains(lowerQuery)).toList();
  }

  @override
  Future<List<PlexAlbum>> searchAlbums(String query, {String? genreId}) async {
    final lowerQuery = query.toLowerCase();
    final albums = await getAllAlbums();
    return albums.where((a) => a.title.toLowerCase().contains(lowerQuery)).toList();
  }

  @override
  Future<List<PlexTrack>> searchTracks(String query, {String? genreId}) async {
    await Future.delayed(const Duration(milliseconds: 300));
    final lowerQuery = query.toLowerCase();
    return _tracks
        .where((t) =>
            (t['title'] as String).toLowerCase().contains(lowerQuery) ||
            (t['grandparentTitle'] as String)
                .toLowerCase()
                .contains(lowerQuery) ||
            (t['parentTitle'] as String).toLowerCase().contains(lowerQuery))
        .map((json) => PlexTrack.fromJson(json))
        .toList();
  }

  @override
  Future<List<PlexAlbum>> getAllAlbums() async {
    await Future.delayed(const Duration(milliseconds: 200));
    return _albums.map((json) => PlexAlbum.fromJson(json)).toList();
  }

  @override
  Future<List<PlexGenre>> getGenres() async {
    return [
      const PlexGenre(id: '1', title: 'R&B'),
      const PlexGenre(id: '2', title: 'Alternative Rock'),
      const PlexGenre(id: '3', title: 'Jazz Hip-Hop'),
      const PlexGenre(id: '4', title: 'Indie Rock'),
    ];
  }

  @override
  Future<List<PlexArtist>> getArtistsByGenre(String genreId) async {
    return getArtists();
  }

  @override
  Future<List<PlexAlbum>> getAlbumsByGenre(String genreId) async {
    return getAllAlbums();
  }

  @override
  Future<PlexAlbum> getAlbumDetail(String albumId) async {
    final album = _albums.firstWhere((a) => a['ratingKey'] == albumId);
    return PlexAlbum.fromJson(album);
  }

  @override
  Future<List<PlexTrack>> getAllTracks() async {
    await Future.delayed(const Duration(milliseconds: 200));
    return _tracks.map((json) => PlexTrack.fromJson(json)).toList();
  }

  @override
  Future<List<PlexTrack>> getTracksByGenre(String genreId) async {
    return getAllTracks();
  }

  @override
  Future<String?> getMusicBrainzId(String albumId) async => null;

  @override
  Future<void> scrobble(String ratingKey) async {}

  @override
  Future<List<PlexAlbum>> getRecentlyPlayedAlbums({int limit = 20}) async {
    final albums = await getAllAlbums();
    return albums.take(limit).toList();
  }

  @override
  Future<List<PlexTrack>> getMostPlayedTracks({int limit = 500}) async {
    return getAllTracks();
  }

  static const _testAudioUrls = [
    'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-1.mp3',
    'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-2.mp3',
    'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-3.mp3',
  ];

  @override
  String getStreamUrl(String trackKey) {
    final hash = trackKey.hashCode.abs();
    return _testAudioUrls[hash % _testAudioUrls.length];
  }

  @override
  String getArtworkUrl(String thumb) {
    final id = thumb.split('/').where((s) => s.isNotEmpty).last;
    return 'https://picsum.photos/300?random=$id';
  }
}
