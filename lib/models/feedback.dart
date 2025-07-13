class FeedbackModel {
  final String profileUrl;
  final String name;
  final int helpfulCount;
  final int rating;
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
