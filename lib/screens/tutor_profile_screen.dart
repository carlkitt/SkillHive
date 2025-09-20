import 'package:flutter/material.dart';
import 'package:skillhive/models/tutor.dart';
import 'package:skillhive/models/session_info.dart';
import 'package:skillhive/models/feedback.dart';
import 'package:skillhive/utils/image_helper.dart';
import 'package:skillhive/api/fetch_tutor_and_feedback.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:skillhive/widgets/app_bottom_nav.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:skillhive/services/booking_service.dart';
import 'package:skillhive/screens/create_session_screen.dart';
import 'package:skillhive/screens/category/recommend_category_screen.dart';
import 'package:skillhive/widgets/remote_asset.dart';

/// TutorProfileScreen
/// A feature-rich tutor profile screen that shows: header with avatar,
/// quick chat, availability chips, sessions list and reviews summary.
/// This is a self-contained, reusable screen. Pass a `Tutor` and lists
/// of `SessionInfo` and `FeedbackModel`.
class TutorProfileScreen extends StatefulWidget {
  final Tutor tutor;

  const TutorProfileScreen({Key? key, required this.tutor}) : super(key: key);

  @override
  State<TutorProfileScreen> createState() => _TutorProfileScreenState();
}

class _TutorProfileScreenState extends State<TutorProfileScreen> {
  List<SessionInfo> sessions = [];
  List<FeedbackModel> reviews = [];
  bool loadingSessions = true;
  bool loadingReviews = false;

  @override
  void initState() {
    super.initState();
    _loadSessions();
  }

  Future<void> _logout(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('jwt_token');
    await prefs.remove('user_id');
    Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
  }

  Future<void> _loadSessions() async {
    setState(() => loadingSessions = true);
    try {
      final list = await fetchSessionsForTutor(widget.tutor.id);
      // Filter sessions to those that belong to this tutor and remove duplicates
      final gid = widget.tutor.id.trim();
      // Strict match: only include sessions whose tutorId exactly equals the tutor's id
      final filtered =
          list.where((s) {
            final tid = s.tutorId.trim();
            if (gid.isEmpty) return true;
            return tid.isNotEmpty && tid == gid;
          }).toList();

      // Deduplicate by session id (last wins)
      final Map<String, SessionInfo> byId = {};
      for (final s in filtered) {
        byId[s.id.trim()] = s;
      }
      List<SessionInfo> finalList = byId.values.toList();

      // If filtering produced no matches, fall back to unique sessions from original list
      if (finalList.isEmpty) {
        final Map<String, SessionInfo> uniq = {};
        for (final s in list) uniq[s.id.trim()] = s;
        finalList = uniq.values.toList();
      }

      setState(() {
        sessions = finalList;
      });
    } catch (e) {
      // ignore and show empty
    } finally {
      setState(() => loadingSessions = false);
    }
  }

  Future<void> _loadAllReviews() async {
    if (loadingReviews) return;
    setState(() => loadingReviews = true);
    final fetched = <FeedbackModel>[];
    try {
      for (final s in sessions) {
        final r = await fetchFeedbacks(s.id, widget.tutor.id);
        fetched.addAll(r);
      }
      setState(() => reviews = fetched);
    } catch (e) {
      // ignore per-session failures
    } finally {
      setState(() => loadingReviews = false);
    }
  }

