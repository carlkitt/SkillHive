import '../../widgets/remote_asset.dart';
import 'package:flutter/material.dart';
import 'package:skillhive/data/learner_profile.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:skillhive/widgets/app_bottom_nav.dart';
import 'package:provider/provider.dart';
import 'package:skillhive/providers/notification_count_provider.dart';
import 'package:skillhive/widgets/floating_mission.dart'; // Add this import
import 'package:skillhive/data/mock_missions.dart'; // Add this import
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:skillhive/utils/profile_notifier.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({Key? key}) : super(key: key);

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  String selectedRole = 'Tutor';
  String selectedCollege = 'ALL';
  String sortBy = 'overall'; // 'sessions', 'rating', 'overall'

  final List<String> roles = ['Tutor', 'Student'];
  // include 'Unknown' to match backend fallback for empty colleges
  final List<String> colleges = ['ALL', 'CCS', 'CE', 'CIE', 'CEA', 'Unknown'];

  // Mock data for leaderboard
  final List<Map<String, dynamic>> leaderboardData = List.generate(10, (i) {
    return {
      'name': 'Juan Cruz',
      'year': '3rd Year',
      'course': 'Bachelor of Science in Information Technology',
      'college': ['CCS', 'CE', 'CIE', 'CEA'][i % 4],
      'sessions': 20 - i,
      'rating': 4.9 - (i * 0.1),
      'profilePic': learnerProfilePicture,
      'profileBorder': learnerProfileBorder,
      'badge': learnerBadge,
    };
  });

  // fetched items from backend
  List<Map<String, dynamic>> _items = [];
  bool _loading = false;
  // Use API_BASE_URL from .env: http://192.168.31.224:3000
  // backend routes are mounted under /api
  final String _leaderboardEndpoint =
      '${dotenv.env['API_BASE_URL']}/api/leaderboard';

  @override
  void initState() {
    super.initState();
    fetchLeaderboard();
  }

  Future<void> fetchLeaderboard() async {
    setState(() {
      _loading = true;
    });
    try {
      final role = selectedRole.toLowerCase();
      final college = selectedCollege;
      final sort = sortBy;
      final uri = Uri.parse(
        '$_leaderboardEndpoint?role=$role&college=$college&sort=$sort',
      );
      debugPrint('Fetching leaderboard: $uri');
      final res = await http.get(uri);
      if (res.statusCode == 200) {
        final parsed = json.decode(res.body);
        if (parsed is List) {
          _items =
              parsed
                  .map<Map<String, dynamic>>(
                    (e) => Map<String, dynamic>.from(e),
                  )
                  .toList();
        } else {
          debugPrint('Unexpected leaderboard response shape: ${res.body}');
          _items = [];
        }
      } else {
        debugPrint('Leaderboard request failed: ${res.statusCode} ${res.body}');
        _items = [];
      }
    } catch (e) {
      debugPrint('Failed to fetch leaderboard: $e');
      _items = [];
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<String?> _fetchUserActiveBorder(String userId) async {
    try {
      if (userId.isEmpty) return null;
      final apiBase = dotenv.env['API_BASE_URL'] ?? '';
      final url = Uri.parse('$apiBase/api/inventory/$userId');
      final resp = await http.get(url);
      if (resp.statusCode != 200) return null;
      final Map<String, dynamic> inv = jsonDecode(resp.body) as Map<String, dynamic>;
      final borders = (inv['borders'] ?? inv['items'] ?? []) as List? ?? [];
      for (final dynamic b in borders) {
        try {
          final onUse = (b['on_use'] ?? b['onUse'] ?? 0);
          if (int.tryParse(onUse.toString()) == 1) {
            final img = b['image_url'] ?? b['image'] ?? b['imageUrl'] ?? '';
            if (img != null && img.toString().isNotEmpty) {
              // normalize: if asset path, return as-is so RemoteAsset will resolve
              return img.toString();
            }
          }
        } catch (_) {
          continue;
        }
      }
    } catch (_) {}
    return null;
  }

  @override
  Widget build(BuildContext context) {
    // use fetched items if available else fallback to mock data
    final source = _items.isNotEmpty ? _items : leaderboardData;

    // Filter and sort data
    // normalize college value and filter
    List<Map<String, dynamic>> filtered =
        source
            .where(
              (e) =>
                  selectedCollege == 'ALL' ||
                  (e['college'] ?? 'Unknown').toString() == selectedCollege,
            )
            .toList();

    if (sortBy == 'sessions') {
      filtered.sort((a, b) => b['sessions'].compareTo(a['sessions']));
    } else if (sortBy == 'rating') {
      filtered.sort((a, b) => b['rating'].compareTo(a['rating']));
    } else {
      // overall: combine sessions and rating
      filtered.sort(
        (a, b) => ((b['sessions'] * b['rating']).compareTo(
          a['sessions'] * a['rating'],
        )),
      );
    }

    // Determine the middle label and sublabel based on sortBy and selectedRole
    String middleLabel;
    String subLabel;
    if (selectedRole == 'Student') {
      if (sortBy == 'sessions') {
        middleLabel = 'HoneySession Seekers';
        subLabel = '(Most Sessions Attended)';
      } else {
        middleLabel = 'Honey Hoarders';
        subLabel = '(Most Points Gathered)';
      }
    } else {
      if (sortBy == 'sessions') {
        middleLabel = 'Worker Bee Champs';
        subLabel = '(Most Sessions Conducted)';
      } else if (sortBy == 'overall') {
        middleLabel = 'Grand Mentors';
        subLabel = '(Combined Metrics)';
      } else {
        middleLabel = 'Top Nectar Givers';
        subLabel = '(Top Rated Tutors)';
      }
    }

    // Determine which value to show on the right column based on sortBy and selectedRole
    String getRightLabel() {
      if (selectedRole == 'Student') {
        if (sortBy == 'sessions') {
          return 'Sessions Attended';
        } else {
          return 'Points';
        }
      } else {
        if (sortBy == 'sessions') {
          return 'Sessions';
        } else if (sortBy == 'rating') {
          return 'Average Rating';
        } else {
          return 'Overall';
        }
      }
    }

    String getRightValue(Map<String, dynamic> user) {
      if (selectedRole == 'Student') {
        if (sortBy == 'sessions') {
          return '${user['sessions']}';
        } else {
          return '${user['sessions'] * 10}'; // Example points
        }
      } else {
        if (sortBy == 'sessions') {
          return '${user['sessions']}';
        } else if (sortBy == 'rating') {
          return user['rating'].toStringAsFixed(1);
        } else {
          return (user['sessions'] * user['rating']).toStringAsFixed(1);
        }
      }
    }

    Icon getRightIcon() {
      if (selectedRole == 'Student') {
        if (sortBy == 'sessions') {
          return const Icon(Icons.timeline, size: 22, color: Colors.black);
        } else {
          return const Icon(Icons.emoji_events, size: 22, color: Colors.amber);
        }
      } else {
        if (sortBy == 'sessions') {
          return const Icon(Icons.timeline, size: 22, color: Colors.black);
        } else if (sortBy == 'rating') {
          return const Icon(Icons.star, size: 22, color: Colors.amber);
        } else {
          return const Icon(Icons.leaderboard, size: 22, color: Colors.black);
        }
      }
    }

    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 219, 221, 202),
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                // Header
                Container(
                  width: double.infinity,
                  color: const Color.fromARGB(255, 254, 254, 179),
                  padding: const EdgeInsets.symmetric(
                    vertical: 16,
                    horizontal: 0,
                  ),
                  child: Column(
                    children: [
                      // Centered logo (removed 'Hive' text on the left)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          RemoteAsset(
                            'assets/images/skillhive_logo.png',
                            height: 48,
                            backendBase:
                                dotenv.env['API_BASE_URL'] ??
                                'http://localhost:3000',
                          ),
                        ],
                      ),
                      // Hall of Fame
                      const SizedBox(height: 2),
                      const Text(
                        'Hall of Fame',
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      // Dropdowns and Title
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 12,
                          horizontal: 16,
                        ),
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            // Reserve a portion of the width for each dropdown and let
                            // the title occupy remaining space. This prevents overflow
                            // on narrow screens.
                            final maxDropdownWidth =
                                (constraints.maxWidth > 0)
                                    ? (constraints.maxWidth * 0.22).clamp(
                                      80.0,
                                      160.0,
                                    )
                                    : 120.0;
                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                // Role Dropdown (constrained)
                                ConstrainedBox(
                                  constraints: BoxConstraints(
                                    maxWidth: maxDropdownWidth,
                                    minWidth: 72,
                                  ),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: Colors.black.withOpacity(0.07),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                    ),
                                    child: DropdownButton<String>(
                                      isExpanded: true,
                                      value: selectedRole,
                                      items:
                                          roles
                                              .map(
                                                (role) => DropdownMenuItem(
                                                  value: role,
                                                  child: Text(
                                                    role,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                      color: Colors.black,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                    ),
                                                  ),
                                                ),
                                              )
                                              .toList(),
                                      onChanged: (val) {
                                        setState(() {
                                          selectedRole = val!;
                                          if (selectedRole == 'Student' &&
                                              sortBy == 'rating') {
                                            sortBy = 'sessions';
                                          }
                                        });
                                        fetchLeaderboard();
                                      },
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: Colors.black,
                                      ),
                                      underline: Container(),
                                      borderRadius: BorderRadius.circular(8),
                                      dropdownColor: Colors.white,
                                    ),
                                  ),
                                ),

                                // Title (flexible)
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.center,
                                    children: [
                                      Text(
                                        middleLabel,
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 20,
                                        ),
                                      ),
                                      Text(
                                        subLabel,
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(fontSize: 14),
                                      ),
                                    ],
                                  ),
                                ),

                                // College Dropdown (constrained)
                                ConstrainedBox(
                                  constraints: BoxConstraints(
                                    maxWidth: maxDropdownWidth,
                                    minWidth: 72,
                                  ),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: Colors.black.withOpacity(0.07),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                    ),
                                    child: DropdownButton<String>(
                                      isExpanded: true,
                                      value: selectedCollege,
                                      items:
                                          colleges
                                              .map(
                                                (college) => DropdownMenuItem(
                                                  value: college,
                                                  child: Text(
                                                    college,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                      color: Colors.black,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                    ),
                                                  ),
                                                ),
                                              )
                                              .toList(),
                                      onChanged: (val) {
                                        setState(() {
                                          selectedCollege = val!;
                                        });
                                        fetchLeaderboard();
                                      },
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: Colors.black,
                                      ),
                                      underline: Container(),
                                      borderRadius: BorderRadius.circular(8),
                                      dropdownColor: Colors.white,
                                    ),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, thickness: 1),
                // Add extra space at the bottom for the floating popup
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.only(
                      bottom: 72,
                    ), // Add space for popup
                    itemCount: filtered.length,
                    itemBuilder: (context, i) {
                      final user = filtered[i];
                      final thisId = (user['user_id'] ?? user['id'] ?? '').toString();
                       // Decide whether this listed user is a tutor (various keys may hold role)
                      final roleCandidates = <dynamic>[
                        user['role'],
                        user['user_role'],
                        user['type'],
                        user['account_type'],
                        user['role_label'],
                        user['profile'],
                      ];
                      bool _userIsTutor() {
                        try {
                          for (final c in roleCandidates) {
                            if (c == null) continue;
                            final s = c.toString().toLowerCase();
                            if (s.contains('tutor') || s.contains('teacher'))
                              return true;
                          }
                          // check boolean-ish flags
                          final flag =
                              (user['is_tutor'] ??
                                      user['isTutor'] ??
                                      user['isTeacher'] ??
                                      '')
                                  .toString()
                                  .toLowerCase();
                          if (flag == '1' || flag == 'true' || flag == 'yes')
                            return true;
                        } catch (_) {}
                        return false;
                      }

                      // Treat the listed user as a tutor if either the current
                      // leaderboard filter is 'Tutor' or the user's role fields indicate tutor
                      final isTutorUser = selectedRole == 'Tutor' || _userIsTutor();

                      // For tutors we always show the tutor border; for others we'll
                      // try to fetch the active inventory border for that user (on_use == 1)
                      final String tutorBorderAsset = 'assets/images/profile_icons/tutor_border.png';

                      // Improved card layout for leaderboard item
                      return Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12.0,
                          vertical: 6.0,
                        ),
                        child: Card(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 6,
                          clipBehavior: Clip.antiAlias,
                          child: Container(
                            color: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            child: Row(
                              children: [
                                // Index / rank circle
                                Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    color: Colors.grey[100],
                                    shape: BoxShape.circle,
                                  ),
                                  child: Center(
                                    child: Text(
                                      '${i + 1}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),

                                // Avatar + decorative border: draw profile image first so it sits behind the border
                                SizedBox(
                                  width: 84,
                                  height: 84,
                                  child: Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      // profile image drawn first (behind border)
                                      Positioned.fill(
                                        child: Padding(
                                          padding: const EdgeInsets.all(10.0),
                                          child: ClipOval(
                                            child: RemoteAsset(
                                              (user['profile_pic_url'] ??
                                                      user['profilePic'] ??
                                                      user['profilePicUrl'] ??
                                                      learnerProfilePicture)
                                                  .toString(),
                                              backendBase:
                                                  dotenv.env['API_BASE_URL'] ??
                                                  '',
                                              fit: BoxFit.cover,
                                            ),
                                          ),
                                        ),
                                      ),

                                      // decorative border on top of the profile image
                                      Positioned.fill(
                                        child: isTutorUser
                                            ? RemoteAsset(
                                                tutorBorderAsset,
                                                backendBase:
                                                    dotenv.env['API_BASE_URL'] ?? '',
                                                fit: BoxFit.cover,
                                              )
                                            : FutureBuilder<String?>(
                                                future: _fetchUserActiveBorder(thisId),
                                                builder: (ctx, snap) {
                                                  if (snap.connectionState == ConnectionState.waiting) {
                                                    final fallback = (user['profileBorder'] ?? user['profile_border'] ?? user['profileBorderUrl'] ?? user['profile_border_url'] ?? learnerProfileBorder).toString();
                                                    return RemoteAsset(
                                                      fallback,
                                                      backendBase: dotenv.env['API_BASE_URL'] ?? '',
                                                      fit: BoxFit.cover,
                                                    );
                                                  }
                                                  final resolved = snap.data;
                                                  if (resolved != null && resolved.isNotEmpty) {
                                                    return RemoteAsset(
                                                      resolved,
                                                      backendBase: dotenv.env['API_BASE_URL'] ?? '',
                                                      fit: BoxFit.cover,
                                                    );
                                                  }
                                                  final fallback = (user['profileBorder'] ?? user['profile_border'] ?? user['profileBorderUrl'] ?? user['profile_border_url'] ?? learnerProfileBorder).toString();
                                                  return RemoteAsset(
                                                    fallback,
                                                    backendBase: dotenv.env['API_BASE_URL'] ?? '',
                                                    fit: BoxFit.cover,
                                                  );
                                                },
                                              ),
                                      ),
                                    ],
                                  ),
                                ),

                                const SizedBox(width: 12),

                                // Name, meta
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              (user['name'] ??
                                                      user['fullname'] ??
                                                      user['fullname'] ??
                                                      'Unknown')
                                                  .toString(),
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 16,
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          // optional trophy/medal indicator
                                          if ((user['medal'] ??
                                                  user['trophy'] ??
                                                  '') !=
                                              '')
                                            const Icon(
                                              Icons.emoji_events,
                                              size: 16,
                                              color: Colors.amber,
                                            ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        (user['course'] ?? user['year'] ?? '')
                                            .toString(),
                                        style: const TextStyle(
                                          color: Colors.black54,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                                // Right-side metric
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Row(
                                      children: [
                                        getRightIcon(),
                                        const SizedBox(width: 6),
                                        Text(
                                          getRightValue(user),
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 16,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      getRightLabel(),
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: Colors.black54,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
            // Floating popup bar
            Positioned(
              left: 0,
              right: 0,
              bottom: 16,
              child: Center(
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.yellow[700],
                    borderRadius: BorderRadius.circular(32),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.08),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 4,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: Icon(
                          Icons.timeline,
                          color:
                              sortBy == 'sessions'
                                  ? Colors.black
                                  : Colors.white,
                        ),
                        onPressed: () {
                          setState(() {
                            sortBy = 'sessions';
                            fetchLeaderboard();
                          });
                        },
                      ),
                      if (selectedRole == 'Tutor')
                        IconButton(
                          icon: Icon(
                            Icons.star,
                            color:
                                sortBy == 'rating'
                                    ? Colors.black
                                    : Colors.white,
                          ),
                          onPressed: () {
                            setState(() {
                              sortBy = 'rating';
                              fetchLeaderboard();
                            });
                          },
                        ),
                      IconButton(
                        icon: Icon(
                          Icons.leaderboard,
                          color:
                              sortBy == 'overall' ? Colors.black : Colors.white,
                        ),
                        onPressed: () {
                          setState(() {
                            sortBy = 'overall';
                            fetchLeaderboard();
                          });
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
            // Add the floating mission widget
            FloatingMission(
              dailyMissions: mockDailyMissions,
              weeklyMissions: mockWeeklyMissions,
            ),
            // show loading overlay when fetching
            if (_loading)
              Positioned.fill(
                child: Container(
                  color: Colors.black.withOpacity(0.25),
                  child: const Center(child: CircularProgressIndicator()),
                ),
              ),
          ],
        ),
      ),
      bottomNavigationBar: Consumer<NotificationCountProvider>(
        builder:
            (ctx, notifier, _) => AppBottomNav(
              currentIndex: 2,
              onTap: (index) {},
              unreadNotifications: notifier.count,
            ),
      ),
    );
  }
}
