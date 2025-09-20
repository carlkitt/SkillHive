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
import 'package:skillhive/screens/tutor/waiting_screen.dart';
import 'package:skillhive/services/session_service.dart';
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
  late Future<List<Map<String, dynamic>>> _bookingsFuture;
  late Future<String?> _borderFuture; // cached border future

  @override
  void initState() {
    super.initState();
    _userStatsFuture = _initUserStats();
    _borderFuture = _loadBorderForUser();
    _bookingsFuture = _loadBookingsForUser();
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

  // Refresh bookings (call after changes)
  void _refreshBookings() {
    setState(() {
      _bookingsFuture = _loadBookingsForUser();
    });
  }

  Future<List<Map<String, dynamic>>> _loadBookingsForUser() async {
    final uid = await _getUserIdFromPrefs();
    if (uid == null) return [];
    return fetchBookingsForUser(uid);
  }

  Future<List<Map<String, dynamic>>> fetchBookingsForUser(String userId) async {
    try {
      final resp = await http.get(
        Uri.parse('${dotenv.env['API_BASE_URL']}/api/user/$userId/bookings'),
      );
      if (resp.statusCode != 200) return [];
      final data = jsonDecode(resp.body);
      if (data is List) {
        return data.map<Map<String, dynamic>>((e) => _normalizeBooking(e)).toList();
      }
      if (data is Map && data['bookings'] is List) {
        return (data['bookings'] as List).map<Map<String, dynamic>>((e) => _normalizeBooking(e)).toList();
      }
      return [];
    } catch (_) {
      return [];
    }
  }

  Map<String, dynamic> _normalizeBooking(dynamic raw) {
    final Map<String, dynamic> b = (raw is Map) ? Map<String, dynamic>.from(raw) : {};
    // bookings table joins available_times (id) and sessions (session_id)
    final at = b['available_time'] ?? b['available_time_record'] ?? b['available_time_item'] ?? b['available_time_id'] ?? {};
    final session = b['session'] ?? b['session_record'] ?? b['session_item'] ?? b['session_id_record'] ?? {};

    String topicTitle = '';
    String topicDescription = '';
    String day = '';
    String time = '';
    String sessionTitle = '';
    dynamic sessionPrice = '';

    try {
      if (at is Map) {
        topicTitle = (at['topic_title'] ?? at['topic'] ?? '') as String;
        topicDescription = (at['topic_description'] ?? at['topic_desc'] ?? '') as String;
        day = (at['day'] ?? '') as String;
        time = (at['time'] ?? '') as String;
      }
    } catch (_) {}
    try {
      if (session is Map) {
        sessionTitle = (session['title'] ?? session['session_title'] ?? '') as String;
        sessionPrice = (session['price'] ?? session['price_charged'] ?? session['price_before'] ?? '') ;
      }
    } catch (_) {}

    return {
      'id': b['id'] ?? b['booking_id'] ?? null,
      'topic_title': topicTitle,
      'topic_description': topicDescription,
      'day': day,
      'time': time,
      'session_title': sessionTitle,
      'session_price': sessionPrice,
      'raw': b,
    };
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

  // Compute the next DateTime occurrence for a booking using its 'day' and 'time' fields.
  DateTime? _nextOccurrenceForBooking(Map<String, dynamic> b) {
    try {
      final dayStr = (b['day'] ?? '').toString().trim();
      final timeStr = (b['time'] ?? '').toString().trim();
      if (dayStr.isEmpty || timeStr.isEmpty) return null;

      final dayMap = {
        'monday': DateTime.monday,
        'tuesday': DateTime.tuesday,
        'wednesday': DateTime.wednesday,
        'thursday': DateTime.thursday,
        'friday': DateTime.friday,
        'saturday': DateTime.saturday,
        'sunday': DateTime.sunday,
      };
      final targetWeekday = dayMap[dayStr.toLowerCase()];
      if (targetWeekday == null) return null;

      // Extract first time like 'HH:MM' from the time string
      final reg = RegExp(r'(\d{1,2}:\d{2})');
      final m = reg.firstMatch(timeStr);
      if (m == null) return null;
      final start = m.group(1)!;
      final parts = start.split(':');
      final hour = int.tryParse(parts[0]) ?? 0;
      final minute = int.tryParse(parts[1]) ?? 0;

      final now = DateTime.now();
      // Compute days until target weekday
      int daysDiff = targetWeekday - now.weekday;
      if (daysDiff < 0) daysDiff += 7;

      DateTime candidate = DateTime(now.year, now.month, now.day, hour, minute).add(Duration(days: daysDiff));
      // If candidate already passed (same day but earlier), move to next week
      if (candidate.isBefore(now)) candidate = candidate.add(const Duration(days: 7));
      return candidate;
    } catch (_) {
      return null;
    }
  }

  // Return a new list sorted by the next occurrence datetime (closest upcoming first).
  List<Map<String, dynamic>> _sortBookingsByNextOccurrence(List<dynamic> bookings) {
    final cloned = bookings.map<Map<String, dynamic>>((e) => (e is Map) ? Map<String, dynamic>.from(e) : <String, dynamic>{}).toList();
    final farFuture = DateTime.now().add(const Duration(days: 365 * 100));
    cloned.sort((a, b) {
      final da = _nextOccurrenceForBooking(a) ?? farFuture;
      final db = _nextOccurrenceForBooking(b) ?? farFuture;
      return da.compareTo(db);
    });
    return cloned;
  }

  // Return human label for booking status
  String _statusLabel(Map<String, dynamic> raw) {
    final s = (raw['status'] ?? raw['booking_status'] ?? raw['state'] ?? '').toString().toLowerCase();
    if (s == 'pending' || s == 'awaiting' || s == 'waiting') return 'Pending';
    if (s == 'accepted' || s == 'accepted_by_tutor' || s == 'accept') return 'Accepted';
    if (s == 'rejected' || s == 'declined') return 'Rejected';
    if (s.isNotEmpty) return s[0].toUpperCase() + s.substring(1);
    return 'Unknown';
  }

  // Return a color for the status badge
  Color _statusColor(Map<String, dynamic> raw) {
    final s = (raw['status'] ?? raw['booking_status'] ?? raw['state'] ?? '').toString().toLowerCase();
    if (s == 'pending' || s == 'awaiting' || s == 'waiting') return Colors.orange;
    if (s == 'accepted' || s == 'accepted_by_tutor' || s == 'accept') return Colors.green;
    if (s == 'rejected' || s == 'declined') return Colors.red;
    return Colors.grey;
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
                    _refreshBookings();
                  }
                } else if (selected == 'inventory') {
                  await Navigator.pushNamed(context, '/user_inventory');
                  _refreshBorder();
                  _refreshBookings();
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
                _refreshBookings();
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
              SingleChildScrollView(
                padding: EdgeInsets.only(bottom: kBottomNavigationBarHeight + 32),
                child: Column(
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

                  // Chat card + Bookings list
                  Card(
                    margin: const EdgeInsets.symmetric(horizontal: 16),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          GestureDetector(
                            onTap: () => Navigator.pushNamed(context, '/messenger'),
                            child: Row(
                              children: const [
                                Icon(Icons.phone, color: Colors.black54),
                                SizedBox(width: 12),
                                Expanded(
                                  child: Text('Chat with SkillHive', style: TextStyle(fontSize: 16)),
                                ),
                                Icon(Icons.chevron_right, color: Colors.black26),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),

                          FutureBuilder<List<Map<String, dynamic>>>(
                            future: _bookingsFuture,
                            builder: (context, snap) {
                              if (snap.connectionState == ConnectionState.waiting) {
                                return const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 8.0),
                                  child: Center(child: SizedBox(height: 24, width: 24, child: CircularProgressIndicator(strokeWidth: 2))),
                                );
                              }
                              final rawList = snap.data ?? [];
                              final list = _sortBookingsByNextOccurrence(rawList);
                              if (list.isEmpty) {
                                return const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 8.0),
                                  child: Text('You have no bookings yet.', style: TextStyle(color: Colors.black54)),
                                );
                              }
                              return Column(
                                children: list.map((b) {
                                  final raw = (b['raw'] is Map) ? Map<String, dynamic>.from(b['raw']) : <String, dynamic>{};
                                  final sessionId = (raw['session_id'] ?? raw['session']?['session_id'] ?? '').toString();
                                  final sessionTitle = (b['session_title'] ?? '')?.toString() ?? '';
                                  final topicTitle = (b['topic_title'] ?? '')?.toString() ?? '';
                                  final topicDesc = (b['topic_description'] ?? '')?.toString() ?? '';
                                  final timeLabel = '${(b['day'] ?? '').toString()} ${(b['time'] ?? '').toString()}'.trim();

                                  return InkWell(
                                    onTap: () async {
                                      // Resolve session id robustly from booking shapes
                                      String resolvedSessionId = sessionId;
                                      if (resolvedSessionId.isEmpty) {
                                        try {
                                          final candidate = raw['session'] ?? raw['session_record'] ?? raw['session_item'] ?? raw['session_id'] ?? raw['sessionId'];
                                          if (candidate is Map) {
                                            resolvedSessionId = (candidate['id'] ?? candidate['session_id'] ?? candidate['sessionId'] ?? '').toString();
                                          } else if (candidate != null) {
                                            resolvedSessionId = candidate.toString();
                                          }
                                        } catch (_) {}
                                      }
                                      if (resolvedSessionId.isEmpty) return;

                                      // Preferred path: load the session payload (same as notifications launcher)
                                      int? sid;
                                      try {
                                        sid = int.tryParse(resolvedSessionId);
                                      } catch (_) {
                                        sid = null;
                                      }

                                      List<Map<String, String>> studentsList = [];

                                      try {
                                        if (sid != null) {
                                          final sessionPayload = await SessionApi.loadSessionPayload(sid);

                                          // Try to determine available_time id from booking raw
                                          int? atId;
                                          try {
                                            final atRaw = raw['available_time'] ?? raw['available_time_record'] ?? raw['available_time_item'] ?? raw['available_time_id'] ?? raw['availableTimeId'] ?? raw['available_time'];
                                            if (atRaw is int) atId = atRaw;
                                            else if (atRaw is String) atId = int.tryParse(atRaw);
                                            else if (atRaw is Map) {
                                              final idc = atRaw['id'] ?? atRaw['available_time_id'] ?? atRaw['available_time'];
                                              if (idc is int) atId = idc; else if (idc is String) atId = int.tryParse(idc);
                                            }
                                          } catch (_) {}

                                          // If we have an available_time id, query the bookings debug endpoint to get bookings for that slot
                                          final env = dotenv.env['API_BASE_URL'];
                                          final base = env != null && env.isNotEmpty ? env : 'http://10.0.2.2:3000';
                                          final prefs = await SharedPreferences.getInstance();
                                          final token = prefs.getString('jwt_token') ?? '';

                                          if (atId != null) {
                                            try {
                                              final url = '$base/api/bookings/debug/available/$atId';
                                              final resp = await http.get(Uri.parse(url), headers: {if (token.isNotEmpty) 'Authorization': 'Bearer $token'});
                                              if (resp.statusCode == 200) {
                                                final decoded = jsonDecode(resp.body);
                                                // If we get bookings list, extract user ids or student maps
                                                final bookingRows = (decoded is Map && decoded['bookings'] is List) ? decoded['bookings'] as List : (decoded is List ? decoded : <dynamic>[]);
                                                final userIds = <int>{};
                                                final extractedStudents = <Map<String, String>>[];
                                                for (final br in bookingRows) {
                                                  if (br is Map) {
                                                    // If booking entry has nested student/user map
                                                    final maybeStudent = br['student'] ?? br['user'] ?? br['students'] ?? br['participant'];
                                                    if (maybeStudent is Map) {
                                                      final name = (maybeStudent['full_name'] ?? maybeStudent['student_name'] ?? maybeStudent['name'] ?? '').toString();
                                                      final profile = (maybeStudent['profile_pic_url'] ?? maybeStudent['profile'] ?? maybeStudent['avatar'] ?? '').toString();
                                                      if (name.isNotEmpty || profile.isNotEmpty) extractedStudents.add({'full_name': name, 'profile_pic_url': profile});
                                                      continue;
                                                    }

                                                    // Otherwise, collect user_id for later lookup
                                                    final rawUid = br['user_id'] ?? br['userId'] ?? br['user'];
                                                    if (rawUid is int) userIds.add(rawUid);
                                                    else if (rawUid is String) {
                                                      final parsed = int.tryParse(rawUid);
                                                      if (parsed != null) userIds.add(parsed);
                                                    }
                                                  }
                                                }

                                                // If we extracted student maps directly, use them
                                                if (extractedStudents.isNotEmpty) {
                                                  studentsList.addAll(extractedStudents);
                                                }

                                                // If we have user ids, fetch their profiles
                                                if (userIds.isNotEmpty) {
                                                  for (final uid in userIds) {
                                                    try {
                                                      final userCandidates = [
                                                        '$base/api/users/$uid',
                                                        '$base/api/user/$uid',
                                                        '$base/api/users?id=$uid',
                                                        '$base/api/users?user_id=$uid',
                                                      ];
                                                      for (final uurl in userCandidates) {
                                                        try {
                                                          final uresp = await http.get(Uri.parse(uurl), headers: {if (token.isNotEmpty) 'Authorization': 'Bearer $token'});
                                                          if (uresp.statusCode != 200) continue;
                                                          final udec = jsonDecode(uresp.body);
                                                          Map<String, dynamic>? userMap;
                                                          if (udec is Map) {
                                                            if (udec.containsKey('user') && udec['user'] is Map) userMap = Map<String, dynamic>.from(udec['user']);
                                                            else if (udec.containsKey('data') && udec['data'] is Map) userMap = Map<String, dynamic>.from(udec['data']);
                                                            else if (udec.containsKey('users') && udec['users'] is List && udec['users'].isNotEmpty) {
                                                              final first = udec['users'][0];
                                                              if (first is Map) userMap = Map<String, dynamic>.from(first);
                                                            } else {
                                                              userMap = Map<String, dynamic>.from(udec);
                                                            }
                                                          } else if (udec is List && udec.isNotEmpty && udec[0] is Map) {
                                                            userMap = Map<String, dynamic>.from(udec[0]);
                                                          }

                                                          if (userMap != null) {
                                                            final name = (userMap['full_name'] ?? userMap['name'] ?? userMap['username'] ?? '').toString();
                                                            final profile = (userMap['profile_pic_url'] ?? userMap['profile'] ?? userMap['avatar'] ?? '').toString();
                                                            studentsList.add({'full_name': name, 'profile_pic_url': profile});
                                                            break;
                                                          }
                                                        } catch (_) {}
                                                      }
                                                    } catch (_) {}
                                                  }
                                                }
                                              }
                                            } catch (_) {}
                                          }

                                          // If no students found via bookings, fall back to sessionPayload students or booking raw
                                          if (studentsList.isEmpty) {
                                            final spStudents = sessionPayload['students'];
                                            if (spStudents is List && spStudents.isNotEmpty) {
                                              for (final s in spStudents) {
                                                if (s is Map) {
                                                  final name = (s['full_name'] ?? s['student_name'] ?? s['name'] ?? '').toString();
                                                  final profile = (s['profile_pic_url'] ?? s['profile'] ?? '').toString();
                                                  if (name.isNotEmpty || profile.isNotEmpty) studentsList.add({'full_name': name, 'profile_pic_url': profile});
                                                }
                                              }
                                            }
                                          }
                                        }
                                      } catch (_) {}

                                      // final fallback: try to extract from booking raw directly (existing behavior)
                                      if (studentsList.isEmpty) {
                                        try {
                                          final dynamic maybeStudents = raw['students'] ?? raw['participants'] ?? raw['attendees'] ?? raw['users'] ?? raw['booking_users'];
                                          if (maybeStudents is List) {
                                            for (final s in maybeStudents) {
                                              if (s is Map) {
                                                final name = (s['full_name'] ?? s['fullName'] ?? s['name'] ?? s['student_name'] ?? s['user_name'] ?? '').toString();
                                                final profile = (s['profile_pic_url'] ?? s['profile'] ?? s['avatar'] ?? s['profile_pic'] ?? s['image'] ?? '').toString();
                                                if (name.isNotEmpty || profile.isNotEmpty) studentsList.add({'full_name': name, 'profile_pic_url': profile});
                                              }
                                            }
                                          }
                                        } catch (_) {}
                                      }

                                      // Determine booking status if available in raw
                                      final status = (raw['status'] ?? raw['booking_status'] ?? raw['state'] ?? '').toString().toLowerCase();

                                      // If pending, show waiting dialog
                                      if (status == 'pending' || status == 'awaiting' || status == 'waiting') {
                                        showDialog<void>(
                                          context: context,
                                          builder: (ctx) => AlertDialog(
                                            title: const Text('Waiting for tutor'),
                                            content: const Text("Your booking is pending. Waiting for the tutor's response."),
                                            actions: [
                                              TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('OK')),
                                            ],
                                          ),
                                        );
                                        return;
                                      }

                                      // If rejected, show tutor name and tutor_reason
                                      if (status == 'rejected' || status == 'declined') {
                                        String tutorName = raw['tutor_name']?.toString() ?? raw['tutor_full_name']?.toString() ?? '';
                                        final tutorReason = raw['tutor_reason']?.toString() ?? raw['reason']?.toString() ?? 'No reason provided.';
                                        // If tutorName missing, try to fetch tutor profile by tutor_id
                                        if (tutorName.isEmpty) {
                                          try {
                                            final tid = raw['tutor_id'] ?? raw['tutor'] ?? raw['tutor_user_id'];
                                            if (tid != null) {
                                              final env = dotenv.env['API_BASE_URL'];
                                              final base = env != null && env.isNotEmpty ? env : 'http://10.0.2.2:3000';
                                              final resp = await http.get(Uri.parse('$base/api/users/$tid'));
                                              if (resp.statusCode == 200) {
                                                final dec = jsonDecode(resp.body);
                                                Map<String, dynamic>? um;
                                                if (dec is Map && dec.containsKey('user')) um = Map<String, dynamic>.from(dec['user']);
                                                else if (dec is Map && dec.containsKey('data')) um = Map<String, dynamic>.from(dec['data']);
                                                else if (dec is Map) um = Map<String, dynamic>.from(dec);
                                                if (um != null) tutorName = (um['full_name'] ?? um['name'] ?? um['username'] ?? '').toString();
                                              }
                                            }
                                          } catch (_) {}
                                        }

                                        showDialog<void>(
                                          context: context,
                                          builder: (ctx) => AlertDialog(
                                            title: Text('Booking Rejected by ${tutorName.isNotEmpty ? tutorName : 'the tutor'}'),
                                            content: Text(tutorReason),
                                            actions: [
                                              TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('OK')),
                                            ],
                                          ),
                                        );
                                        return;
                                      }

                                      // Otherwise (accepted/other) continue to WaitingScreen
                                      // Navigate to WaitingScreen with filtered students
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => WaitingScreen(
                                            sessionId: resolvedSessionId,
                                            sessionTitle: sessionTitle,
                                            tutorName: raw['tutor_name']?.toString() ?? raw['tutor']?.toString() ?? '',
                                            tutorProfileUrl: raw['tutor_profile']?.toString() ?? raw['tutor_profile_url']?.toString() ?? '',
                                            tutorBadge: raw['tutor_badge']?.toString() ?? '',
                                            students: studentsList,
                                            topicTitle: topicTitle,
                                            topicDescription: topicDesc,
                                            timeLabel: timeLabel,
                                          ),
                                        ),
                                      );
                                    },
                                    child: Card(
                                      color: Colors.white,
                                      margin: const EdgeInsets.only(top: 8.0),
                                      child: Stack(
                                        alignment: Alignment.topCenter,
                                        children: [
                                          Positioned(
                                            top: 8,
                                            child: Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                              decoration: BoxDecoration(
                                                color: _statusColor(raw),
                                                borderRadius: BorderRadius.circular(12),
                                                boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0,2))],
                                              ),
                                              child: Text(
                                                _statusLabel(raw),
                                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                                              ),
                                            ),
                                          ),
                                          Padding(
                                            padding: const EdgeInsets.all(12.0),
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Row(
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  children: [
                                                    Expanded(
                                                      child: Text(topicTitle, style: const TextStyle(fontWeight: FontWeight.bold)),
                                                    ),
                                                    const SizedBox(width: 8),
                                                    ConstrainedBox(
                                                      constraints: const BoxConstraints(maxWidth: 120),
                                                      child: Text(
                                                        '₱${b['session_price'] ?? ''}',
                                                        style: const TextStyle(
                                                          color: Colors.black87,
                                                          fontWeight: FontWeight.bold,
                                                        ),
                                                        textAlign: TextAlign.right,
                                                        overflow: TextOverflow.ellipsis,
                                                        maxLines: 1,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                            if (topicDesc.toString().isNotEmpty)
                                              Padding(
                                                padding: const EdgeInsets.only(top: 6.0),
                                                child: Text(topicDesc, style: const TextStyle(color: Colors.black87)),
                                              ),
                                            const SizedBox(height: 8),
                                            Row(
                                              children: [
                                                Expanded(
                                                  child: Text(
                                                    timeLabel,
                                                    style: const TextStyle(color: Colors.black54),
                                                    overflow: TextOverflow.ellipsis,
                                                    maxLines: 1,
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                Flexible(
                                                  flex: 0,
                                                  child: ConstrainedBox(
                                                    constraints: const BoxConstraints(maxWidth: 160),
                                                    child: Text(
                                                      sessionTitle.isNotEmpty ? sessionTitle : '',
                                                      style: const TextStyle(color: Colors.black54),
                                                      textAlign: TextAlign.right,
                                                      overflow: TextOverflow.ellipsis,
                                                      maxLines: 1,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                        ],
                                  )));
                                }).toList(),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),

                    const SizedBox(height: 8),
                  ],
                ),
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
