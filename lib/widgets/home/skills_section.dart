import 'package:flutter/material.dart';
import 'package:skillhive/data/mock_data.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:skillhive/models/session_info.dart';
import 'package:skillhive/screens/tutor/tutor_session.dart';
import 'dart:convert';
import 'package:skillhive/data/learner_profile.dart';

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
        final badgeRaw =
            tutorObj != null
                ? (tutorObj['badge_url'] ?? tutorObj['badge'] ?? '')
                : '';
        final badgeIsNetwork = badgeRaw.toString().startsWith('http');
        return {
          'sessionId': (item['id'] ?? item['session_id'] ?? '').toString(),
          'title': (item['title'] ?? '').toString(),
          'price': '₱${item['price']?.toString() ?? ''}',
          'tutorId': (item['tutor_id'] ?? '').toString(),
          'tutor':
              tutorObj != null
                  ? (tutorObj['full_name'] ?? '').toString()
                  : (item['tutor_id'] ?? '').toString(),
          // include tutor profile image (may be http URL or asset path)
          'tutorImage':
              tutorObj != null
                  ? (tutorObj['profile_pic_url'] ??
                      tutorObj['profile_pic'] ??
                      '')
                  : '',
          'tutorBadge': badgeRaw,
          'tutorBadgeIsNetwork': badgeIsNetwork,
          'image': 'assets/images/mainpage_pictures/place_holder.png',
          'skillTag': (item['skill_tag'] ?? '').toString(),
          'successfulSessions':
              int.tryParse(item['successful_sessions']?.toString() ?? '') ?? 0,
          'rating': double.tryParse(item['rating']?.toString() ?? '') ?? 0.0,
          'ratingCount':
              int.tryParse(item['rating_count']?.toString() ?? '') ?? 0,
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
                return Center(child: Text('Error: ${snapshot.error}'));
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
                    skill['tutorImage'] ?? '',
                    skill['image'] ??
                        'assets/images/mainpage_pictures/place_holder.png',
                    skill['tutorId'] ?? '',
                    skill['sessionId'] ?? '',
                    skill['tutorBadge'] ?? '',
                    skill['tutorBadgeIsNetwork'] == true,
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
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder:
                              (context) => TutorSessionScreen(
                                sessionId: sessionId,
                                reviewsTitle:
                                    'Other Session Reviews of Forager Bee',
                                requestSessionPrice: skill['price'] ?? '₱50',
                              ),
                        ),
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
    String tutorImage,
    String image,
    String tutorId,
    String sessionId,
    String tutorBadge,
    bool tutorBadgeIsNetwork,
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
                    SizedBox(
                      width: 24,
                      height: 24,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          CircleAvatar(
                            radius: 12,
                            backgroundColor: Colors.yellow,
                            backgroundImage:
                                (tutorImage.isNotEmpty && tutorImage != 'NULL')
                                    ? (tutorImage.startsWith('http')
                                        ? NetworkImage(tutorImage)
                                            as ImageProvider
                                        : AssetImage(tutorImage)
                                            as ImageProvider)
                                    : AssetImage(learnerProfilePicture)
                                        as ImageProvider,
                          ),
                          if (tutorBadge.isNotEmpty)
                            Positioned(
                              right: -4,
                              bottom: -4,
                              child: SizedBox(
                                width: 20,
                                height: 20,
                                child:
                                    tutorBadgeIsNetwork
                                        ? Image.network(
                                          tutorBadge,
                                          fit: BoxFit.cover,
                                          errorBuilder:
                                              (c, e, s) =>
                                                  const SizedBox.shrink(),
                                        )
                                        : Image.asset(
                                          tutorBadge,
                                          fit: BoxFit.cover,
                                        ),
                              ),
                            ),
                        ],
                      ),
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
