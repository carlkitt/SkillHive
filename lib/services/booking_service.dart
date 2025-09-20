import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter/foundation.dart';

class BookingService {
  static Future<Map<String, dynamic>> bookAvailableTime(
    int availableTimeId, {
    int? voucherInventoryId,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('jwt_token');
    final url = Uri.parse('${dotenv.env['API_BASE_URL']}/api/bookings');
    final headers = <String, String>{'Content-Type': 'application/json'};
    if (token != null && token.isNotEmpty)
      headers['Authorization'] = 'Bearer $token';

    final Map<String, dynamic> payload = {'available_time_id': availableTimeId};
    if (voucherInventoryId != null)
      payload['voucher_inventory_id'] = voucherInventoryId;
    final body = jsonEncode(payload);
    // Debug prints to help trace requests from the app
    debugPrint('BOOKING: POST $url');
    debugPrint('BOOKING: headers: $headers');
    debugPrint('BOOKING: body: $body');
    try {
      final resp = await http.post(url, headers: headers, body: body);
      debugPrint(
        'BOOKING: response status=${resp.statusCode} body=${resp.body}',
      );
      if (resp.statusCode >= 200 && resp.statusCode < 300) {
        return jsonDecode(resp.body) as Map<String, dynamic>;
      }
      throw Exception('Booking failed (${resp.statusCode}): ${resp.body}');
    } catch (e, st) {
      debugPrint('BOOKING: exception $e\n$st');
      rethrow;
    }
  }

  /// Update the status of an existing booking record.
  /// Returns true when the server acknowledges the update (2xx).
  static Future<bool> updateBookingStatus(int bookingId, String status) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('jwt_token');
    final url = Uri.parse('${dotenv.env['API_BASE_URL']}/api/bookings/$bookingId');
    final headers = <String, String>{'Content-Type': 'application/json'};
    if (token != null && token.isNotEmpty) headers['Authorization'] = 'Bearer $token';
    final body = jsonEncode({'status': status});
    try {
      final resp = await http.patch(url, headers: headers, body: body);
      debugPrint('BOOKING: update status response status=${resp.statusCode} body=${resp.body}');
      return resp.statusCode >= 200 && resp.statusCode < 300;
    } catch (e, st) {
      debugPrint('BOOKING: update status exception $e\n$st');
      return false;
    }
  }

  /// Tutor responds to a booking (accept or reject).
  /// Calls POST /api/bookings/:id/respond with JSON { accepted: bool, tutor_reason?: string }
  static Future<Map<String, dynamic>> respondToBooking(int bookingId, bool accepted, {String? tutorReason}) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('jwt_token');
    final url = Uri.parse('${dotenv.env['API_BASE_URL']}/api/bookings/$bookingId/respond');
    final headers = <String, String>{'Content-Type': 'application/json'};
    if (token != null && token.isNotEmpty) headers['Authorization'] = 'Bearer $token';
  // backend expects { decision: 'accepted'|'rejected', reason?: string }
    // send both 'reason' and legacy 'tutor_reason' to maximize compatibility
    final payload = {'decision': accepted ? 'accepted' : 'rejected'};
    if (tutorReason != null) {
      payload['reason'] = tutorReason;
      payload['tutor_reason'] = tutorReason;
    }
    final body = jsonEncode(payload);
    try {
      final resp = await http.post(url, headers: headers, body: body);
      debugPrint('BOOKING: respond status=${resp.statusCode} body=${resp.body}');
      return {
        'ok': resp.statusCode >= 200 && resp.statusCode < 300,
        'status': resp.statusCode,
        'body': resp.body,
      };
    } catch (e, st) {
      debugPrint('BOOKING: respond exception $e\n$st');
      return {'ok': false, 'status': 0, 'body': e.toString()};
    }
  }
}
