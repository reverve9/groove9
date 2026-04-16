class PlexAlbum {
  final String ratingKey;
  final String parentRatingKey;
  final String title;
  final String parentTitle;
  final String? thumb;
  final int? year;
  final int? leafCount;
  final String? studio;
  final double? rating;
  final int? lastViewedAt;
  final List<String> genres;

  const PlexAlbum({
    required this.ratingKey,
    required this.parentRatingKey,
    required this.title,
    this.parentTitle = '',
    this.thumb,
    this.year,
    this.leafCount,
    this.studio,
    this.rating,
    this.lastViewedAt,
    this.genres = const [],
  });

  factory PlexAlbum.fromJson(Map<String, dynamic> json) {
    return PlexAlbum(
      ratingKey: json['ratingKey'] as String? ?? '',
      parentRatingKey: json['parentRatingKey'] as String? ?? '',
      title: json['title'] as String? ?? '',
      parentTitle: json['parentTitle'] as String? ?? '',
      thumb: json['thumb'] as String?,
      year: json['year'] as int?,
      leafCount: json['leafCount'] as int?,
      studio: json['studio'] as String?,
      rating: (json['rating'] as num?)?.toDouble(),
      lastViewedAt: json['lastViewedAt'] as int?,
      genres: (json['Genre'] as List<dynamic>?)
              ?.map((g) => g['tag'] as String)
              .toList() ??
          [],
    );
  }
}
