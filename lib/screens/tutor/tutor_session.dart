import 'package:flutter/material.dart';
import 'package:skillhive/models/tutor.dart';
import 'package:skillhive/models/feedback.dart';
import 'package:skillhive/models/session_info.dart';
import 'package:skillhive/api/fetch_session_info.dart';
import 'package:skillhive/api/fetch_tutor_and_feedback.dart';
import '../cart/book_session_sheet.dart';
import 'package:skillhive/screens/tutor/screen_reviews.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
// platform checks handled in shared helper
import 'package:skillhive/utils/image_helper.dart';
import 'package:skillhive/screens/messenger/_messenger_screen.dart';
import 'package:provider/provider.dart';
import 'package:skillhive/providers/cart_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import 'package:skillhive/services/booking_service.dart';
import 'package:skillhive/models/available_time.dart';
import 'package:skillhive/widgets/tutor/available_time_card.dart';

class TutorSessionScreen extends StatefulWidget {
  final String sessionId;
  final String reviewsTitle;
  final String requestSessionPrice;

  const TutorSessionScreen({
    Key? key,
    required this.sessionId,
    this.reviewsTitle = "Other Session Reviews of Forager Bee",
    this.requestSessionPrice = '₱50',
  }) : super(key: key);

  @override
  State<TutorSessionScreen> createState() => _TutorSessionScreenState();
}

class _TutorSessionScreenState extends State<TutorSessionScreen> {
  late Future<Map<String, dynamic>> _screenDataFuture;
  // Future for available times for this session
  Future<List<AvailableTime>>? _availableTimesFuture;

  @override
  void initState() {
    super.initState();
    _screenDataFuture = _fetchScreenData(widget.sessionId);
    _availableTimesFuture = _fetchAvailableTimes(widget.sessionId);
  }

  Future<Map<String, dynamic>> _fetchScreenData(String sessionId) async {
    // Helper to create a safe default Tutor
    Tutor _defaultTutor() => Tutor(
      id: '',
      profileUrl: '',
      status: '',
      fullname: '',
      course: '',
      totalRating: 0.0,
      totalSessions: 0,
      chatResponse: '',
      availableDays: <String>[],
    );

    // Defensive fetching with detailed logs to diagnose type issues
    SessionInfo sessionInfo = SessionInfo(
      id: '',
      price: '₱0',
      title: '',
      successfulSessions: 0,
      rating: 0.0,
      ratingCount: 0,
      tutorId: '',
    );

    Tutor tutor = _defaultTutor();
    List<FeedbackModel> feedbacks = <FeedbackModel>[];

    try {
      final raw = await fetchSessionRaw(sessionId);
      // Use embedded tutor info if available
      final embeddedTutorUserId =
          (raw['tutor_user_id'] ?? raw['tutor_userid'] ?? raw['tutor_id'])
              ?.toString() ??
          '';
      final embeddedTutorFullName =
          (raw['tutor_full_name'] ??
                  raw['tutorFullName'] ??
                  raw['tutor_fullname'])
              ?.toString() ??
          '';
      final embeddedTutorProfile =
          (raw['tutor_profile_url'] ??
                  raw['tutor_profileUrl'] ??
                  raw['tutor_profile'])
              ?.toString() ??
          '';

      // Construct sessionInfo from raw
      final session = SessionInfo.fromJson({
        'id': (raw['id'] ?? raw['session_id'] ?? '').toString(),
        'price': (raw['price'] ?? '').toString(),
        'title': (raw['title'] ?? '').toString(),
        'successfulSessions':
            int.tryParse((raw['successful_sessions'] ?? '').toString()) ?? 0,
        'rating': double.tryParse((raw['rating'] ?? '').toString()) ?? 0.0,
        'ratingCount':
            int.tryParse((raw['rating_count'] ?? '').toString()) ?? 0,
        'tutorId': (raw['tutor_id'] ?? raw['tutor_user_id'] ?? '').toString(),
      });
      sessionInfo = session;

      // Always use embedded tutor data when available. Do NOT call /api/user/:id as a fallback.
      if (embeddedTutorUserId.isNotEmpty) {
        tutor = Tutor.fromJson({
          'user_id': embeddedTutorUserId,
          'full_name': embeddedTutorFullName,
          'profile_pic_url': embeddedTutorProfile,
          'rating': raw['tutor_rating'] ?? raw['rating'],
          'successful_sessions':
              raw['tutor_successful_sessions'] ?? raw['successful_sessions'],
          'chat_response': raw['tutor_chat_response'] ?? raw['chat_response'],
        });
      } else {
        tutor = _defaultTutor();
      }
    } catch (e, st) {
      print('ERROR fetching session/tutor data: $e');
      print(st);
      // keep defaults
    }

    try {
      // Only fetch feedbacks when we have a valid tutor id to avoid 404 calls
      if (tutor.id.isNotEmpty) {
        final fetchedFeedbacks = await fetchFeedbacks(sessionInfo.id, tutor.id);
        feedbacks = fetchedFeedbacks;
      } else {
        feedbacks = <FeedbackModel>[];
      }
    } catch (e, st) {
      print('ERROR fetching feedbacks: $e');
      print(st);
      feedbacks = <FeedbackModel>[];
    }

    return {'sessionInfo': sessionInfo, 'tutor': tutor, 'feedbacks': feedbacks};
  }

