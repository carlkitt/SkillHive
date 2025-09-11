import 'package:flutter/material.dart';
import '/screens/shop/shop_screen.dart';
import '/screens/shop/user_inventory_screen.dart';
import '/widgets/app_bottom_nav.dart';
import 'package:skillhive/data/learner_profile.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:skillhive/screens/messenger/_messenger_screen.dart';
import 'package:skillhive/widgets/floating_mission.dart';
import 'package:skillhive/data/mock_missions.dart';
import 'package:provider/provider.dart';
import 'package:skillhive/providers/notification_count_provider.dart';
import 'package:skillhive/screens/tutor/tutor_video_call_screen.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:skillhive/widgets/remote_asset.dart';
import 'package:skillhive/screens/profile/edit_profile_screen.dart';
import 'package:skillhive/utils/profile_notifier.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({Key? key}) : super(key: key);

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late Future<Map<String, dynamic>> _userStatsFuture;
  late Future<String?> _borderFuture; // cached border future

  @override
  void initState() {
    super.initState();
    _userStatsFuture = _initUserStats();
    _borderFuture = _loadBorderForUser();
  }

  Future<Map<String, dynamic>> _initUserStats() async {
    final uid = await _getUserIdFromPrefs();
    if (uid == null) throw Exception('User not logged in');
    return fetchUserStats(uid);
  }

  Future<void> _logout(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('jwt_token');
    await prefs.remove('user_id');
    Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
  }

  Future<String?> _getUserIdFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('user_id');
  }

  // Refresh cached border (call after inventory/shop changes)
  void _refreshBorder() {
    setState(() {
      _borderFuture = _loadBorderForUser();
    });
  }

  Future<Map<String, dynamic>> fetchUserStats(String userId) async {
    final response = await http.get(
      Uri.parse('${dotenv.env['API_BASE_URL']}/api/user/$userId/stats'),
    );
    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }
    throw Exception('Failed to load user stats');
  }

  Future<String?> _loadBorderForUser() async {
    final uid = await _getUserIdFromPrefs();
    if (uid == null) return null;
    return fetchBorderUrl(uid);
  }

  Future<String?> fetchBorderUrl(String userId) async {
    try {
      final resp = await http.get(
        Uri.parse('${dotenv.env['API_BASE_URL']}/api/inventory/$userId'),
      );
      if (resp.statusCode != 200) return null;
      final data = jsonDecode(resp.body) as Map<String, dynamic>?;
      final borders = data?['borders'] as List? ?? [];
      for (final dynamic b in borders) {
        try {
          final onUse = (b['on_use'] ?? b['onUse'] ?? 0);
          if (int.tryParse(onUse.toString()) == 1) {
            final img = b['image_url'] ?? b['image'] ?? '';
            final norm = _normalizeImage(img);
            final val = norm['value']?.toString() ?? '';
            if (val.isNotEmpty) return val;
          }
        } catch (_) {
          continue;
        }
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Map<String, dynamic> _normalizeImage(dynamic raw) {
    if (raw == null) return {'value': '', 'isNetwork': false};
    final s = raw.toString();
    if (s.isEmpty || s == 'NULL') return {'value': '', 'isNetwork': false};
    if (RegExp(r'^\d+\$').hasMatch(s) || s.length <= 3)
      return {'value': '', 'isNetwork': false};

    final assetIndex = s.indexOf('assets/');
    if (assetIndex != -1) {
      final assetPath = s.substring(assetIndex);
      final base = dotenv.env['API_BASE_URL'] ?? '';
      final sep = base.endsWith('/') ? '' : '/';
      if (base.isNotEmpty)
        return {'value': '$base$sep$assetPath', 'isNetwork': true};
      return {'value': assetPath, 'isNetwork': false};
    }

    if (s.startsWith('http://') || s.startsWith('https://'))
      return {'value': s, 'isNetwork': true};

    if (s.startsWith('/')) {
      final base = dotenv.env['API_BASE_URL'] ?? '';
      final trimmed =
          base.endsWith('/') ? base.substring(0, base.length - 1) : base;
      if (trimmed.isEmpty)
        return {
          'value': s.replaceFirst(RegExp(r'^/+'), ''),
          'isNetwork': false,
        };
      return {'value': '$trimmed$s', 'isNetwork': true};
    }

    if (s.contains('uploads') ||
        s.endsWith('.png') ||
        s.endsWith('.jpg') ||
        s.endsWith('.jpeg')) {
      final base = dotenv.env['API_BASE_URL'] ?? '';
      final sep = base.endsWith('/') ? '' : '/';
      if (base.isEmpty) return {'value': s, 'isNetwork': false};
      return {'value': '$base$sep$s', 'isNetwork': true};
    }

    return {'value': '', 'isNetwork': false};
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
            RemoteAsset(
              'assets/images/skillhive_logo.png',
              height: 40,
              backendBase: dotenv.env['API_BASE_URL'] ?? '',
            ),
            const Spacer(),
            IconButton(
              icon: const Icon(Icons.message),
              onPressed: () => Navigator.pushNamed(context, '/messenger'),
            ),
            IconButton(
              icon: const Icon(Icons.shopping_cart),
              onPressed: () => Navigator.pushNamed(context, '/hivecart'),
            ),
            IconButton(
              icon: const Icon(Icons.settings),
              onPressed: () async {
                final selected = await showMenu<String>(
                  context: context,
                  position: const RelativeRect.fromLTRB(1000, 80, 16, 0),
                  items: const [
                    PopupMenuItem<String>(
                      value: 'edit_profile',
                      child: Text('Edit Profile'),
                    ),
                    PopupMenuItem<String>(
                      value: 'inventory',
                      child: Text('Inventory'),
                    ),
                    PopupMenuItem<String>(
                      value: 'settings',
                      child: Text('Settings'),
                    ),
                    PopupMenuItem<String>(
                      value: 'logout',
                      child: Text('Logout'),
                    ),
                  ],
                );
                if (selected == 'edit_profile') {
                  final updated = await Navigator.push<bool>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const EditProfileScreen(),
                    ),
                  );
                  if (updated == true) {
                    setState(() {
                      _userStatsFuture = _initUserStats();
                    });
                    _refreshBorder();
                  }
                } else if (selected == 'inventory') {
                  await Navigator.pushNamed(context, '/user_inventory');
                  _refreshBorder();
                } else if (selected == 'logout') {
                  await _logout(context);
                }
              },
            ),
            IconButton(
              icon: const Icon(Icons.store),
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const ShopScreen()),
                );
                setState(() {
                  _userStatsFuture = _initUserStats();
                });
                _refreshBorder();
              },
            ),
          ],
        ),
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _userStatsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting)
            return const Center(child: CircularProgressIndicator());
          if (snapshot.hasError)
            return Center(child: Text('Error: ${snapshot.error}'));
          final stats = snapshot.data!;
          final level = stats['level'] ?? 0;
          final exp = stats['exp'] ?? 0;
          final expMax = stats['expMax'] ?? 100;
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
                            // Profile picture is drawn first so it sits behind the decorative border
                            ClipOval(
                              child: ValueListenableBuilder<String?>(
                                valueListenable: ProfileNotifier.profilePic,
                                builder: (ctx, notifiedPic, _) {
                                  final source =
                                      (notifiedPic != null &&
                                              notifiedPic.isNotEmpty)
                                          ? notifiedPic
                                          : (stats['profile_pic_url'] ?? '');
                                  final norm = _normalizeImage(source);
                                  final val = norm['value']?.toString() ?? '';
                                  if (val.isNotEmpty) {
                                    return RemoteAsset(
                                      val,
                                      width: 84,
                                      height: 84,
                                      backendBase:
                                          dotenv.env['API_BASE_URL'] ?? '',
                                    );
                                  }
                                  return Image.asset(
                                    learnerProfilePicture,
                                    width: 84,
                                    height: 84,
                                    fit: BoxFit.cover,
                                  );
                                },
                              ),
                            ),

                            // Decorative border drawn on top of the profile pic
                            ClipOval(
                              child: FutureBuilder<String?>(
                                future: _borderFuture,
                                builder: (ctx, snap) {
                                  if (snap.connectionState ==
                                      ConnectionState.waiting) {
                                    return RemoteAsset(
                                      learnerProfileBorder,
                                      width: 118,
                                      height: 118,
                                      backendBase:
                                          dotenv.env['API_BASE_URL'] ?? '',
                                    );
                                  }
                                  final url = snap.data;
                                  if (url != null && url.isNotEmpty) {
                                    return RemoteAsset(
                                      url,
                                      width: 118,
                                      height: 118,
                                      backendBase:
                                          dotenv.env['API_BASE_URL'] ?? '',
                                    );
                                  }
                                  return RemoteAsset(
                                    learnerProfileBorder,
                                    width: 118,
                                    height: 118,
                                    backendBase:
                                        dotenv.env['API_BASE_URL'] ?? '',
                                  );
                                },
                              ),
                            ),

                            Positioned(
                              top: 6,
                              right: 6,
                              child: ClipOval(
                                child: RemoteAsset(
                                  learnerBadge,
                                  width: 24,
                                  height: 24,
                                  backendBase: dotenv.env['API_BASE_URL'] ?? '',
                                ),
                              ),
                            ),
                            Positioned(
                              bottom: 6,
                              right: 6,
                              child: CircleAvatar(
                                radius: 8,
                                backgroundColor: Colors.green,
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
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),
                  const SizedBox(height: 16),

                  GestureDetector(
                    onTap:
                        () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const TutorVideoCallScreen(),
                          ),
                        ),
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

              FloatingMission(
                dailyMissions: mockDailyMissions,
                weeklyMissions: mockWeeklyMissions,
              ),
            ],
          );
        },
      ),
      bottomNavigationBar: Consumer<NotificationCountProvider>(
        builder:
            (ctx, notifier, _) => AppBottomNav(
              currentIndex: 3,
              onTap: (index) {},
              unreadNotifications: notifier.count,
            ),
      ),
    );
  }
}
