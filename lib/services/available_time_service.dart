import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

/// Service for interacting with the backend available-times endpoints.
/// Keeps HTTP logic separated from UI.
class AvailableTimeService {
  static String _base() => dotenv.env['API_BASE_URL'] ?? '';

  /// Delete available time by id. Returns true when deleted (200/204).
  static Future<bool> deleteAvailableTime(int id) async {
    final api = _base();
    if (api.isEmpty) throw Exception('API_BASE_URL not set');
    final url = Uri.parse('$api/api/available-times/$id');
    final resp = await http.delete(url);
    if (resp.statusCode == 200 || resp.statusCode == 204) return true;
    return false;
  }

  /// Update an available time record with partial fields.
  /// Returns parsed response map when successful, otherwise throws.
  static Future<Map<String, dynamic>> updateAvailableTime(
    int id,
    Map<String, dynamic> body,
  ) async {
    final api = _base();
    if (api.isEmpty) throw Exception('API_BASE_URL not set');
    final url = Uri.parse('$api/api/available-times/$id');
    final resp = await http.put(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(body),
    );
    if (resp.statusCode == 200) {
      try {
        return jsonDecode(resp.body) as Map<String, dynamic>;
      } catch (e) {
        throw Exception('Failed to parse update response: ${e.toString()}');
      }
    }
    // include body to help debugging
    String bodyText = resp.body;
    try {
      final decoded = jsonDecode(resp.body);
      bodyText =
          decoded is Map || decoded is List ? jsonEncode(decoded) : resp.body;
    } catch (_) {}
    throw Exception('Update failed: ${resp.statusCode} ${bodyText}');
  }
}