  Future<List<AvailableTime>> _fetchAvailableTimes(String sessionId) async {
    try {
      final base = dotenv.env['API_BASE_URL'] ?? 'http://localhost:3000';
      final url = Uri.parse(
        '$base/api/available-times?session_id=${sessionId}',
      );
      final resp = await http.get(url);
      debugPrint(
        'FETCH available-times response status=${resp.statusCode} body=${resp.body}',
      );
      if (resp.statusCode == 200) {
        final body = json.decode(resp.body) as List<dynamic>;
        // Debug: print each item's topic fields so we can verify mapping
        for (final item in body.whereType<Map<String, dynamic>>()) {
          try {
            final tt =
                (item['topic_title'] ?? item['topicTitle'] ?? '')
                    .toString()
                    .trim();
            final td =
                (item['topic_description'] ?? item['topicDescription'] ?? '')
                    .toString()
                    .trim();
            debugPrint(
              'available-time id=${item['id']} topic_title="$tt" topic_description="${td.substring(0, td.length > 60 ? 60 : td.length)}"',
            );
          } catch (e) {
            debugPrint('available-time debug parse error: $e');
          }
        }
        return body
            .whereType<Map<String, dynamic>>()
            .map((m) => AvailableTime.fromMap(m))
            .toList();
      }
      return <AvailableTime>[];
    } catch (e) {
      debugPrint('Failed to fetch available times: $e');
      return <AvailableTime>[];
    }
  }

