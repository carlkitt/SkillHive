import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/available_slot.dart';
import '../utils/constants.dart';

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
