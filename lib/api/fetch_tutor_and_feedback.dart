import 'package:skillhive/models/tutor.dart';
import 'package:skillhive/models/feedback.dart';
import 'package:skillhive/models/session_info.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Changed: return a List<Tutor> so the caller can handle multiple tutors
// But when the response is a list, prefer the item that matches tutorId (user_id/id)
Future<List<Tutor>> fetchTutorInfo(String tutorId) async {
  final prefs = await SharedPreferences.getInstance();
  final String? token = prefs.getString('jwt_token');
  final headers = <String, String>{};
  if (token != null && token.isNotEmpty)
    headers['Authorization'] = 'Bearer $token';
  final response = await http.get(
    Uri.parse('${dotenv.env['API_BASE_URL']}/api/user/$tutorId'),
    headers: headers,
  );
  print('TUTOR REQUEST URL: ${dotenv.env['API_BASE_URL']}/api/user/$tutorId');
  print('TUTOR STATUS: ${response.statusCode}');
  print('TUTOR RAW RESPONSE: ' + response.body);
  if (response.statusCode == 200) {
    final decoded = json.decode(response.body);
    // If API returns a list, try to find the matching tutor by id (user_id or id)
    if (decoded is List) {
      // try to locate matching item
      Map<String, dynamic>? matched;
      for (final item in decoded) {
        if (item is Map<String, dynamic>) {
          final candidateId =
              (item['user_id'] ?? item['id'] ?? item['userId'])?.toString();
          if (candidateId != null && candidateId == tutorId) {
            matched = item;
            break;
          }
        }
      }
      if (matched != null) {
        return [Tutor.fromJson(matched)];
      }
      // No exact match found -> return full mapped list
      return decoded.map<Tutor>((item) {
        if (item is Map<String, dynamic>) return Tutor.fromJson(item);
        return Tutor.fromJson(Map<String, dynamic>.from(item));
      }).toList();
    } else if (decoded is Map<String, dynamic>) {
      return [Tutor.fromJson(decoded)];
    } else {
      print('API returned unexpected type for tutor: ${decoded.runtimeType}');
      return <Tutor>[];
    }
  } else {
    print(
      'Failed to load tutor info (status ${response.statusCode}). Returning empty list.',
    );
    return <Tutor>[];
  }
}

Future<List<FeedbackModel>> fetchFeedbacks(
  String sessionId,
  String tutorId,
) async {
  final url = Uri.parse(
    '${dotenv.env['API_BASE_URL']}/api/feedback/$sessionId/$tutorId',
  );
  // Include Authorization header when available so server can compute per-user isHelpful
  final prefs = await SharedPreferences.getInstance();
  final String? token = prefs.getString('jwt_token');
  final headers = <String, String>{};
  if (token != null && token.isNotEmpty)
    headers['Authorization'] = 'Bearer $token';
  final response = await http.get(url, headers: headers);
  print('FETCH FEEDBACKS REQUEST URL: $url');
  print('FETCH FEEDBACKS STATUS: ${response.statusCode}');
  print('RAW FEEDBACKS RESPONSE: ' + response.body);
  if (response.statusCode == 200) {
    final decoded = json.decode(response.body);
    if (decoded is List) {
      final list = decoded.map((json) => FeedbackModel.fromJson(json)).toList();
      // Merge any local SharedPreferences overrides so UI stays consistent across restarts
      try {
        final prefs = await SharedPreferences.getInstance();
        for (final fb in list) {
          if (fb.id.isNotEmpty) {
            final key = 'helpful_${fb.id}';
            final val = prefs.getString(key);
            if (val != null) {
              fb.isHelpful = val == '1';
            }
          }
        }
      } catch (e) {
        // ignore prefs errors
      }
      return list;
    } else if (decoded is Map<String, dynamic>) {
      // single object returned, wrap into list
      final single = FeedbackModel.fromJson(decoded);
      try {
        final prefs = await SharedPreferences.getInstance();
        if (single.id.isNotEmpty) {
          final key = 'helpful_${single.id}';
          final val = prefs.getString(key);
          if (val != null) single.isHelpful = val == '1';
        }
      } catch (e) {}
      return [single];
    } else {
      print(
        'API returned unexpected type for feedbacks: ${decoded.runtimeType}',
      );
      return <FeedbackModel>[];
    }
  } else {
    // Don't throw here; return empty list and log details for diagnosis
    print(
      'Failed to load feedbacks (status ${response.statusCode}). Returning empty list.',
    );
    return <FeedbackModel>[];
  }
}

Future<List<SessionInfo>> fetchSessionsForTutor(String tutorId) async {
  // Default to localhost backend during development when .env is missing
  final apiUrl = dotenv.env['API_BASE_URL'] ?? 'http://localhost:3000';
  // Query sessions by tutor id (the tutors table id is expected by the API)
  final url = Uri.parse('$apiUrl/api/sessions?tutor_id=$tutorId');
  final prefs = await SharedPreferences.getInstance();
  final String? token = prefs.getString('jwt_token');
  final headers = <String, String>{};
  if (token != null && token.isNotEmpty)
    headers['Authorization'] = 'Bearer $token';
  print('FETCH SESSIONS URL: $url');
  final response = await http.get(url, headers: headers);
  print('FETCH SESSIONS STATUS: ${response.statusCode}');
  print('FETCH SESSIONS RAW: ${response.body}');
  if (response.statusCode == 200) {
    final List<dynamic> data = jsonDecode(response.body);
    // Map raw items to SessionInfo objects using the model factory
    final sessions =
        data.map<SessionInfo>((item) {
          if (item is Map<String, dynamic>) return SessionInfo.fromJson(item);
          return SessionInfo.fromJson(Map<String, dynamic>.from(item));
        }).toList();
    return sessions;
  }
  return <SessionInfo>[];
}