  Widget _buildBackIcon(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4.0, top: 4.0, bottom: 4.0),
      child: IconButton(
        icon: const Icon(Icons.arrow_back, color: Colors.black, size: 28),
        onPressed: () {
          final nav = Navigator.of(context);
          if (nav.canPop()) {
            nav.pop();
          } else {
            // If there's nothing to pop (screen was opened as root), go back to main
            nav.pushReplacementNamed('/main');
          }
        },
      ),
    );
  }

  Widget _buildSkillImage() {
    return Container(
      color: Colors.grey[300],
      width: double.infinity,
      height: 180,
      child: const Center(
        child: Icon(Icons.image, size: 100, color: Colors.black54),
      ),
    );
  }

  Widget _buildFeedbackCard(FeedbackModel feedback) {
    // Debug print to diagnose feedback fields and types
    print(
      'FEEDBACK DEBUG: name=${feedback.name} rating=${feedback.rating} (${feedback.rating.runtimeType}) helpfulCount=${feedback.helpfulCount} (${feedback.helpfulCount.runtimeType}) comment=${feedback.comment} tutorId=${feedback.tutorId} sessionId=${feedback.sessionId}',
    );
    int ratingInt = feedback.rating.floor();
    if (ratingInt < 0) ratingInt = 0;
    if (ratingInt > 5) ratingInt = 5;
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: Colors.grey[300],
                  backgroundImage: profileImageProvider(feedback.profileUrl),
                  child:
                      profileImageProvider(feedback.profileUrl) == null
                          ? const Icon(
                            Icons.person,
                            color: Colors.black54,
                            size: 28,
                          )
                          : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              feedback.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 15,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Row(
                            children: List.generate(
                              ratingInt,
                              (index) => const Icon(
                                Icons.hive,
                                color: Colors.amber,
                                size: 18,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        feedback.comment,
                        style: const TextStyle(
                          fontSize: 14,
                          color: Colors.black87,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // Helpful at the right top corner (interactive)
          Positioned(
            top: 8,
            right: 12,
            child: Row(
              children: [
                GestureDetector(
                  onTap: () => _toggleHelpful(feedback),
                  child: Row(
                    children: [
                      Icon(
                        feedback.isHelpful
                            ? Icons.thumb_up_alt
                            : Icons.thumb_up_alt_outlined,
                        size: 16,
                        color:
                            feedback.isHelpful ? Colors.blue : Colors.black54,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Helpful(${feedback.helpfulCount})',
                        style: TextStyle(
                          fontSize: 12,
                          color:
                              feedback.isHelpful ? Colors.blue : Colors.black54,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Toggle helpful for the current user on a feedback item.
  Future<void> _toggleHelpful(FeedbackModel feedback) async {
    // Optimistic UI update: toggle local state first and persist locally, then call server
    final prefs = await SharedPreferences.getInstance();
    final String? token = prefs.getString('jwt_token');
    if (token == null) return; // require login

    // Save old state to allow rollback
    final oldIsHelpful = feedback.isHelpful;
    final oldCount = feedback.helpfulCount;

    // Apply optimistic change
    setState(() {
      feedback.isHelpful = !feedback.isHelpful;
      feedback.helpfulCount =
          feedback.isHelpful
              ? feedback.helpfulCount + 1
              : (feedback.helpfulCount > 0 ? feedback.helpfulCount - 1 : 0);
    });

    // Persist override locally so UI stays blue across restarts
    if (feedback.id.isNotEmpty) {
      final key = 'helpful_${feedback.id}';
      await prefs.setString(key, feedback.isHelpful ? '1' : '0');
    }

    try {
      final base = dotenv.env['API_BASE_URL'] ?? 'http://localhost:3000';
      final url = Uri.parse('$base/api/feedback/${feedback.id}/helpful');
      final headers = {'Content-Type': 'application/json'};
      headers['Authorization'] = 'Bearer $token';
      final resp = await http.post(url, headers: headers);
      if (resp.statusCode == 200) {
        final data = json.decode(resp.body) as Map<String, dynamic>;
        setState(() {
          feedback.helpfulCount =
              int.tryParse(data['helpfulCount'].toString()) ??
              feedback.helpfulCount;
          feedback.isHelpful =
              data['isHelpful'] == true || data['isHelpful'] == 'true';
        });
        // Persist authoritative state
        if (feedback.id.isNotEmpty) {
          final key = 'helpful_${feedback.id}';
          await prefs.setString(key, feedback.isHelpful ? '1' : '0');
        }
      } else {
        // rollback
        setState(() {
          feedback.isHelpful = oldIsHelpful;
          feedback.helpfulCount = oldCount;
        });
        if (feedback.id.isNotEmpty) {
          final key = 'helpful_${feedback.id}';
          await prefs.setString(key, oldIsHelpful ? '1' : '0');
        }
        print('Toggle helpful failed: ${resp.statusCode} ${resp.body}');
      }
    } catch (e, st) {
      // rollback on error
      setState(() {
        feedback.isHelpful = oldIsHelpful;
        feedback.helpfulCount = oldCount;
      });
      if (feedback.id.isNotEmpty) {
        final key = 'helpful_${feedback.id}';
        await prefs.setString(key, oldIsHelpful ? '1' : '0');
      }
      print('Error toggling helpful: $e');
      print(st);
    }
  }

  // image provider moved to shared helper: lib/utils/image_helper.dart

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: _screenDataFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        } else if (snapshot.hasError) {
          return Center(child: Text('Error: \\${snapshot.error}'));
        }
        final sessionInfo = snapshot.data!['sessionInfo'] as SessionInfo;
        final tutor = snapshot.data!['tutor'] as Tutor;
        final feedbacks = snapshot.data!['feedbacks'] as List<FeedbackModel>;
        final reviewsTitle = widget.reviewsTitle;
        // Debug: log tutor profile url and what provider will be used
        try {
          final prov = profileImageProvider(tutor.profileUrl);
          print(
            'TUTOR_PROFILE_DEBUG: profileUrl="${tutor.profileUrl}" provider=${prov?.runtimeType ?? 'null'}',
          );
        } catch (e, st) {
          print('TUTOR_PROFILE_DEBUG: error computing provider: $e');
          print(st);
        }
        return Scaffold(
          backgroundColor: Colors.white,
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                color: Colors.yellow[700],
                height: 80,
                child: Stack(
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: _buildBackIcon(context),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildSkillImage(),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  sessionInfo.price,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 18,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  sessionInfo.title,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w500,
                                    fontSize: 15,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  tutor.availableDays.join(', '),
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: Colors.black54,
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                              ],
                            ),
                            const Spacer(),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  sessionInfo.successfulSessions.toString(),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 18,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                const Text(
                                  'Successful\nSessions',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Colors.black54,
                                  ),
                                  textAlign: TextAlign.right,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const Divider(height: 1),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 4,
                        ),
                        child: Row(
                          children: [
                            Text(
                              sessionInfo.rating.toString(),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Row(
                              children: List.generate(
                                5,
                                (index) => Icon(
                                  Icons.hive,
                                  color:
                                      index < sessionInfo.rating.floor()
                                          ? Colors.amber
                                          : Colors.grey[300],
                                  size: 20,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Session Ratings (${sessionInfo.ratingCount})',
                              style: const TextStyle(fontSize: 15),
                            ),
                            const Spacer(),
                            GestureDetector(
                              onTap: () {
                                final tutorSessionReviews =
                                    feedbacks
                                        .where(
                                          (f) =>
                                              f.tutorId == tutor.id &&
                                              f.sessionId == sessionInfo.id,
                                        )
                                        .toList();
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder:
                                        (context) => ScreenReviews(
                                          reviews: tutorSessionReviews,
                                          sessionTitles: {
                                            sessionInfo.id: sessionInfo.title,
                                          },
                                        ),
                                  ),
                                );
                              },
                              child: Row(
                                children: const [
                                  Text(
                                    'View All',
                                    style: TextStyle(
                                      color: Colors.black87,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  Icon(Icons.chevron_right, size: 20),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 4),
                      for (final f in feedbacks.where(
                        (f) =>
                            f.tutorId == tutor.id &&
                            f.sessionId == sessionInfo.id,
                      ))
                        _buildFeedbackCard(f),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8.0),
                        child: Container(
                          color: Colors.grey[100],
                          child: Row(
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(left: 16.0),
                                child: Text(
                                  reviewsTitle,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w500,
                                    fontSize: 15,
                                    color: Colors.black87,
                                  ),
                                ),
                              ),
                              const Spacer(),
                              IconButton(
                                icon: const Icon(
                                  Icons.chevron_right,
                                  color: Colors.black87,
                                ),
                                onPressed: () {
                                  final tutorSessionReviews =
                                      feedbacks
                                          .where(
                                            (f) =>
                                                f.tutorId == tutor.id &&
                                                f.sessionId == sessionInfo.id,
                                          )
                                          .toList();
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder:
                                          (context) => ScreenReviews(
                                            reviews: tutorSessionReviews,
                                            sessionTitles: {
                                              sessionInfo.id: sessionInfo.title,
                                            },
                                          ),
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12.0,
                          vertical: 6,
                        ),
                        child: Card(
                          elevation: 2,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: 10,
                              horizontal: 12,
                            ),
                            child: Row(
                              children: [
                                Stack(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(3),
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: Colors.yellow,
                                          width: 3,
                                        ),
                                      ),
                                      child: CircleAvatar(
                                        radius: 28,
                                        backgroundColor: Colors.grey,
                                        backgroundImage: profileImageProvider(
                                          tutor.profileUrl,
                                        ),
                                        child:
                                            profileImageProvider(
                                                      tutor.profileUrl,
                                                    ) ==
                                                    null
                                                ? const Icon(
                                                  Icons.person,
                                                  color: Colors.white,
                                                  size: 36,
                                                )
                                                : null,
                                      ),
                                    ),
                                    Positioned(
                                      bottom: 0,
                                      left: 0,
                                      child: Container(
                                        decoration: BoxDecoration(
                                          color: Colors.yellow[700],
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: Colors.white,
                                            width: 2,
                                          ),
                                        ),
                                        padding: const EdgeInsets.all(4),
                                        child: const Icon(
                                          Icons.verified,
                                          color: Colors.black,
                                          size: 16,
                                        ),
                                      ),
                                    ),
                                    Positioned(
                                      top: 0,
                                      right: 0,
                                      child: Container(
                                        decoration: BoxDecoration(
                                          color: Colors.yellow[700],
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 2,
                                        ),
                                        child: Text(
                                          tutor.status,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 10,
                                            color: Colors.black,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        tutor.fullname,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                          color: Colors.black,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        tutor.course,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          color: Colors.black87,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Column(
                                              children: [
                                                Text(
                                                  tutor.totalRating.toString(),
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 15,
                                                  ),
                                                ),
                                                const SizedBox(height: 2),
                                                const Text(
                                                  "Rating",
                                                  style: TextStyle(
                                                    fontSize: 11,
                                                    color: Colors.black54,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          Expanded(
                                            child: Column(
                                              children: [
                                                Text(
                                                  tutor.totalSessions
                                                      .toString(),
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 15,
                                                  ),
                                                ),
                                                const SizedBox(height: 2),
                                                const Text(
                                                  "Sessions",
                                                  style: TextStyle(
                                                    fontSize: 11,
                                                    color: Colors.black54,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          Expanded(
                                            child: Column(
                                              children: [
                                                Text(
                                                  tutor.chatResponse,
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 15,
                                                  ),
                                                ),
                                                const SizedBox(height: 2),
                                                const Text(
                                                  "Chat Response",
                                                  style: TextStyle(
                                                    fontSize: 11,
                                                    color: Colors.black54,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      // Available times section — uses the shared AvailableTimeCard widget
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16.0,
                          vertical: 8.0,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Available Times',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 8),
                            FutureBuilder<List<AvailableTime>>(
                              future: _availableTimesFuture,
                              builder: (context, snap) {
                                if (snap.connectionState ==
                                    ConnectionState.waiting) {
                                  return const SizedBox(
                                    height: 80,
                                    child: Center(
                                      child: CircularProgressIndicator(),
                                    ),
                                  );
                                } else if (snap.hasError) {
                                  return const Text(
                                    'Failed to load available times',
                                    style: TextStyle(color: Colors.red),
                                  );
                                }
                                final list = snap.data ?? <AvailableTime>[];
                                if (list.isEmpty)
                                  return const Text(
                                    'No available times',
                                    style: TextStyle(color: Colors.black54),
                                  );
                                return ListView.separated(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  itemCount: list.length,
                                  separatorBuilder:
                                      (_, __) => const SizedBox(height: 8),
                                  itemBuilder: (context, idx) {
                                    final slot = list[idx];
                                    return AvailableTimeCard(
                                      slot: slot,
                                      onTap: () {
                                        // Optionally open booking sheet when a slot is tapped — kept minimal
                                      },
                                      onDeleted: () {
                                        // refresh the list after deletion
                                        setState(
                                          () =>
                                              _availableTimesFuture =
                                                  _fetchAvailableTimes(
                                                    sessionInfo.id,
                                                  ),
                                        );
                                      },
                                      onUpdated: (updated) {
                                        // refresh the list after update
                                        setState(
                                          () =>
                                              _availableTimesFuture =
                                                  _fetchAvailableTimes(
                                                    sessionInfo.id,
                                                  ),
                                        );
                                      },
                                    );
                                  },
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          bottomNavigationBar: Container(
            height: 60,
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: Colors.black12, width: 1)),
            ),
            child: Row(
              children: [
                Expanded(
                  flex: 1,
                  child: InkWell(
                    onTap: () {
                      // Open the chat screen so the logged-in user can message the session owner
                      final int? recipientId =
                          tutor.id.isNotEmpty ? int.tryParse(tutor.id) : null;
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder:
                              (_) => ChatScreen(
                                chatTitle: tutor.fullname,
                                profilePic: tutor.profileUrl,
                                initialMessages: <Map<String, dynamic>>[],
                                recipientId: recipientId,
                              ),
                        ),
                      );
                    },
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Stack(
                          children: [
                            Builder(
                              builder: (context) {
                                final base =
                                    dotenv.env['API_BASE_URL'] ??
                                    'http://localhost:3000';
                                final sep = base.endsWith('/') ? '' : '/';
                                return ImageIcon(
                                  NetworkImage(
                                    '$base${sep}assets/images/session_icons/start_the_buzz.png',
                                  ),
                                  color: Colors.black,
                                  size: 26,
                                );
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          "Start the Buzz",
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.green,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  flex: 1,
                  child: InkWell(
                    onTap: () async {
                      // Open booking sheet and allow the user to pick a slot.
                      final sessionPayload = {
                        'session_id': sessionInfo.id,
                        'sessionName': sessionInfo.title,
                        'tutorName': tutor.fullname,
                        'price': sessionInfo.price.replaceFirst('₱', ''),
                        'image':
                            tutor.profileUrl.isNotEmpty
                                ? tutor.profileUrl
                                : null,
                      };
                      debugPrint(
                        'SHOW BOOK SHEET: sessionPayload=$sessionPayload',
                      );
                      await showBookSessionSheet(
                        context,
                        sessionPayload,
                        confirmLabel: 'Catch',
                        // Do not show voucher dropdown for quick 'Catch' bookings
                        allowVoucher: false,
                        onConfirm: (booking) async {
                          debugPrint('BOOKING onConfirm called with: $booking');
                          final provider = Provider.of<CartProvider>(
                            context,
                            listen: false,
                          );
                          final slot = booking['slot'] as Map<String, dynamic>?;
                          final sessionMap = Map<String, dynamic>.from(
                            booking['session'] ?? sessionPayload,
                          );
                          if (slot != null) {
                            sessionMap['chosen_slot'] = slot;
                            sessionMap['session_id'] =
                                sessionMap['session_id'] ??
                                slot['sessionId'] ??
                                sessionMap['sessionId'];
                          }

                          // immediate booking attempt if available_time id exists
                          dynamic idCandidate;
                          try {
                            idCandidate =
                                slot != null
                                    ? (slot['id'] ??
                                        slot['available_time_id'] ??
                                        slot['availableTimeId'])
                                    : null;
                          } catch (_) {
                            idCandidate = null;
                          }
                          final availableId =
                              idCandidate != null
                                  ? int.tryParse(idCandidate.toString())
                                  : null;
                          if (availableId != null) {
                            try {
                              final voucherInv =
                                  booking['voucher_inventory_id'] ??
                                  booking['voucherInventoryId'] ??
                                  booking['voucher_id'];
                              debugPrint(
                                'BOOKING: attempting immediate book available_time_id=$availableId voucherInv=$voucherInv',
                              );
                              final resp =
                                  await BookingService.bookAvailableTime(
                                    availableId,
                                    voucherInventoryId:
                                        voucherInv != null
                                            ? int.tryParse(
                                              voucherInv.toString(),
                                            )
                                            : null,
                                  );
                              debugPrint('BOOKING: server response=$resp');
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Booking successful'),
                                ),
                              );
                              return;
                            } catch (e) {
                              debugPrint(
                                'BOOKING: immediate booking failed: $e — falling back to add-to-cart',
                              );
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Booking failed: ${e.toString()} — item added to cart',
                                  ),
                                ),
                              );
                            }
                          }

                          await provider.add(sessionMap);
                          Navigator.pushNamed(context, '/hivecart');
                        },
                      );
                    },
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Stack(
                          alignment: Alignment.center,
                          children: [
                            Builder(
                              builder: (context) {
                                final base =
                                    dotenv.env['API_BASE_URL'] ??
                                    'http://localhost:3000';
                                final sep = base.endsWith('/') ? '' : '/';
                                return ImageIcon(
                                  NetworkImage(
                                    '$base${sep}assets/images/session_icons/catch_the_skill.png',
                                  ),
                                  color: Colors.black,
                                  size: 32,
                                );
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          "Catch the Skill!",
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.green,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: InkWell(
                    onTap: () {
                      showBookSessionSheet(context, {
                        'session_id': sessionInfo.id,
                        'sessionName': sessionInfo.title,
                        'tutorName': tutor.fullname,
                        'price': sessionInfo.price.replaceFirst('₱', ''),
                        'image':
                            tutor.profileUrl.isNotEmpty
                                ? tutor.profileUrl
                                : null,
                      });
                    },
                    child: Container(
                      color: Colors.orange[700],
                      height: double.infinity,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text(
                            "Request Session",
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            sessionInfo.price,
                            style: const TextStyle(
                              fontSize: 14,
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