  // Helper to determine if the current logged-in user is a tutor
  Future<bool> _isCurrentUserTutor() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final rawCandidates = <String?>[
        prefs.getString('role'),
        prefs.getString('user_role'),
        prefs.getString('user_type'),
        prefs.getString('account_type'),
        prefs.getString('type'),
        prefs.getString('status'),
        prefs.getString('role_label'),
      ];
      String normalized(String? s) => (s ?? '').toString().trim().toLowerCase();
      for (final c in rawCandidates) {
        final n = normalized(c);
        if (n.contains('tutor') || n.contains('teacher')) return true;
      }
      // check JSON blobs
      final jsonBlobs = <String?>[
        prefs.getString('user'),
        prefs.getString('profile'),
      ];
      for (final blob in jsonBlobs) {
        if (blob == null || blob.isEmpty) continue;
        try {
          final Map<String, dynamic> m = jsonDecode(blob);
          final roleVal =
              (m['role'] ?? m['type'] ?? m['user_type'] ?? '').toString();
          final n = normalized(roleVal);
          if (n.contains('tutor') || n.contains('teacher')) return true;
        } catch (_) {}
      }
      // explicit flags
      final neg =
          (prefs.getString('is_tutor') ?? prefs.getString('isTutor') ?? '')
              .toString()
              .trim()
              .toLowerCase();
      if (neg == '1' || neg == 'true' || neg == 'yes') return true;
    } catch (_) {}
    return false;
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      height: 180,
      color: Colors.yellow[700],
      padding: const EdgeInsets.only(left: 16, right: 16, top: 18),
      child: Row(
        children: [
          // Avatar with ring and verified badge
          // Use a FutureBuilder to decide whether to show the special tutor border
          FutureBuilder<bool>(
            future: _isCurrentUserTutor(),
            builder: (ctx, roleSnap) {
              final isTutorUser = roleSnap.data == true;
              return Stack(
                alignment: Alignment.center,
                children: [
                  // Profile image (always behind the decorative border)
                  Container(
                    padding: const EdgeInsets.all(0),
                    child: CircleAvatar(
                      radius: 44,
                      backgroundColor: Colors.white,
                      backgroundImage: profileImageProvider(
                        widget.tutor.profileUrl,
                      ),
                      child:
                          profileImageProvider(widget.tutor.profileUrl) == null
                              ? const Icon(
                                Icons.person,
                                size: 48,
                                color: Colors.grey,
                              )
                              : null,
                    ),
                  ),

                  // If the current logged-in user is a tutor, overlay the tutor_border
                  if (isTutorUser)
                    SizedBox(
                      width: 110,
                      height: 110,
                      child: RemoteAsset(
                        'assets/images/profile_icons/tutor_border.png',
                        backendBase: dotenv.env['API_BASE_URL'] ?? '',
                        width: 110,
                        height: 110,
                        fit: BoxFit.cover,
                      ),
                    )
                  else
                    // fallback decorative gradient ring for non-tutor viewers
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(
                          colors: [Colors.orange, Colors.pinkAccent],
                        ),
                      ),
                      child: SizedBox(width: 88, height: 88),
                    ),

                  Positioned(
                    bottom: 2,
                    right: 2,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.yellow[700]!,
                          width: 2,
                        ),
                      ),
                      padding: const EdgeInsets.all(4),
                      child: const Icon(
                        Icons.verified,
                        size: 16,
                        color: Colors.black,
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(width: 12),
          // Title and small actions
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  widget.tutor.fullname.isNotEmpty
                      ? widget.tutor.fullname
                      : 'Unknown Tutor',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  widget.tutor.course,
                  style: const TextStyle(fontSize: 14, color: Colors.black87),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.chat_bubble_outline, size: 16),
                          const SizedBox(width: 6),
                          const Text('Chat with SkillHive'),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      icon: const Icon(Icons.settings),
                      color: Colors.black,
                      onPressed: () async {
                        final selected = await showMenu<String>(
                          context: context,
                          position: const RelativeRect.fromLTRB(200, 80, 16, 0),
                          items: const [
                            PopupMenuItem<String>(
                              value: 'settings',
                              child: Text('Settings'),
                            ),
                            PopupMenuItem<String>(
                              value: 'create',
                              child: Text('Create Session'),
                            ),
                            PopupMenuItem<String>(
                              value: 'recommend',
                              child: Text('Recommend Category'),
                            ),
                            PopupMenuItem<String>(
                              value: 'logout',
                              child: Text('Logout'),
                            ),
                          ],
                        );
                        if (selected == 'logout') {
                          await _logout(context);
                        } else if (selected == 'create') {
                          // Navigate to Create Session screen
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const CreateSessionScreen(),
                            ),
                          );
                        } else if (selected == 'recommend') {
                          // Navigate to Recommend Category screen
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const RecommendCategoryScreen(),
                            ),
                          );
                        } else if (selected == 'settings') {
                          // existing settings handling can be implemented here
                        }
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAvailability(BuildContext context) {
    if (widget.tutor.availableDays.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Availability',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children:
                widget.tutor.availableDays
                    .map((d) => Chip(label: Text(d)))
                    .toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildSessionsList(BuildContext context) {
    if (loadingSessions) {
      return const Padding(
        padding: EdgeInsets.all(16.0),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (sessions.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(16.0),
        child: Text(
          'No sessions available',
          style: TextStyle(color: Colors.black54),
        ),
      );
    }
    return Column(
      children:
          sessions.map((s) {
            return Card(
              margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: ListTile(
                leading: Container(
                  width: 72,
                  height: 56,
                  color: Colors.grey[200],
                  child: const Icon(Icons.image, color: Colors.black38),
                ),
                title: Text(
                  s.title,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Row(
                  children: [
                    Expanded(
                      child: Text(
                        // Prefer server-provided successfulSessions; fall back to tutor.totalSessions or a dash
                        '${s.successfulSessions > 0 ? s.successfulSessions.toString() : (widget.tutor.totalSessions > 0 ? widget.tutor.totalSessions.toString() : '—')} Booked',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                    Text(
                      s.rating.toStringAsFixed(1),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                onTap: () async {
                  // Show a small menu: View Reviews or Book Session
                  final choice = await showModalBottomSheet<String>(
                    context: context,
                    builder:
                        (ctx) => SafeArea(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              ListTile(
                                leading: const Icon(Icons.rate_review),
                                title: const Text('View Reviews'),
                                onTap: () => Navigator.of(ctx).pop('reviews'),
                              ),
                              ListTile(
                                leading: const Icon(Icons.book_online),
                                title: const Text('Request / Book Session'),
                                onTap: () => Navigator.of(ctx).pop('book'),
                              ),
                            ],
                          ),
                        ),
                  );

                  if (choice == 'reviews') {
                    final r = await fetchFeedbacks(s.id, widget.tutor.id);
                    if (!mounted) return;
                    showDialog(
                      context: context,
                      builder:
                          (_) => AlertDialog(
                            title: Text('Reviews for ${s.title}'),
                            content: SizedBox(
                              width: double.maxFinite,
                              child: ListView(
                                shrinkWrap: true,
                                children:
                                    r
                                        .map(
                                          (fb) => ListTile(
                                            leading: CircleAvatar(
                                              backgroundImage:
                                                  profileImageProvider(
                                                    fb.profileUrl,
                                                  ),
                                            ),
                                            title: Text(
                                              fb.name.isNotEmpty
                                                  ? fb.name
                                                  : 'Anonymous',
                                            ),
                                            subtitle: Text(fb.comment),
                                          ),
                                        )
                                        .toList(),
                              ),
                            ),
                          ),
                    );
                  } else if (choice == 'book') {
                    // Fetch available times for this session and offer booking
                    try {
                      final api = dotenv.env['API_BASE_URL'] ?? '';
                      final url = Uri.parse(
                        '$api/api/available-times?session_id=${s.id}',
                      );
                      final resp = await http.get(url);
                      if (resp.statusCode == 200) {
                        final at = jsonDecode(resp.body) as List<dynamic>;
                        if (!mounted) return;
                        if (at.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('No available times')),
                          );
                          return;
                        }
                        if (!mounted) return;
                        // show a dialog to pick an available time
                        final pick = await showDialog<dynamic>(
                          context: context,
                          builder:
                              (ctx) => AlertDialog(
                                title: Text('Available times for ${s.title}'),
                                content: SizedBox(
                                  width: double.maxFinite,
                                  child: ListView.builder(
                                    shrinkWrap: true,
                                    itemCount: at.length,
                                    itemBuilder: (c, i) {
                                      final item = at[i];
                                      final label =
                                          (item['day'] ?? item['Day'] ?? '') +
                                          ' ' +
                                          (item['time'] ??
                                              item['time_range'] ??
                                              '');
                                      final booked =
                                          item['booked']?.toString() ?? '';
                                      final cap =
                                          item['capacity']?.toString() ?? '';
                    // available id is read when user picks the item later
                                      return ListTile(
                                        title: Text(
                                          label.trim().isEmpty
                                              ? 'Slot ${i + 1}'
                                              : label,
                                        ),
                                        subtitle: Text(
                                          'Booked: $booked · Capacity: $cap',
                                        ),
                                        onTap:
                                            () => Navigator.of(ctx).pop(item),
                                      );
                                    },
                                  ),
                                ),
                              ),
                        );
                        if (pick == null) return;
                        final item = pick as Map<String, dynamic>;
                        final availId =
                            item['id'] ??
                            item['available_time_id'] ??
                            item['ID'];
                        
                        // If the current logged-in user is the tutor (session owner),
                        // do not create a booking record for this tutor.
                        final prefs = await SharedPreferences.getInstance();
                        final currentUserId = (prefs.getString('user_id') ?? prefs.getString('userId') ?? prefs.getString('student_id_no') ?? prefs.getString('student_id') ?? '').toString();
                        final ownerId = widget.tutor.id.toString();
                        final isOwner = currentUserId.isNotEmpty && ownerId.isNotEmpty && currentUserId.trim() == ownerId.trim();
                        Map<String, dynamic>? result;
                        if (!isOwner) {
                          try {
                            result = await BookingService.bookAvailableTime(int.parse(availId.toString()));
                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Booked: ${result['booking_id'] ?? 'ok'}',
                                ),
                              ),
                            );
                          } catch (e) {
                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Booking failed: $e')),
                            );
                          }
                        } else {
                          // Owner view: do not register booking; proceed to show students dialog
                        }

                        // After booking (or regardless), fetch bookings for this available_time
                        try {
                          final api = dotenv.env['API_BASE_URL'] ?? '';
                          final url = Uri.parse('$api/api/bookings/debug/available/$availId');
                          final prefs = await SharedPreferences.getInstance();
                          final token = prefs.getString('jwt_token') ?? '';
                          final resp2 = await http.get(url, headers: {if (token.isNotEmpty) 'Authorization': 'Bearer $token'});
                          if (resp2.statusCode == 200) {
                            final dec = jsonDecode(resp2.body);
                            final rows = (dec is Map && dec['bookings'] is List) ? dec['bookings'] as List : (dec is List ? dec : <dynamic>[]);
                            if (!mounted) return;
                            // Enrich rows: if booking row lacks a nested student map but has user_id, fetch user profile
                            final enriched = <Map<String, dynamic>>[];
                            for (final rawRow in rows) {
                              final r = (rawRow is Map) ? Map<String, dynamic>.from(rawRow) : <String, dynamic>{};
                              if (r['student'] is Map) {
                                enriched.add(r);
                                continue;
                              }
                              final uid = r['user_id'] ?? r['user'] ?? r['student_id'];
                              if (uid != null) {
                                try {
                                  final userCandidates = [
                                    // Prefer the dedicated resolver endpoint on the backend
                                    '$api/api/user/by-student/$uid',
                                    '$api/api/users/$uid',
                                    '$api/api/user/$uid',
                                    '$api/api/users?id=$uid',
                                    '$api/api/users?user_id=$uid',
                                    // try searching by student_id_no (bookings.user_id often stores student_id_no)
                                    '$api/api/users?student_id_no=$uid',
                                    '$api/api/users?student_id=$uid',
                                    // alternative endpoints some backends expose
                                    '$api/api/users/by-student/$uid',
                                  ];
                                  Map<String, dynamic>? userMap;
                                  for (final uurl in userCandidates) {
                                    try {
                                      final uresp = await http.get(Uri.parse(uurl), headers: {if (token.isNotEmpty) 'Authorization': 'Bearer $token'});
                                      if (uresp.statusCode != 200) continue;
                                      final udec = jsonDecode(uresp.body);
                                      if (udec is Map) {
                                        if (udec.containsKey('user') && udec['user'] is Map) userMap = Map<String, dynamic>.from(udec['user']);
                                        else if (udec.containsKey('data') && udec['data'] is Map) userMap = Map<String, dynamic>.from(udec['data']);
                                        else if (udec.containsKey('users') && udec['users'] is List && udec['users'].isNotEmpty) userMap = Map<String, dynamic>.from(udec['users'][0]);
                                        else userMap = Map<String, dynamic>.from(udec);
                                      } else if (udec is List && udec.isNotEmpty && udec[0] is Map) {
                                        userMap = Map<String, dynamic>.from(udec[0]);
                                      }
                                      if (userMap != null) break;
                                    } catch (_) {}
                                  }
                                  if (userMap != null) {
                                    final fn = (userMap['full_name'] ?? userMap['fullname'] ?? userMap['fullName'] ?? userMap['name'] ?? userMap['username'] ?? '').toString();
                                    final pic = (userMap['profile_pic_url'] ?? userMap['profile_pic'] ?? userMap['profile'] ?? userMap['avatar'] ?? '').toString();
                                    r['student'] = {
                                      'full_name': fn,
                                      'profile_pic_url': pic,
                                    };
                                  }
                                } catch (_) {}
                              }
                              enriched.add(r);
                            }

                            // Show dialog with per-row loading indicators and retry actions
                            await showDialog(
                              context: context,
                              builder: (ctx) => StatefulBuilder(
                                builder: (ctx2, setState) {
                                  // add a lightweight lookup-state marker to each enriched row if missing
                                  for (var r in enriched) {
                                    // Try to detect already-embedded user/student objects under various keys
                                    if (r['student'] is! Map) {
                                      if (r['user'] is Map) r['student'] = r['user'];
                                      else if (r['student_user'] is Map) r['student'] = r['student_user'];
                                      else if (r['participant'] is Map) r['student'] = r['participant'];
                                      else if (r['student_profile'] is Map) r['student'] = r['student_profile'];
                                      else if (r['students'] is List && r['students'].isNotEmpty && r['students'][0] is Map) r['student'] = r['students'][0];
                                      else if (r['users'] is List && r['users'].isNotEmpty && r['users'][0] is Map) r['student'] = r['users'][0];
                                    }
                                    if (r['_lookupState'] == null) r['_lookupState'] = (r['student'] is Map) ? 'ok' : 'idle';
                                  }

                                  // start background enrichment once (guarded)
                                  if (enriched.isNotEmpty && enriched[0]['_enrichmentStarted'] != true) {
                                    enriched[0]['_enrichmentStarted'] = true;
                                    Future.microtask(() async {
                                      for (int i = 0; i < enriched.length; i++) {
                                      final row = enriched[i];
                                      if (row['_lookupState'] == 'ok') continue;
                                      // set to loading
                                      row['_lookupState'] = 'loading';
                                      try {
                                        setState(() {});
                                        final uid = row['user_id'] ?? row['user'] ?? row['student_id'];
                                        if (uid == null) {
                                          row['_lookupState'] = 'failed';
                                          setState(() {});
                                          continue;
                                        }
                                        Map<String, dynamic>? userMap;
                                        // Prioritize student_id_no lookups and add common search variants
                                        final userCandidates = [
                                          // Prefer the dedicated resolver endpoint we added on the backend
                                          '$api/api/user/by-student/$uid',
                                          // Fall back to other common shapes
                                          '$api/api/users?student_id_no=$uid',
                                          '$api/api/users?student_id=$uid',
                                          '$api/api/users/by-student/$uid',
                                          '$api/api/users/$uid',
                                          '$api/api/user/$uid',
                                          '$api/api/users?id=$uid',
                                          '$api/api/users?user_id=$uid',
                                          '$api/api/users?search=$uid',
                                          '$api/api/users?query=$uid',
                                          '$api/api/users?student_id_no_like=$uid',
                                        ];
                                        int attempts = 0;
                                        const maxAttempts = 3;
                                        while (attempts < maxAttempts && userMap == null) {
                                          attempts += 1;
                                          for (final uurl in userCandidates) {
                                            try {
                                              final uresp = await http.get(Uri.parse(uurl), headers: {if (token.isNotEmpty) 'Authorization': 'Bearer $token'});
                                              if (uresp.statusCode != 200) continue;
                                              final udec = jsonDecode(uresp.body);
                                              if (udec is Map) {
                                                if (udec.containsKey('user') && udec['user'] is Map) userMap = Map<String, dynamic>.from(udec['user']);
                                                else if (udec.containsKey('data') && udec['data'] is Map) userMap = Map<String, dynamic>.from(udec['data']);
                                                else if (udec.containsKey('users') && udec['users'] is List && udec['users'].isNotEmpty) userMap = Map<String, dynamic>.from(udec['users'][0]);
                                                else userMap = Map<String, dynamic>.from(udec);
                                              } else if (udec is List && udec.isNotEmpty && udec[0] is Map) {
                                                userMap = Map<String, dynamic>.from(udec[0]);
                                              }
                                              if (userMap != null) {
                                                debugPrint('USER LOOKUP: found user for uid=$uid via $uurl');
                                                break;
                                              }
                                            } catch (_) {
                                              // ignore individual attempt failure
                                            }
                                          }
                                          if (userMap == null && attempts < maxAttempts) {
                                            // small backoff
                                            await Future.delayed(Duration(milliseconds: 200 * attempts));
                                          }
                                        }

                                        // If still not found, attempt a bulk users fetch and search for student_id_no/user_id match
                                        if (userMap == null) {
                                          try {
                                            final listUrl = Uri.parse('$api/api/users');
                                            final lresp = await http.get(listUrl, headers: {if (token.isNotEmpty) 'Authorization': 'Bearer $token'});
                                            if (lresp.statusCode == 200) {
                                              final ldec = jsonDecode(lresp.body);
                                              List<dynamic> candidates = [];
                                              if (ldec is List) candidates = ldec;
                                              else if (ldec is Map) {
                                                if (ldec['users'] is List) candidates = ldec['users'];
                                                else if (ldec['data'] is List) candidates = ldec['data'];
                                              }
                                              for (final c in candidates) {
                                                if (c is Map) {
                                                  final sid = (c['student_id_no'] ?? c['user_id'] ?? c['student_id'] ?? c['id'])?.toString() ?? '';
                                                  if (sid == uid.toString()) {
                                                    userMap = Map<String, dynamic>.from(c);
                                                    debugPrint('USER LOOKUP: found user in bulk list for uid=$uid');
                                                    break;
                                                  }
                                                }
                                              }
                                            }
                                          } catch (_) {}
                                        }

                                        if (userMap != null) {
                                          final fn = (userMap['full_name'] ?? userMap['fullname'] ?? userMap['fullName'] ?? userMap['name'] ?? userMap['username'] ?? '').toString();
                                          final pic = (userMap['profile_pic_url'] ?? userMap['profile_pic'] ?? userMap['profile'] ?? userMap['avatar'] ?? '').toString();
                                          row['student'] = {'full_name': fn, 'profile_pic_url': pic};
                                          row['_lookupState'] = 'ok';
                                        } else {
                                          row['_lookupState'] = 'failed';
                                        }
                                      } catch (_) {
                                        row['_lookupState'] = 'failed';
                                      }
                                      if (mounted) setState(() {});
                                    }
                                  });
                                  }

                                  return AlertDialog(
                                    title: Text('Students for ${s.title}'),
                                    content: SizedBox(
                                      width: double.maxFinite,
                                      child: enriched.isEmpty
                                          ? const Text('No students booked for this slot.')
                                          : ListView.builder(
                                              shrinkWrap: true,
                                              itemCount: enriched.length,
                                              itemBuilder: (c, i) {
                                                final r = Map<String, dynamic>.from(enriched[i]);
                                                final lookup = r['_lookupState']?.toString() ?? 'idle';
                                                final studentMap = r['student'] is Map ? Map<String, dynamic>.from(r['student']) : null;
                        final displayName = (studentMap != null && (studentMap['full_name'] ?? studentMap['fullname'] ?? studentMap['name'] ?? '').toString().isNotEmpty)
                          ? (studentMap['full_name'] ?? studentMap['fullname'] ?? studentMap['name'])
                          : (r['student_name'] ?? r['student_full_name'] ?? r['student_fullname'] ?? r['fullname'] ?? r['name'] ?? r['user_fullname'] ?? r['user_name'] ?? r['user_id']?.toString() ?? 'Student');
                                                final profile = studentMap != null ? (studentMap['profile_pic_url'] ?? studentMap['profile'] ?? '') : '';
                                                return Card(
                                                  child: Column(
                                                    mainAxisSize: MainAxisSize.min,
                                                    children: [
                                                      ListTile(
                                                        leading: lookup == 'loading'
                                                            ? const SizedBox(width: 40, height: 40, child: Center(child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))))
                                                            : (profile.toString().isNotEmpty ? RemoteAsset(profile.toString(), width: 40, height: 40, backendBase: dotenv.env['API_BASE_URL'] ?? '') : const CircleAvatar(child: Icon(Icons.person))),
                                                        title: Text(displayName.toString()),
                                                        subtitle: lookup == 'failed'
                                                          ? Text('Status: ${r['status'] ?? r['booking_status'] ?? r['state'] ?? r['booking_state'] ?? ((r['accepted'] == true) ? 'accepted' : (r['rejected'] == true ? 'rejected' : 'lookup failed'))} · id: ${r['user_id'] ?? ''}')
                                                          : Text('Status: ${r['status'] ?? r['booking_status'] ?? r['state'] ?? r['booking_state'] ?? ((r['accepted'] == true) ? 'accepted' : (r['rejected'] == true ? 'rejected' : 'unknown'))}'),
                                                        trailing: Row(
                                                          mainAxisSize: MainAxisSize.min,
                                                          children: [
                                                            if (lookup == 'failed')
                                                              IconButton(
                                                                icon: const Icon(Icons.refresh),
                                                                tooltip: 'Retry lookup',
                                                                onPressed: () async {
                                                                  // retry this specific row
                                                                  enriched[i]['_lookupState'] = 'loading';
                                                                  if (mounted) setState(() {});
                                                                  // reuse logic: attempt to fetch once
                                                                  final uid = enriched[i]['user_id'] ?? enriched[i]['user'] ?? enriched[i]['student_id'];
                                                                  Map<String, dynamic>? userMap;
                                                                  if (uid != null) {
                                                                    final userCandidates = [
                                                                        '$api/api/user/by-student/$uid',
                                                                        '$api/api/users?student_id_no=$uid',
                                                                        '$api/api/users?student_id=$uid',
                                                                        '$api/api/users/by-student/$uid',
                                                                        '$api/api/users/$uid',
                                                                        '$api/api/user/$uid',
                                                                        '$api/api/users?id=$uid',
                                                                        '$api/api/users?user_id=$uid',
                                                                        '$api/api/users?search=$uid',
                                                                        '$api/api/users?query=$uid',
                                                                      ];
                                                                    for (final uurl in userCandidates) {
                                                                      try {
                                                                        final uresp = await http.get(Uri.parse(uurl), headers: {if (token.isNotEmpty) 'Authorization': 'Bearer $token'});
                                                                        if (uresp.statusCode != 200) continue;
                                                                        final udec = jsonDecode(uresp.body);
                                                                        if (udec is Map) {
                                                                          if (udec.containsKey('user') && udec['user'] is Map) userMap = Map<String, dynamic>.from(udec['user']);
                                                                          else if (udec.containsKey('data') && udec['data'] is Map) userMap = Map<String, dynamic>.from(udec['data']);
                                                                          else if (udec.containsKey('users') && udec['users'] is List && udec['users'].isNotEmpty) userMap = Map<String, dynamic>.from(udec['users'][0]);
                                                                          else if (udec.containsKey('data') && udec['data'] is List && udec['data'].isNotEmpty && udec['data'][0] is Map) userMap = Map<String, dynamic>.from(udec['data'][0]);
                                                                          else userMap = Map<String, dynamic>.from(udec);
                                                                        } else if (udec is List && udec.isNotEmpty && udec[0] is Map) {
                                                                          userMap = Map<String, dynamic>.from(udec[0]);
                                                                        }
                                                                      } catch (_) {}
                                                                      if (userMap != null) break;
                                                                    }
                                                                  }
                                                                  if (userMap != null) {
                                                                    final fn = (userMap['full_name'] ?? userMap['fullname'] ?? userMap['fullName'] ?? userMap['name'] ?? userMap['username'] ?? '').toString();
                                                                    final pic = (userMap['profile_pic_url'] ?? userMap['profile_pic'] ?? userMap['profile'] ?? userMap['avatar'] ?? '').toString();
                                                                    enriched[i]['student'] = {'full_name': fn, 'profile_pic_url': pic};
                                                                    enriched[i]['_lookupState'] = 'ok';
                                                                  } else {
                                                                    enriched[i]['_lookupState'] = 'failed';
                                                                  }
                                                                  if (mounted) setState(() {});
                                                                },
                                                              ),
                                                            IconButton(
                                                              icon: const Icon(Icons.code),
                                                              tooltip: 'Show raw JSON',
                                                              onPressed: () async {
                                                                final pretty = const JsonEncoder.withIndent('  ').convert(enriched[i]);
                                                                await showDialog<void>(context: context, builder: (dctx) => AlertDialog(
                                                                  title: const Text('Raw booking JSON'),
                                                                  content: SingleChildScrollView(child: SelectableText(pretty)),
                                                                  actions: [TextButton(onPressed: () => Navigator.of(dctx).pop(), child: const Text('Close'))],
                                                                ));
                                                              },
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                      // Bottom button bar with Accept / Reject
                                                      ButtonBar(
                                                        alignment: MainAxisAlignment.end,
                                                        children: [
                                                          TextButton(
                                                            onPressed: () async {
                                                              final res = await BookingService.respondToBooking((r['id'] ?? r['booking_id']) is int ? (r['id'] ?? r['booking_id']) : int.parse((r['id'] ?? r['booking_id']).toString()), true);
                                                              if (!mounted) return;
                                                              Navigator.of(ctx2).pop();
                                                              final ok = res['ok'] == true;
                                                              final status = res['status'] ?? 0;
                                                              final body = res['body'] ?? '';
                                                              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ok ? 'Accepted' : 'Failed to accept: HTTP $status — $body')));
                                                            },
                                                            child: const Text('Accept'),
                                                          ),
                                                          TextButton(
                                                            onPressed: () async {
                                                              final reason = await showDialog<String?>(
                                                                context: context,
                                                                builder: (rctx) {
                                                                  final controller = TextEditingController();
                                                                  return AlertDialog(
                                                                    title: const Text('Reject booking'),
                                                                    content: TextField(controller: controller, decoration: const InputDecoration(labelText: 'Reason (optional)')),
                                                                    actions: [
                                                                      TextButton(onPressed: () => Navigator.of(rctx).pop(null), child: const Text('Cancel')),
                                                                      TextButton(onPressed: () => Navigator.of(rctx).pop(controller.text.trim().isNotEmpty ? controller.text.trim() : 'Tutor not available'), child: const Text('Reject')),
                                                                    ],
                                                                  );
                                                                }
                                                              );
                                                              final res = await BookingService.respondToBooking((r['id'] ?? r['booking_id']) is int ? (r['id'] ?? r['booking_id']) : int.parse((r['id'] ?? r['booking_id']).toString()), false, tutorReason: reason);
                                                              if (!mounted) return;
                                                              Navigator.of(ctx2).pop();
                                                              final ok = res['ok'] == true;
                                                              final status = res['status'] ?? 0;
                                                              final body = res['body'] ?? '';
                                                              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ok ? 'Rejected' : 'Failed to reject: HTTP $status — $body')));
                                                            },
                                                            child: const Text('Reject', style: TextStyle(color: Colors.red)),
                                                          ),
                                                        ],
                                                      ),
                                                    ],
                                                  ),
                                                );
                                              },
                                            ),
                                    ),
                                    actions: [TextButton(onPressed: () => Navigator.of(ctx2).pop(), child: const Text('Close'))],
                                  );
                                },
                              ),
                            );
                          }
                        } catch (e) {
                          // ignore
                        }
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Failed to fetch available times'),
                          ),
                        );
                      }
                    } catch (e) {
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Booking failed: $e')),
                      );
                    }
                  }
                },
              ),
            );
          }).toList(),
    );
  }

  Widget _buildReviewsSummary(BuildContext context) {
    final avg =
        reviews.isEmpty
            ? 0.0
            : reviews.map((r) => r.rating).reduce((a, b) => a + b) /
                reviews.length;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12),
      child: Row(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                avg.toStringAsFixed(1),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Session Ratings (${reviews.length})',
                style: const TextStyle(color: Colors.black54),
              ),
            ],
          ),
          const Spacer(),
          ElevatedButton(
            onPressed: () async {
              // Lazy-load all reviews when user requests
              await _loadAllReviews();
              // show reviews in a simple route
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder:
                      (_) => Scaffold(
                        appBar: AppBar(title: const Text('Reviews')),
                        body:
                            loadingReviews
                                ? const Center(
                                  child: CircularProgressIndicator(),
                                )
                                : ListView(
                                  children:
                                      reviews
                                          .map(
                                            (fb) => ListTile(
                                              leading: CircleAvatar(
                                                backgroundImage:
                                                    profileImageProvider(
                                                      fb.profileUrl,
                                                    ),
                                              ),
                                              title: Text(
                                                fb.name.isNotEmpty
                                                    ? fb.name
                                                    : 'Anonymous',
                                              ),
                                              subtitle: Text(fb.comment),
                                            ),
                                          )
                                          .toList(),
                                ),
                      ),
                ),
              );
            },
            child: const Text('View All'),
          ),
        ],
      ),
    );
  }

  

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
          color: Colors.black,
        ),
      ),
      backgroundColor: Colors.grey[50],
      body: Column(
        children: [
          _buildHeader(context),
          Expanded(
            child: ListView(
              children: [
                const SizedBox(height: 8),
                _buildAvailability(context),
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16.0,
                    vertical: 12,
                  ),
                  child: const Text(
                    'Sessions',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                _buildSessionsList(context),
                const Divider(height: 1),
                _buildReviewsSummary(context),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: AppBottomNav(currentIndex: 3, onTap: (index) {}),
    );
  }
}
