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
    if (userId == null)
      return {'points': 0, 'profile_pic_url': null, 'border_url': null};
    final response = await http.get(
      Uri.parse('${dotenv.env['API_BASE_URL']}/api/user/$userId/stats'),
    );
    String? profilePic;
    int points = 0;
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      points = data['points'] ?? 0;
      profilePic = data['profile_pic_url'] ?? null;
    }

    // Try to fetch the user's inventory to find the active border (on_use = 1)
    String? borderUrl;
    try {
      final invResp = await http.get(
        Uri.parse('${dotenv.env['API_BASE_URL']}/api/inventory/$userId'),
      );
      if (invResp.statusCode == 200) {
        final invData = jsonDecode(invResp.body) as Map<String, dynamic>?;
        final borders = invData?['borders'] as List? ?? [];
        for (final dynamic b in borders) {
          final onUse = (b['on_use'] ?? b['onUse'] ?? 0);
          if (int.tryParse(onUse.toString()) == 1) {
            final img = b['image_url'] ?? b['image'] ?? '';
            if (img != null && img.toString().isNotEmpty) {
              borderUrl = img.toString();
              break;
            }
          }
        }
      }
    } catch (_) {
      // ignore and fall back to default asset border
    }

    return {
      'points': points,
      'profile_pic_url': profilePic,
      'border_url': borderUrl,
    };
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: fetchUserProfile(),
      builder: (context, snapshot) {
        final userPoints = snapshot.data?['points'] ?? 0;
        final profilePicUrl = snapshot.data?['profile_pic_url'];
        final borderUrl = snapshot.data?['border_url'];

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
                      // Profile picture drawn first so it sits behind the decorative border
                      SizedBox(
                        width: 56,
                        height: 56,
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
                                width: 56,
                                height: 56,
                                fit: BoxFit.cover,
                              );
                            },
                          ),
                        ),
                      ),

                      // Decorative border drawn on top of the profile pic (slightly larger)
                      SizedBox(
                        width: 90,
                        height: 90,
                        child: RemoteAsset(
                          (borderUrl != null && borderUrl.toString().isNotEmpty)
                              ? borderUrl.toString()
                              : 'assets/images/profile_icons/profile_boarder.png',
                          backendBase:
                              dotenv.env['API_BASE_URL'] ??
                              'http://localhost:3000',
                          width: 90,
                          height: 90,
                          fit: BoxFit.cover,
                        ),
                      ),

                      Positioned(
                        top: 6,
                        right: 6,
                        child: SizedBox(
                          width: 18,
                          height: 18,
                          child: RemoteAsset(
                            'assets/images/profile_icons/badge.png',
                            backendBase:
                                dotenv.env['API_BASE_URL'] ??
                                'http://localhost:3000',
                            width: 18,
                            height: 18,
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
