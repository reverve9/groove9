class PlexArtist {
  final String ratingKey;
  final String title;
  final String? thumb;
  final String? summary;
  final List<String> genres;

  const PlexArtist({
    required this.ratingKey,
    required this.title,
    this.thumb,
    this.summary,
    this.genres = const [],
  });

  factory PlexArtist.fromJson(Map<String, dynamic> json) {
    return PlexArtist(
      ratingKey: json['ratingKey'] as String,
      title: json['title'] as String,
      thumb: json['thumb'] as String?,
      summary: json['summary'] as String?,
      genres: (json['genre'] as List<dynamic>?)
              ?.map((g) => g['tag'] as String)
              .toList() ??
          [],
    );
  }
}
