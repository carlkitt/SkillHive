import 'package:flutter/material.dart';
import '/widgets/common/app_header.dart';
import '/widgets/home/category_section.dart';
import '/widgets/home/skills_section.dart';
import '/screens/home/search_screen.dart'; // Import the SearchScreen
import '/screens/shop/shop_screen.dart';
import '/widgets/common/app_bottom_nav.dart';
import '/screens/profile/profile_screen.dart'; // Import AppBottomNav
import 'package:skillhive/data/learner_profile.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:skillhive/screens/leaderboard/leaderboard_screen.dart'; // Import LeaderboardScreen
import 'package:provider/provider.dart';
import 'package:skillhive/providers/notification_count_provider.dart';
import '/screens/category/category_screen.dart'; // Add this import
import 'package:skillhive/widgets/floating_mission.dart'; // <-- Add this import
import 'package:skillhive/data/mock_missions.dart'; // <-- Add this import
import 'package:skillhive/utils/profile_notifier.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({Key? key}) : super(key: key);

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  late Future<Map<String, String>> _headerUrlsFuture;

  @override
  void initState() {
    super.initState();
    _headerUrlsFuture = _loadHeaderImages();
  }

  Future<Map<String, String>> _loadHeaderImages() async {
    String? _absUrl(dynamic raw) {
      if (raw == null) return null;
      final s = raw.toString();
      if (s.isEmpty) return null;
      // If the path references a bundled asset (either 'assets/...' or a full URL that contains '/assets/'),
      // extract and return the local asset path so AppHeader will use AssetImage.
      final assetIndex = s.indexOf('assets/');
      if (assetIndex != -1) {
        return s.substring(
          assetIndex,
        ); // e.g. 'assets/images/profile_icons/3.jpg'
      }
      if (s.startsWith('http://') || s.startsWith('https://')) return s;
      if (s.startsWith('/')) {
        final base = dotenv.env['API_BASE_URL'] ?? '';
        if (base.endsWith('/')) return base.substring(0, base.length - 1) + s;
        return base + s;
      }
      // heuristic: likely a server-stored filename (uploads/profile.png)
      // only treat values that look like uploaded filenames or have image extensions as server URLs
      if (s.contains('uploads') ||
          s.contains('profiles') ||
          s.endsWith('.png') ||
          s.endsWith('.jpg') ||
          s.endsWith('.jpeg')) {
        final base = dotenv.env['API_BASE_URL'] ?? '';
        final sep = base.endsWith('/') ? '' : '/';
        return '$base$sep$s';
      }
      // otherwise assume it's a local identifier or unknown; fall back to assets
      return null;
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('user_id');
      if (userId == null || userId.isEmpty) return {};
      final resp = await http.get(
        Uri.parse('${dotenv.env['API_BASE_URL']}/api/user/$userId'),
      );
      if (resp.statusCode == 200) {
        final decoded = jsonDecode(resp.body);
        final user =
            (decoded is Map && decoded.containsKey('user'))
                ? decoded['user']
                : decoded;
        final p = _absUrl(user['profile_pic_url'] ?? user['profile_pic'] ?? '');
        final b = _absUrl(
          user['profile_border_url'] ?? user['profile_border'] ?? '',
        );
        final bd = _absUrl(
          user['badge_url'] ?? user['badge'] ?? user['current_badge'] ?? '',
        );
        return {
          'profileUrl': p ?? '',
          'borderUrl': b ?? '',
          'badgeUrl': bd ?? '',
        };
      }
    } catch (e) {
      // ignore and fall back to assets
    }
    return {};
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[300],

      bottomNavigationBar: Consumer<NotificationCountProvider>(
        builder:
            (ctx, notifier, _) => AppBottomNav(
              currentIndex: 0,
              onTap: (index) {},
              unreadNotifications: notifier.count,
            ),
      ),

      body: Stack(
        children: [
          SafeArea(
            child: SingleChildScrollView(
              child: Center(
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FutureBuilder<Map<String, String>>(
                        future: _headerUrlsFuture,
                        builder: (context, snap) {
                          final urls = snap.data ?? {};
                          return ValueListenableBuilder<String?>(
                            valueListenable: ProfileNotifier.profilePic,
                            builder: (ctx, pic, _) {
                              final effectiveProfile =
                                  (pic != null && pic.isNotEmpty)
                                      ? pic
                                      : (urls['profileUrl']?.isNotEmpty == true
                                          ? urls['profileUrl']
                                          : learnerProfilePicture);
                              return AppHeader(
                                onSearchTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder:
                                          (context) => const SearchScreen(),
                                    ),
                                  );
                                },
                                profileUrl: effectiveProfile,
                                borderUrl:
                                    urls['borderUrl']?.isNotEmpty == true
                                        ? urls['borderUrl']
                                        : learnerProfileBorder,
                                badgeUrl:
                                    urls['badgeUrl']?.isNotEmpty == true
                                        ? urls['badgeUrl']
                                        : learnerBadge,
                              );
                            },
                          );
                        },
                      ), // ✅ Reusable header with search navigation
                      CategorySection(
                        onCategoryTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => CategoryScreen(),
                            ),
                          );
                        },
                      ),
                      const SkillsSection(),
                    ],
                  ),
                ),
              ),
            ),
          ),
          // Add the floating mission widget
          FloatingMission(
            dailyMissions: mockDailyMissions,
            weeklyMissions: mockWeeklyMissions,
          ),
        ],
      ),
    );
  }
}
