class FeedbackModel {
  final String profileUrl;
  final String name;
  final int helpfulCount;
  final int rating;
  final String comment;

  FeedbackModel({
    required this.profileUrl,
    required this.name,
    required this.helpfulCount,
    required this.rating,
    required this.comment,
  });
}
