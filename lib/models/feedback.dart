class FeedbackModel {
  factory FeedbackModel.fromJson(Map<String, dynamic> json) {
    // Always convert rating to double, fallback to 0.0 if invalid
    double ratingDouble = 0.0;
    try {
      final parsed = double.tryParse(json['rating']?.toString() ?? '0.0');
      if (parsed != null && parsed >= 0) {
        ratingDouble = parsed;
      }
    } catch (_) {
      ratingDouble = 0.0;
    }
    return FeedbackModel(
      profileUrl: json['profileUrl'] ?? '',
      name: json['name'] ?? '',
      helpfulCount: int.tryParse(json['helpfulCount']?.toString() ?? '0') ?? 0,
      rating: ratingDouble,
      comment: json['comment'] ?? '',
      date: DateTime.tryParse(json['date']?.toString() ?? '') ?? DateTime.now(),
      tutorId: json['tutorId']?.toString() ?? '',
      sessionId: json['sessionId']?.toString() ?? '',
      isHelpful: json['isHelpful'] == true || json['isHelpful'] == 'true',
    );
  }
  final String profileUrl;
  final String name;
  final int helpfulCount;
  final double rating;
  final String comment;
  final DateTime date;
  final bool isHelpful;
  final String tutorId;
  final String sessionId;

  FeedbackModel({
    required this.profileUrl,
    required this.name,
    required this.helpfulCount,
    required this.rating,
    required this.comment,
    required this.date,
    required this.tutorId,
    required this.sessionId,
    this.isHelpful = false,
  });
}
