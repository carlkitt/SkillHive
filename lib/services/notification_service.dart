import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class NotificationService {
  // Use runtime dotenv value so device/emulator can target a reachable host.
  // For Android emulator use http://10.0.2.2:3000, for physical device set
  // API_BASE_URL in your .env to your machine's LAN IP (e.g. http://192.168.1.42:3000)
  static String get _base {
    final env = dotenv.env['API_BASE_URL'];
    if (env != null && env.isNotEmpty) return env;
    // default to emulator-friendly host
    return 'http://10.0.2.2:3000';
  }

  static Future<List<dynamic>> fetchNotifications() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('jwt_token') ?? '';
    final url = '$_base/api/notifications';
    try {
      final resp = await http.get(
        Uri.parse(url),
        headers: {
          'Authorization': token.isNotEmpty ? 'Bearer $token' : '',
          'Content-Type': 'application/json',
        },
      );
      // Debug logging for development devices
      print('[NotificationService] GET $url -> ${resp.statusCode}');
      print('[NotificationService] body: ${resp.body}');
      if (resp.statusCode != 200) {
        throw Exception('Failed to fetch notifications: ${resp.statusCode}');
      }
      final parsed = json.decode(resp.body);
      if (parsed is Map && parsed.containsKey('notifications')) {
        return parsed['notifications'] as List<dynamic>;
      }
      // If API returned a raw array
      if (parsed is List) return parsed as List<dynamic>;
      return <dynamic>[];
    } catch (e) {
      print('[NotificationService] fetch error: $e');
      rethrow;
    }
  }

  static Future<void> markAsRead(int id) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('jwt_token') ?? '';
    final url = '$_base/api/notifications/$id/read';
    final resp = await http.patch(
      Uri.parse(url),
      headers: {
        'Authorization': token.isNotEmpty ? 'Bearer $token' : '',
        'Content-Type': 'application/json',
      },
    );
    print('[NotificationService] PATCH $url -> ${resp.statusCode}');
    if (resp.statusCode != 200) throw Exception('Failed to mark as read');
  }
}
