class SessionInfo {
  final String id;
  final String price;
  final String title;
  final int successfulSessions;
  final double rating;
  final int ratingCount;

  SessionInfo({
    required this.id,
    required this.price,
    required this.title,
    required this.successfulSessions,
    required this.rating,
    required this.ratingCount,
  });
}
