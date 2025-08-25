class Tutor {
  factory Tutor.fromJson(Map<String, dynamic> json) {
    String getString(List<String> keys) {
      for (final k in keys) {
        if (json.containsKey(k) && json[k] != null) return json[k].toString();
      }
      return '';
    }

    double getDouble(List<String> keys) {
      for (final k in keys) {
        if (!json.containsKey(k) || json[k] == null) continue;
        final v = json[k];
        if (v is num) return v.toDouble();
        final parsed = double.tryParse(v.toString());
        if (parsed != null) return parsed;
      }
      return 0.0;
    }

    int getInt(List<String> keys) {
      for (final k in keys) {
        if (!json.containsKey(k) || json[k] == null) continue;
        final v = json[k];
        if (v is int) return v;
        if (v is num) return v.toInt();
        final parsed = int.tryParse(v.toString());
        if (parsed != null) return parsed;
      }
      return 0;
    }

    List<String> getList(List<String> keys) {
      for (final k in keys) {
        if (!json.containsKey(k) || json[k] == null) continue;
        final v = json[k];
        if (v is List) return v.map((e) => e.toString()).toList();
        if (v is String)
          return v
              .split(',')
              .map((s) => s.trim())
              .where((s) => s.isNotEmpty)
              .toList();
      }
      return <String>[];
    }

    return Tutor(
      // Prefer the database's user_id column when available (the tutors
      // table has both an auto-increment id and a user_id referencing
      // the users table). Use user_id first so downstream code that
      // expects the actual user id (for messaging, conversation lookups)
      // receives the correct value.
      id: getString(['user_id', 'id', 'userId']),
      profileUrl: getString([
        'profileUrl',
        'profile_pic_url',
        'profile_pic',
        'profile_picture',
        'profile_picture_url',
      ]),
      status: getString(['status', 'STATUS']),
      fullname: getString([
        'fullname',
        'full_name',
        'fullName',
        'name',
        'full-name',
      ]),
      course: getString(['course']),
      totalRating: getDouble(['totalRating', 'rating', 'total_rating']),
      totalSessions: getInt([
        'totalSessions',
        'successful_sessions',
        'total_sessions',
      ]),
      chatResponse: getString(['chatResponse', 'chat_response']),
      availableDays: getList([
        'availableDays',
        'available_days',
        'available_days_list',
      ]),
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
