class Attraction {
  final String id;
  final String name;
  final double rating;
  final int userRatingCount;
  final String? photoUrl;
  final String types;
  final String shortAddress;
  String category; // 'Must Visit', 'Interested', 'Optional'
  bool isSelected;

  Attraction({
    required this.id,
    required this.name,
    required this.rating,
    required this.userRatingCount,
    this.photoUrl,
    required this.types,
    required this.shortAddress,
    this.category = 'Optional',
    this.isSelected = false,
  });
}
