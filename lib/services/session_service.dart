import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../models/available_slot.dart';
import '../utils/constants.dart';

/// High-level session API helpers used by the app UI.
class SessionApi {
  static String get _base {
    final env = dotenv.env['API_BASE_URL'];
    if (env != null && env.isNotEmpty) return env;
    return ApiConstants.apiBaseUrl; // fallback to constants
  }

  static Future<Map<String, dynamic>> fetchSession(int sessionId) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('jwt_token') ?? '';
    final url = '$_base/api/sessions/$sessionId';
    final resp = await http.get(
      Uri.parse(url),
      headers: {if (token.isNotEmpty) 'Authorization': 'Bearer $token'},
    );
    if (resp.statusCode != 200) throw Exception('Failed to fetch session');
    return json.decode(resp.body) as Map<String, dynamic>;
  }

  static Future<List<dynamic>> fetchSessionBookings(
    int tutorId,
    int sessionId,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('jwt_token') ?? '';
    final url = '$_base/api/tutors/$tutorId/sessions/$sessionId/bookings';
    final resp = await http.get(
      Uri.parse(url),
      headers: {if (token.isNotEmpty) 'Authorization': 'Bearer $token'},
    );
    if (resp.statusCode != 200) throw Exception('Failed to fetch bookings');
    final parsed = json.decode(resp.body);
    if (parsed is Map && parsed.containsKey('slots'))
      return parsed['slots'] as List<dynamic>;
    if (parsed is List) return parsed;
    return <dynamic>[];
  }

  /// Build a combined session payload suitable for `WaitingScreen.fromSession`.
  /// This fetches session details and bookings and returns the normalized map.
  static Future<Map<String, dynamic>> loadSessionPayload(int sessionId) async {
    final session = await fetchSession(sessionId);

    // session should expose tutor_user_id (the users.user_id) or tutor_table_id
    final tutorId =
        session['tutor_user_id'] ??
        session['tutor_id'] ??
        session['tutor_table_id'];
    int? tutorInt;
    if (tutorId is int)
      tutorInt = tutorId;
    else if (tutorId is String)
      tutorInt = int.tryParse(tutorId);

    List<dynamic> bookings = [];
    if (tutorInt != null) {
      bookings = await fetchSessionBookings(tutorInt, sessionId);
    }

    String timeLabel = '';
    final students = <Map<String, dynamic>>[];
    if (bookings.isNotEmpty) {
      final first = bookings.first as Map<String, dynamic>;
      final start = first['slot_start'];
      final end = first['slot_end'];
      timeLabel = (start != null && end != null) ? '$start - $end' : '';
      if (first['students'] is List) {
        for (final s in first['students']) {
          if (s is Map) students.add(Map<String, dynamic>.from(s));
        }
      }
    }

    return {
      'sessionId': sessionId.toString(),
      'sessionTitle': session['title'] ?? session['session_title'] ?? '',
      'tutor': {
        'full_name': session['tutor_full_name'] ?? session['tutor_name'] ?? '',
        'profile_pic_url': session['tutor_profile_url'] ?? '',
      },
      'students':
          students
              .map(
                (s) => {
                  'full_name': s['student_name'] ?? s['full_name'] ?? '',
                  'profile_pic_url': s['profile_pic_url'] ?? '',
                },
              )
              .toList(),
      'topic': {
        'title': (session['topic_title'] ?? session['title'] ?? '').toString(),
        'description': session['topic_description'] ?? '',
      },
      'timeLabel': timeLabel,
    };
  }
}

/// Backwards-compatible instance-based service used by existing tutor screens.
class SessionService {
  Future<List<AvailableSlot>> fetchSessionBookings(
    int tutorId,
    int sessionId,
    String jwtToken,
  ) async {
    final url = Uri.parse(
      "${ApiConstants.apiBaseUrl}/api/tutors/$tutorId/sessions/$sessionId/bookings",
    );
    final response = await http.get(
      url,
      headers: {'Authorization': 'Bearer $jwtToken'},
    );
    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      final slots =
          (data['slots'] as List)
              .map((s) => AvailableSlot.fromJson(s))
              .toList();
      return slots;
    } else {
      throw Exception('Failed to load session bookings');
    }
  }
}
