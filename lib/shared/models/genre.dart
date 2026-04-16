class PlexGenre {
  final String id;
  final String title;

  const PlexGenre({required this.id, required this.title});

  factory PlexGenre.fromJson(Map<String, dynamic> json) {
    return PlexGenre(
      id: json['key'] as String,
      title: json['title'] as String,
    );
  }
}
