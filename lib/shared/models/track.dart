class PlexTrack {
  final String ratingKey;
  final String parentRatingKey;
  final String grandparentRatingKey;
  final String title;
  final String artistName;
  final String albumTitle;
  final String? originalTitle;
  final int index;
  final int duration;
  final String? thumb;
  final String streamKey;
  final int? viewCount;

  const PlexTrack({
    required this.ratingKey,
    required this.parentRatingKey,
    required this.grandparentRatingKey,
    required this.title,
    required this.artistName,
    required this.albumTitle,
    this.originalTitle,
    required this.index,
    required this.duration,
    this.thumb,
    required this.streamKey,
    this.viewCount,
  });

  /// 트랙별 실제 아티스트 (컴필레이션: originalTitle, 일반: artistName)
  String get trackArtist => originalTitle ?? artistName;

  factory PlexTrack.fromJson(Map<String, dynamic> json) {
    final media = json['Media'] as List<dynamic>?;
    var key = '';
    if (media != null && media.isNotEmpty) {
      final parts = media.first['Part'] as List<dynamic>?;
      if (parts != null && parts.isNotEmpty) {
        key = (parts.first as Map<String, dynamic>)['key'] as String? ?? '';
      }
    }

    return PlexTrack(
      ratingKey: json['ratingKey'] as String? ?? '',
      parentRatingKey: json['parentRatingKey'] as String? ?? '',
      grandparentRatingKey: json['grandparentRatingKey'] as String? ?? '',
      title: json['title'] as String? ?? '',
      artistName: json['grandparentTitle'] as String? ?? 'Unknown Artist',
      albumTitle: json['parentTitle'] as String? ?? 'Unknown Album',
      originalTitle: json['originalTitle'] as String?,
      index: (json['index'] as int?) ?? 0,
      duration: (json['duration'] as int?) ?? 0,
      thumb: json['thumb'] as String?,
      streamKey: key,
      viewCount: json['viewCount'] as int?,
    );
  }

  String get durationFormatted {
    final totalSeconds = duration ~/ 1000;
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }
}
