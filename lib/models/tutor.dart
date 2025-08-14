class Tutor {
  factory Tutor.fromJson(Map<String, dynamic> json) {
    return Tutor(
      id: json['id']?.toString() ?? '',
      profileUrl: json['profileUrl'] ?? '',
      status: json['status'] ?? '',
      fullname: json['fullname'] ?? '',
      course: json['course'] ?? '',
      totalRating:
          (json['totalRating'] is num)
              ? (json['totalRating'] as num).toDouble()
              : double.tryParse(json['totalRating']?.toString() ?? '0') ?? 0.0,
      totalSessions:
          int.tryParse(json['totalSessions']?.toString() ?? '0') ?? 0,
      chatResponse: json['chatResponse']?.toString() ?? '',
      availableDays:
          (json['availableDays'] is List)
              ? List<String>.from(json['availableDays'])
              : (json['availableDays']?.toString().split(',') ?? []),
    );
  }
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
