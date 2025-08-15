class SessionInfo {
  final String id;
  final String price;
  final String title;
  final int successfulSessions;
  final double rating;
  final int ratingCount;
  final String tutorId;

  SessionInfo({
    required this.id,
    required this.price,
    required this.title,
    required this.successfulSessions,
    required this.rating,
    required this.ratingCount,
    required this.tutorId,
  });

  factory SessionInfo.fromJson(Map<String, dynamic> json) {
    return SessionInfo(
      id: (json['id'] ?? json['session_id'] ?? '').toString(),
      price: (json['price'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      successfulSessions:
          int.tryParse(
            (json['successfulSessions'] ?? json['successful_sessions'] ?? '')
                .toString(),
          ) ??
          0,
      rating: double.tryParse((json['rating'] ?? '').toString()) ?? 0.0,
      ratingCount:
          int.tryParse(
            (json['ratingCount'] ?? json['rating_count'] ?? '').toString(),
          ) ??
          0,
      tutorId: (json['tutorId'] ?? json['tutor_id'] ?? '').toString(),
    );
  }
}
