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
                                      final availId =
                                          item['id'] ??
                                          item['available_time_id'] ??
                                          item['ID'];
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
                        final slotLabel =
                            ((item['day'] ?? item['Day'] ?? '')?.toString() ??
                                '') +
                            ' ' +
                            ((item['time'] ?? item['time_range'] ?? '')
                                    ?.toString() ??
                                '');
                        // Confirm booking with a 'Catch' button; only book when user confirms
                        final confirm = await showDialog<bool>(
                          context: context,
                          builder:
                              (ctx2) => AlertDialog(
                                title: Text('Book $slotLabel'),
                                content: Text(
                                  'Do you want to catch this session at $slotLabel?',
                                ),
                                actions: [
                                  TextButton(
                                    onPressed:
                                        () => Navigator.of(ctx2).pop(false),
                                    child: const Text('Cancel'),
                                  ),
                                  ElevatedButton(
                                    onPressed:
                                        () => Navigator.of(ctx2).pop(true),
                                    child: const Text('Catch'),
                                  ),
                                ],
                              ),
                        );
                        if (confirm != true) return;
                        // call booking service after confirmation
                        final result = await BookingService.bookAvailableTime(
                          int.parse(availId.toString()),
                        );
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Booked: ${result['booking_id'] ?? 'ok'}',
                            ),
                          ),
                        );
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

  Widget _buildBottomActions(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      color: Colors.white,
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              icon: const Icon(Icons.chat),
              label: const Text('Chat'),
              onPressed: () {
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(const SnackBar(content: Text('Open chat')));
              },
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: ElevatedButton.icon(
              icon: const Icon(Icons.playlist_add_check),
              label: const Text('Request Session'),
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Request session')),
                );
              },
            ),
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
