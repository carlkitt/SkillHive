import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class UserProfileSection extends StatelessWidget {
  const UserProfileSection({Key? key}) : super(key: key);

  Future<Map<String, dynamic>> fetchUserProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('user_id');
    if (userId == null) return {'points': 0, 'profile_pic_url': null};
    final response = await http.get(
      Uri.parse('${dotenv.env['API_BASE_URL']}/api/user/$userId/stats'),
    );
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return {
        'points': data['points'] ?? 0,
        'profile_pic_url': data['profile_pic_url'] ?? null,
      };
    } else {
      return {'points': 0, 'profile_pic_url': null};
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: fetchUserProfile(),
      builder: (context, snapshot) {
        final userPoints = snapshot.data?['points'] ?? 0;
        final profilePicUrl = snapshot.data?['profile_pic_url'];
        ImageProvider profileImage;
        if (profilePicUrl != null &&
            profilePicUrl != '' &&
            profilePicUrl != 'NULL') {
          if (profilePicUrl.startsWith('http')) {
            profileImage = NetworkImage(profilePicUrl);
          } else {
            profileImage = AssetImage(profilePicUrl);
          }
        } else {
          profileImage = AssetImage(
            'assets/images/mainpage_pictures/profile_pic.png',
          );
        }
        return Column(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              color: Colors.orange,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () {
                      Navigator.pop(context);
                    },
                  ),
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      Image.asset(
                        'assets/images/profile_icons/profile_boarder.png',
                        width: 60,
                        height: 60,
                        fit: BoxFit.cover,
                      ),
                      CircleAvatar(radius: 25, backgroundImage: profileImage),
                      Positioned(
                        top: 4,
                        right: 4,
                        child: Image.asset(
                          'assets/images/profile_icons/badge.png',
                          width: 16,
                          height: 16,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 24),
                  // Points section close to profile pic
                  Row(
                    children: [
                      const Icon(Icons.hive, color: Colors.yellow, size: 24),
                      const SizedBox(width: 8),
                      Text(
                        '$userPoints Points',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                          color: Colors.black87,
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Column(
                    children: [
                      Image.asset(
                        'assets/images/skillhive_logo.png',
                        width: 50,
                        height: 50,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
