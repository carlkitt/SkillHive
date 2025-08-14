import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:skillhive/models/session_info.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

Future<SessionInfo> fetchSessionInfo(String sessionId) async {
  final response = await http.get(
    Uri.parse('${dotenv.env['API_BASE_URL']}/api/sessions/$sessionId'),
  );
  if (response.statusCode == 200) {
    final data = jsonDecode(response.body);
    return SessionInfo.fromJson({
      'id': data['id'],
      'price': data['price'],
      'title': data['title'],
      'successfulSessions': data['successful_sessions'],
      'rating': data['rating'],
      'ratingCount': data['rating_count'],
      'tutorId': data['tutor_id'],
    });
  } else {
    throw Exception('Failed to load session info');
  }
}
