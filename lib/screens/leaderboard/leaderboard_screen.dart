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
                      // Hive + Logo
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text(
                            'Hive',
                            style: TextStyle(
                              fontSize: 36,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(width: 8),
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
                      return Container(
                        margin: const EdgeInsets.symmetric(vertical: 2),
                        child: Card(
                          color: Colors.white, // <-- Set card color to white
                          elevation: 0,
                          margin: EdgeInsets.zero,
                          shape: const RoundedRectangleBorder(
                            borderRadius: BorderRadius.zero,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: 8,
                              horizontal: 8,
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Text(
                                  '${i + 1}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 22,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                // avatar / profile image (prefer ProfileNotifier for current user)
                                ClipOval(
                                  child: FutureBuilder<String?>(
                                    future: SharedPreferences.getInstance()
                                        .then((p) => p.getString('user_id')),
                                    builder: (ctx, sp) {
                                      final currentUserId =
                                          sp.data?.toString() ?? '';
                                      final thisId =
                                          (user['user_id'] ?? user['id'] ?? '')
                                              .toString();
                                      final isCurrent =
                                          currentUserId.isNotEmpty &&
                                          thisId.isNotEmpty &&
                                          currentUserId == thisId;
                                      if (isCurrent) {
                                        return ValueListenableBuilder<String?>(
                                          valueListenable:
                                              ProfileNotifier.profilePic,
                                          builder: (c, pic, _) {
                                            final src =
                                                (pic != null && pic.isNotEmpty)
                                                    ? pic
                                                    : (user['profile_pic_url'] ??
                                                        user['profilePic'] ??
                                                        user['profilePicUrl'] ??
                                                        '');
                                            final s = src?.toString() ?? '';
                                            if (s.isEmpty)
                                              return const Icon(
                                                Icons.person,
                                                color: Colors.black,
                                                size: 32,
                                              );
                                            final norm = s.replaceAll(
                                              '\\',
                                              '/',
                                            );
                                            return RemoteAsset(
                                              norm.startsWith('assets/')
                                                  ? norm
                                                  : (norm.startsWith('http')
                                                      ? norm
                                                      : 'assets/' +
                                                          norm.replaceFirst(
                                                            RegExp(r'^/+'),
                                                            '',
                                                          )),
                                              width: 48,
                                              height: 48,
                                              fit: BoxFit.cover,
                                              backendBase:
                                                  dotenv.env['API_BASE_URL'] ??
                                                  'http://localhost:3000',
                                            );
                                          },
                                        );
                                      }
                                      // Not current user: original behaviour
                                      final profile =
                                          user['profile_pic_url'] ??
                                          user['profilePic'] ??
                                          user['profilePicUrl'] ??
                                          '';
                                      final src = profile?.toString() ?? '';
                                      if (src.isEmpty)
                                        return const Icon(
                                          Icons.person,
                                          color: Colors.black,
                                          size: 32,
                                        );
                                      final norm = src.replaceAll('\\', '/');
                                      return RemoteAsset(
                                        norm.startsWith('assets/')
                                            ? norm
                                            : (norm.startsWith('http')
                                                ? norm
                                                : 'assets/' +
                                                    norm.replaceFirst(
                                                      RegExp(r'^/+'),
                                                      '',
                                                    )),
                                        width: 48,
                                        height: 48,
                                        fit: BoxFit.cover,
                                        backendBase:
                                            dotenv.env['API_BASE_URL'] ??
                                            'http://localhost:3000',
                                      );
                                    },
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Text(
                                            user['name'],
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 17,
                                            ),
                                          ),
                                          if (i == 0)
                                            const Padding(
                                              padding: EdgeInsets.only(left: 6),
                                              child: Icon(
                                                Icons.emoji_events,
                                                color: Color(0xFFFFD700),
                                                size: 22,
                                              ),
                                            )
                                          else if (i == 1)
                                            const Padding(
                                              padding: EdgeInsets.only(left: 6),
                                              child: Icon(
                                                Icons.emoji_events,
                                                color: Colors.grey,
                                                size: 22,
                                              ),
                                            )
                                          else if (i == 2)
                                            const Padding(
                                              padding: EdgeInsets.only(left: 6),
                                              child: Icon(
                                                Icons.emoji_events,
                                                color: Color(0xFFCD7F32),
                                                size: 22,
                                              ),
                                            ),
                                        ],
                                      ),
                                      Text(
                                        user['year'],
                                        style: const TextStyle(fontSize: 13),
                                      ),
                                      Text(
                                        user['course'],
                                        style: const TextStyle(fontSize: 12),
                                      ),
                                      // show college (backend may return 'Unknown')
                                      Text(
                                        (user['college'] ?? 'Unknown')
                                            .toString(),
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Row(
                                      children: [
                                        getRightIcon(),
                                        const SizedBox(width: 4),
                                        Text(
                                          getRightValue(user),
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 18,
                                          ),
                                        ),
                                      ],
                                    ),
                                    Text(
                                      getRightLabel(),
                                      style: const TextStyle(fontSize: 12),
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
