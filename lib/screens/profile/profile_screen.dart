import 'package:flutter/material.dart';
import '/screens/shop/shop_screen.dart'; // Import ShopScreen
import '/widgets/app_bottom_nav.dart'; // Import AppBottomNav
import 'package:skillhive/data/learner_profile.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:skillhive/screens/messenger/_messenger_screen.dart'; // <-- Add this import
import 'package:skillhive/widgets/floating_mission.dart'; // Add this import
import 'package:skillhive/data/mock_missions.dart'; // Add this import
import 'package:skillhive/screens/tutor/tutor_video_call_screen.dart'; // Add this import
import 'package:flutter_dotenv/flutter_dotenv.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({Key? key}) : super(key: key);

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Future<void> _logout(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('jwt_token');
    await prefs.remove('user_id');
    // Optionally clear all prefs: await prefs.clear();
    Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
  }

  late Future<Map<String, dynamic>> _userStatsFuture;

  Future<String?> getUserIdFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    // Adjust the key if you store user id under a different key
    return prefs.getString('user_id');
  }

  Future<Map<String, dynamic>> fetchUserStats(String userId) async {
    final response = await http.get(
      Uri.parse('${dotenv.env['API_BASE_URL']}/api/user/$userId/stats'),
    );
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to load user stats');
    }
  }

  @override
  void initState() {
    super.initState();
    _userStatsFuture = getUserIdFromPrefs().then((userId) {
      if (userId == null) {
        throw Exception('User not logged in');
      }
      return fetchUserStats(userId);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[200],
      appBar: AppBar(
        backgroundColor: Colors.orange,
        elevation: 0,
        title: Row(
          children: [
            Image.asset('assets/images/skillhive_logo.png', height: 40),
            const Spacer(),
            IconButton(
              icon: const Icon(Icons.message),
              onPressed: () {
                Navigator.pushNamed(context, '/messenger');
              },
            ),
            IconButton(
              icon: const Icon(Icons.shopping_cart),
              onPressed: () {
                Navigator.pushNamed(context, '/hivecart');
              },
            ),
            IconButton(
              icon: const Icon(Icons.settings),
              onPressed: () async {
                final selected = await showMenu<String>(
                  context: context,
                  position: const RelativeRect.fromLTRB(1000, 80, 16, 0),
                  items: [
                    const PopupMenuItem<String>(
                      value: 'edit_profile',
                      child: Text('Edit Profile'),
                    ),
                    const PopupMenuItem<String>(
                      value: 'settings',
                      child: Text('Settings'),
                    ),
                    const PopupMenuItem<String>(
                      value: 'logout',
                      child: Text('Logout'),
                    ),
                  ],
                );
                // Handle menu selection
                if (selected == 'edit_profile') {
                  // Navigate to edit profile screen or show dialog
                } else if (selected == 'settings') {
                  // Navigate to settings screen or show dialog
                } else if (selected == 'logout') {
                  await _logout(context);
                }
              },
            ),
            IconButton(
              icon: const Icon(Icons.store),
              onPressed: () async {
                // Use push, await, and refresh stats after returning from shop
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const ShopScreen()),
                );
                setState(() {
                  _userStatsFuture = getUserIdFromPrefs().then((userId) {
                    if (userId == null) throw Exception('User not logged in');
                    return fetchUserStats(userId);
                  });
                });
              },
            ),
          ],
        ),
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _userStatsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          } else if (snapshot.hasError) {
            return Center(child: Text('Error: \\${snapshot.error}'));
          }
          final stats = snapshot.data!;
          final level = stats['level'] ?? 0;
          final exp = stats['exp'] ?? 0;
          final expMax = stats['expMax'] ?? 100; // fallback if not in DB
          final points = stats['points'] ?? 0;
          return Stack(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    color: Colors.orange,
                    padding: const EdgeInsets.all(16.0),
                    child: Row(
                      children: [
                        Stack(
                          alignment: Alignment.center,
                          children: [
                            CircleAvatar(
                              radius: 45, // Profile border size
                              backgroundImage: AssetImage(
                                learnerProfileBorder, // <-- Use centralized border
                              ),
                            ),
                            CircleAvatar(
                              radius: 40, // Profile picture size
                              backgroundImage:
                                  (stats['profile_pic_url'] != null &&
                                          stats['profile_pic_url'] != '' &&
                                          stats['profile_pic_url'] != 'NULL')
                                      ? (stats['profile_pic_url'].startsWith(
                                            'http',
                                          )
                                          ? NetworkImage(
                                            stats['profile_pic_url'],
                                          )
                                          : AssetImage(stats['profile_pic_url'])
                                              as ImageProvider)
                                      : AssetImage(learnerProfilePicture),
                            ),
                            Positioned(
                              top: 5,
                              right: 5,
                              child: CircleAvatar(
                                radius: 12,
                                backgroundImage: AssetImage(
                                  learnerBadge, // <-- Use centralized badge
                                ),
                              ),
                            ),
                            Positioned(
                              bottom: 5,
                              right: 5,
                              child: CircleAvatar(
                                radius: 8,
                                backgroundColor:
                                    Colors.green, // Active status color
                                child: const Icon(
                                  Icons.circle,
                                  size: 8,
                                  color: Colors.green,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(width: 16),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              stats['full_name'] ?? '',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            // --- Add learner level, exp bar, and points ---
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Text(
                                  'Level $level',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  '$exp/$expMax EXP',
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            SizedBox(
                              width: 120,
                              child: LinearProgressIndicator(
                                value: expMax > 0 ? exp / expMax : 0,
                                backgroundColor: Colors.white24,
                                color: Colors.yellow[700],
                                minHeight: 8,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                const Icon(
                                  Icons.hive,
                                  color: Colors.yellow,
                                  size: 20,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '$points Points',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                            // --- End learner info additions ---
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  // --- Payment Button Example ---
                  Center(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pushNamed(context, '/payment');
                      },
                      icon: Icon(Icons.payment, color: Colors.white),
                      label: Text(
                        'Pay Tutor',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.amber[700],
                        padding: EdgeInsets.symmetric(
                          horizontal: 32,
                          vertical: 12,
                        ),
                        textStyle: TextStyle(fontSize: 16),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Center(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pushNamed(context, '/user_inventory');
                      },
                      icon: Icon(Icons.inventory, color: Colors.white),
                      label: Text(
                        'My Inventory',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue[700],
                        padding: EdgeInsets.symmetric(
                          horizontal: 32,
                          vertical: 12,
                        ),
                        textStyle: TextStyle(fontSize: 16),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  // --- End Payment Button Example ---
                  GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const TutorVideoCallScreen(),
                        ),
                      );
                    },
                    child: Card(
                      margin: const EdgeInsets.symmetric(horizontal: 16),
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Row(
                          children: const [
                            Icon(Icons.phone, color: Colors.black),
                            SizedBox(width: 16),
                            Text(
                              'Chat with SkillHive',
                              style: TextStyle(fontSize: 16),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const Spacer(),
                ],
              ),
              // Add the floating mission widget
              FloatingMission(
                dailyMissions: mockDailyMissions,
                weeklyMissions: mockWeeklyMissions,
              ),
            ],
          );
        },
      ),
      bottomNavigationBar: AppBottomNav(
        currentIndex: 3, // Set the active tab to Profile
        onTap: (index) {
          // Navigation handled by AppBottomNav
        },
      ),
    );
  }
}
