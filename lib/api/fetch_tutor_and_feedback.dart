import 'package:skillhive/models/tutor.dart';
import 'package:skillhive/models/feedback.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';

Future<Tutor> fetchTutorInfo(String tutorId) async {
  final response = await http.get(
    Uri.parse('${dotenv.env['API_BASE_URL']}/api/user/$tutorId'),
  );
  if (response.statusCode == 200) {
    final data = json.decode(response.body);
    return Tutor.fromJson(data);
  } else {
    throw Exception('Failed to load tutor info');
  }
}

Future<List<FeedbackModel>> fetchFeedbacks(
  String sessionId,
  String tutorId,
) async {
  final response = await http.get(
    Uri.parse(
      '${dotenv.env['API_BASE_URL']}/api/feedback?sessionId=$sessionId&tutorId=$tutorId',
    ),
  );
  if (response.statusCode == 200) {
    print('RAW FEEDBACKS RESPONSE: ' + response.body);
    final decoded = json.decode(response.body);
    if (decoded is List) {
      return decoded.map((json) => FeedbackModel.fromJson(json)).toList();
    } else {
      throw Exception(
        'API returned non-list for feedbacks: ' + decoded.toString(),
      );
    }
  } else {
    throw Exception('Failed to load feedbacks');
  }
}
