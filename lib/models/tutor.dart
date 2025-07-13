class Tutor {
  final String id;
  final String profileUrl;
  final String status;
  final String fullname;
  final String course;
  final double totalRating;
  final int totalSessions;
  final String chatResponse;
  final List<String>
  availableDays; // e.g. ['M', 'T', 'W', 'TH', 'F', 'SAT', 'SUN']

  Tutor({
    required this.id,
    required this.profileUrl,
    required this.status,
    required this.fullname,
    required this.course,
    required this.totalRating,
    required this.totalSessions,
    required this.chatResponse,
    required this.availableDays,
  });
}
