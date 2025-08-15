import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:skillhive/models/session_info.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

Future<SessionInfo> fetchSessionInfo(String sessionId) async {
  final response = await http.get(
    Uri.parse('${dotenv.env['API_BASE_URL']}/api/sessions/$sessionId'),
  );
  if (response.statusCode == 200) {
    final decoded = jsonDecode(response.body);
    print('SESSION INFO RAW RESPONSE: ' + response.body);
    final data = decoded is List && decoded.isNotEmpty ? decoded[0] : decoded;
    return SessionInfo.fromJson({
      'id': (data['id'] ?? '').toString(),
      'price': (data['price'] ?? '').toString(),
      'title': (data['title'] ?? '').toString(),
      'successfulSessions':
          int.tryParse(data['successful_sessions']?.toString() ?? '') ?? 0,
      'rating': double.tryParse(data['rating']?.toString() ?? '') ?? 0.0,
      'ratingCount': int.tryParse(data['rating_count']?.toString() ?? '') ?? 0,
      'tutorId': (data['tutor_id'] ?? '').toString(),
      'skillTag': (data['skill_tag'] ?? '').toString(),
    });
  } else {
    throw Exception('Failed to load session info');
  }
}

// New: return raw decoded session data (Map) for callers that need embedded tutor fields
Future<Map<String, dynamic>> fetchSessionRaw(String sessionId) async {
  final response = await http.get(
    Uri.parse('${dotenv.env['API_BASE_URL']}/api/sessions/$sessionId'),
  );
  if (response.statusCode == 200) {
    final decoded = jsonDecode(response.body);
    print('SESSION INFO RAW RESPONSE: ' + response.body);
    final data = decoded is List && decoded.isNotEmpty ? decoded[0] : decoded;
    // Ensure it's a Map<String, dynamic>
    return Map<String, dynamic>.from(data as Map);
  } else {
    throw Exception('Failed to load session info');
  }
}
