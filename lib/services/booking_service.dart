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
}
