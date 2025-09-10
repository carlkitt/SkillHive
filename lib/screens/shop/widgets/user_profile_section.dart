import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:skillhive/widgets/remote_asset.dart';
import 'package:skillhive/utils/profile_notifier.dart';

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
                      SizedBox(
                        width: 60,
                        height: 60,
                        child: RemoteAsset(
                          'assets/images/profile_icons/profile_boarder.png',
                          backendBase:
                              dotenv.env['API_BASE_URL'] ??
                              'http://localhost:3000',
                          width: 60,
                          height: 60,
                          fit: BoxFit.cover,
                        ),
                      ),
                      CircleAvatar(
                        radius: 25,
                        backgroundColor: Colors.yellow,
                        child: ClipOval(
                          child: ValueListenableBuilder<String?>(
                            valueListenable: ProfileNotifier.profilePic,
                            builder: (ctx, pic, _) {
                              final effective =
                                  (pic != null && pic.isNotEmpty)
                                      ? pic
                                      : (profilePicUrl ??
                                          'assets/images/mainpage_pictures/profile_pic.png');
                              return RemoteAsset(
                                effective,
                                backendBase:
                                    dotenv.env['API_BASE_URL'] ??
                                    'http://localhost:3000',
                                width: 50,
                                height: 50,
                                fit: BoxFit.cover,
                              );
                            },
                          ),
                        ),
                      ),
                      Positioned(
                        top: 4,
                        right: 4,
                        child: SizedBox(
                          width: 16,
                          height: 16,
                          child: RemoteAsset(
                            'assets/images/profile_icons/badge.png',
                            backendBase:
                                dotenv.env['API_BASE_URL'] ??
                                'http://localhost:3000',
                            width: 16,
                            height: 16,
                            fit: BoxFit.cover,
                          ),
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
                      SizedBox(
                        width: 50,
                        height: 50,
                        child: RemoteAsset(
                          'assets/images/skillhive_logo.png',
                          backendBase:
                              dotenv.env['API_BASE_URL'] ??
                              'http://localhost:3000',
                          width: 50,
                          height: 50,
                          fit: BoxFit.cover,
                        ),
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
