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
    // Support multiple possible profile url field names returned by different APIs
    String profile = '';
    final candidates = [
      'profileUrl',
      'profile_url',
      'profile',
      'profile_pic_url',
      'profile_pic',
      'avatar',
    ];
    for (final k in candidates) {
      if (json.containsKey(k) && json[k] != null) {
        profile = json[k].toString();
        break;
      }
    }

    return FeedbackModel(
      id: json['id']?.toString() ?? json['feedbackId']?.toString() ?? '',
      profileUrl: profile,
      name: json['name'] ?? '',
      helpfulCount: int.tryParse(json['helpfulCount']?.toString() ?? '0') ?? 0,
      rating: ratingDouble,
      comment: json['comment'] ?? '',
      date: DateTime.tryParse(json['date']?.toString() ?? '') ?? DateTime.now(),
      tutorId: json['tutorId']?.toString() ?? '',
      sessionId: json['sessionId']?.toString() ?? '',
      userId: json['userId']?.toString() ?? '',
      isHelpful: json['isHelpful'] == true || json['isHelpful'] == 'true',
    );
  }

  final String id;
  final String profileUrl;
  final String name;
  int helpfulCount;
  final double rating;
  final String comment;
  final DateTime date;
  bool isHelpful;
  final String tutorId;
  final String sessionId;
  final String userId;

  FeedbackModel({
    this.id = '',
    required this.profileUrl,
    required this.name,
    required this.helpfulCount,
    required this.rating,
    required this.comment,
    required this.date,
    required this.tutorId,
    required this.sessionId,
    this.isHelpful = false,
    this.userId = '',
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'profileUrl': profileUrl,
      'name': name,
      'helpfulCount': helpfulCount,
      'rating': rating,
      'comment': comment,
      'date': date.toIso8601String(),
      'isHelpful': isHelpful,
      'tutorId': tutorId,
      'sessionId': sessionId,
      'userId': userId,
    };
  }
}
