import 'package:flutter/material.dart';
import 'package:skillhive/data/mock_data.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'dart:convert';

class SkillsSection extends StatelessWidget {
  Future<List<Map<String, dynamic>>> fetchSkillsFromBackend() async {
    final apiUrl = dotenv.env['API_BASE_URL'] ?? '';
    final url = Uri.parse('$apiUrl/api/sessions'); // Use sessions endpoint
    final response = await http.get(url);
    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);
      // Map backend columns to widget fields
      // Fetch all tutors from the backend
      final tutorResponse = await http.get(
        Uri.parse('${dotenv.env['API_BASE_URL']}/api/user'),
      );
      List<dynamic> tutors = [];
      if (tutorResponse.statusCode == 200) {
        tutors = jsonDecode(tutorResponse.body);
      }
      return data.map<Map<String, dynamic>>((item) {
        final tutorObj = tutors.firstWhere(
          (t) =>
              t['user_id'].toString() == item['tutor_id'].toString() &&
              t['role'] == 'tutor',
          orElse: () => null,
        );
        return {
          'sessionId': item['session_id'],
          'title': item['title'],
          'price': '₱${item['price']}',
          'tutorId': item['tutor_id'].toString(),
          'tutor':
              tutorObj != null
                  ? tutorObj['full_name']
                  : item['tutor_id'].toString(),
          'image': 'assets/images/mainpage_pictures/place_holder.png',
          'skillTag': item['skill_tag'],
          'successfulSessions': item['successful_sessions'],
          'rating': item['rating'],
          'ratingCount': item['rating_count'],
        };
      }).toList();
    } else {
      throw Exception('Failed to load skills');
    }
  }

  const SkillsSection({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Skills',
            style: TextStyle(fontSize: 14, color: Colors.black),
          ),
          const SizedBox(height: 10),
          FutureBuilder<List<Map<String, dynamic>>>(
            future: fetchSkillsFromBackend(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              } else if (snapshot.hasError) {
                return Center(child: Text('Error: \\${snapshot.error}'));
              }
              final skills = snapshot.data ?? [];
              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                  childAspectRatio: 0.75,
                ),
                itemCount: skills.length,
                itemBuilder: (context, index) {
                  final skill = skills[index];
                  return _buildSkillCard(
                    context,
                    skill['title'] ?? '',
                    skill['price'] ?? '',
                    skill['tutor'] ?? '',
                    skill['image'] ??
                        'assets/images/mainpage_pictures/place_holder.png',
                    skill['tutorId'] ?? '',
                    skill['sessionId'] ?? '',
                    () {
                      final tutorId = skill['tutorId'];
                      final sessionId = skill['sessionId'];
                      final tutors = [
                        mockTutor,
                        mockTutor2,
                        mockTutor3,
                        mockTutor4,
                      ];
                      final selectedTutor = tutors.firstWhere(
                        (t) => t.id == tutorId,
                        orElse: () => mockTutor,
                      );
                      final selectedFeedbacks =
                          mockFeedbacks
                              .where(
                                (f) =>
                                    f.tutorId == tutorId &&
                                    f.sessionId == sessionId,
                              )
                              .toList();
                      Navigator.pushNamed(
                        context,
                        '/tutor_session',
                        arguments: {
                          'tutor': selectedTutor,
                          'sessionId': sessionId,
                          'feedbacks': selectedFeedbacks,
                        },
                      );
                    },
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSkillCard(
    BuildContext context,
    String title,
    String price,
    String tutor,
    String image,
    String tutorId,
    String sessionId,
    VoidCallback onTap,
  ) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        splashColor: Colors.yellow.withOpacity(0.3),
        child: Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 4,
          margin: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(12),
                    ),
                    image: DecorationImage(
                      image: AssetImage(image),
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8.0),
                child: Text(
                  price,
                  style: const TextStyle(color: Colors.green, fontSize: 12),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Row(
                  children: [
                    const CircleAvatar(
                      radius: 12,
                      backgroundColor: Colors.yellow,
                      child: Icon(Icons.person, size: 16, color: Colors.black),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        tutor,
                        style: const TextStyle(fontSize: 12),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
