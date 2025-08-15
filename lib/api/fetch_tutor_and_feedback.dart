import 'package:skillhive/models/tutor.dart';
import 'package:skillhive/models/feedback.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';

// Changed: return a List<Tutor> so the caller can handle multiple tutors
// But when the response is a list, prefer the item that matches tutorId (user_id/id)
Future<List<Tutor>> fetchTutorInfo(String tutorId) async {
  final response = await http.get(
    Uri.parse('${dotenv.env['API_BASE_URL']}/api/user/$tutorId'),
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
  final response = await http.get(url);
  print('FETCH FEEDBACKS REQUEST URL: $url');
  print('FETCH FEEDBACKS STATUS: ${response.statusCode}');
  print('RAW FEEDBACKS RESPONSE: ' + response.body);
  if (response.statusCode == 200) {
    final decoded = json.decode(response.body);
    if (decoded is List) {
      return decoded.map((json) => FeedbackModel.fromJson(json)).toList();
    } else if (decoded is Map<String, dynamic>) {
      // single object returned, wrap into list
      return [FeedbackModel.fromJson(decoded)];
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
