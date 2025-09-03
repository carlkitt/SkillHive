import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'dart:io';
import '../../../services/booking_service.dart';
import 'package:skillhive/utils/image_helper.dart';
import 'package:shared_preferences/shared_preferences.dart';
// Use correct relative imports for your project structure
import '../../../models/tutor.dart';
import '../../../models/feedback.dart';
import '../../../models/session_info.dart';
import 'package:provider/provider.dart';
import '../../../providers/cart_provider.dart';
import '../../screens/cart/book_session_sheet.dart'; // <-- Add this import
import 'session_bookings_screen.dart';

class TutorSessionScreen extends StatelessWidget {
  final SessionInfo sessionInfo;
  final List<FeedbackModel> feedbacks;
  final Tutor tutor;
  final Map<String, String>?
  sessionTitles; // optional mapping sessionId -> title
  final String reviewsTitle;
  final String requestSessionPrice;

  const TutorSessionScreen({
    Key? key,
    required this.sessionInfo,
    required this.feedbacks,
    required this.tutor,
    this.sessionTitles,
    this.reviewsTitle = "Other Session Reviews of Forager Bee",
    this.requestSessionPrice = '₱50',
  }) : super(key: key);

  Widget _buildBackIcon(BuildContext context) {
    return SafeArea(
      child: IconButton(
        icon: const Icon(Icons.arrow_back, color: Colors.black, size: 28),
        onPressed: () {
          final nav = Navigator.of(context);
          if (nav.canPop()) {
            nav.pop();
          } else {
            nav.pushReplacementNamed('/main');
          }
        },
      ),
    );
  }

  // Minimal profile image provider used by this stateless screen.
  ImageProvider<Object>? _profileImageProvider(String? s) {
    if (s == null) return null;
    final v = s.toString().trim();
    if (v.isEmpty) return null;

    // Remote URL
    if (v.startsWith('http://') || v.startsWith('https://')) {
      return NetworkImage(v);
    }

    // file:// URI -> local file
    if (v.startsWith('file://')) {
      try {
        final filePath = Uri.parse(v).toFilePath();
        return FileImage(File(filePath));
      } catch (_) {
        // fallthrough
      }
    }

    // Asset path packaged with the app
    if (v.startsWith('assets/')) {
      return AssetImage(v);
    }

    // Windows absolute path or plain local file path (prefer FileImage)
    try {
      if (Platform.isWindows && (v.contains(':\\') || v.startsWith('C:'))) {
        final f = File(v);
        if (f.existsSync()) return FileImage(f);
      }
      final f2 = File(v);
      if (f2.existsSync()) return FileImage(f2);
    } catch (_) {
      // ignore
    }

    // Treat as backend-relative path if API_BASE_URL is configured
    final base = dotenv.env['API_BASE_URL'] ?? '';
    if (base.isNotEmpty) {
      final sep = base.endsWith('/') ? '' : '/';
      return NetworkImage('$base$sep$v');
    }

    // Fallback: assume packaged asset
    return AssetImage(v);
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
    // Ensure rating is treated as a number; support numeric and string inputs.
    int ratingInt = 0;
    try {
      final r = double.tryParse(feedback.rating.toString()) ?? 0.0;
      ratingInt = r.floor().clamp(0, 5);
    } catch (_) {
      ratingInt = 0;
    }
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
                  backgroundImage: _profileImageProvider(feedback.profileUrl),
                  child:
                      _profileImageProvider(feedback.profileUrl) == null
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
                          // Show which session this feedback belongs to
                          Flexible(
                            child: Text(
                              // Prefer a provided sessionTitles map; otherwise show matching sessionInfo.title or session id
                              (sessionTitles != null &&
                                      feedback.sessionId.isNotEmpty &&
                                      sessionTitles!.containsKey(
                                        feedback.sessionId,
                                      ))
                                  ? sessionTitles![feedback.sessionId]!
                                  : (feedback.sessionId.isNotEmpty &&
                                      feedback.sessionId == sessionInfo.id)
                                  ? sessionInfo.title
                                  : (feedback.sessionId.isNotEmpty
                                      ? 'Session: ${feedback.sessionId}'
                                      : ''),
                              style: const TextStyle(
                                fontSize: 12,
                                color: Colors.black54,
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
                                size: 28,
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
          // Helpful at the right top corner
          Positioned(
            top: 8,
            right: 12,
            child: Row(
              children: [
                const Icon(
                  Icons.thumb_up_alt_outlined,
                  size: 16,
                  color: Colors.black54,
                ),
                const SizedBox(width: 2),
                Text(
                  'Helpful(${feedback.helpfulCount})',
                  style: const TextStyle(fontSize: 12, color: Colors.black54),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            color: Colors.yellow[700],
            height: 60,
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
                  // Session Info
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
                  // Rating Section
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
                              size: 28,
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
                            // Navigate to all feedbacks/comments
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
                  // Feedback Cards (from backend)
                  if (feedbacks.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      child: Text(
                        'No reviews yet',
                        style: TextStyle(color: Colors.black54),
                      ),
                    )
                  else
                    for (final f in feedbacks) _buildFeedbackCard(f),
                  const SizedBox(height: 8),
                  // Availability chips for quick slot selection
                  if (tutor.availableDays.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16.0,
                        vertical: 8,
                      ),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children:
                            tutor.availableDays.map((d) {
                              return ActionChip(
                                label: Text(d),
                                onPressed: () async {
                                  // Quick open booking with chosen_slot day only
                                  final sessionPayload = {
                                    'session_id': sessionInfo.id,
                                    'sessionName': sessionInfo.title,
                                    'tutorName': tutor.fullname,
                                    'price': sessionInfo.price.replaceFirst(
                                      '₱',
                                      '',
                                    ),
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
                                    allowVoucher: false,
                                    onConfirm: (booking) async {
                                      debugPrint(
                                        'BOOKING onConfirm called with: $booking',
                                      );
                                      final provider =
                                          Provider.of<CartProvider>(
                                            context,
                                            listen: false,
                                          );
                                      final slot =
                                          booking['slot']
                                              as Map<String, dynamic>?;
                                      final sessionMap =
                                          Map<String, dynamic>.from(
                                            booking['session'] ??
                                                sessionPayload,
                                          );
                                      if (slot != null)
                                        sessionMap['chosen_slot'] = slot;

                                      // Try immediate booking if available_time id is present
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
                                              ? int.tryParse(
                                                idCandidate.toString(),
                                              )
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
                                          debugPrint(
                                            'BOOKING: server response=$resp',
                                          );
                                          ScaffoldMessenger.of(
                                            context,
                                          ).showSnackBar(
                                            const SnackBar(
                                              content: Text(
                                                'Booking successful',
                                              ),
                                            ),
                                          );
                                          return;
                                        } catch (e) {
                                          debugPrint(
                                            'BOOKING: immediate booking failed: $e — falling back to add-to-cart',
                                          );
                                          ScaffoldMessenger.of(
                                            context,
                                          ).showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                'Booking failed: ${e.toString()} — item added to cart',
                                              ),
                                            ),
                                          );
                                        }
                                      }

                                      // Fallback: add to cart
                                      debugPrint(
                                        'BOOKING: adding to cart sessionMap=$sessionMap',
                                      );
                                      await provider.add(sessionMap);
                                      Navigator.pushNamed(context, '/hivecart');
                                    },
                                  );
                                },
                              );
                            }).toList(),
                      ),
                    ),
                  // Reviews Divider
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
                              // TODO: Show all feedbacks/comments
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Tutor Info Card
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
                                        tutor.profileUrl.isEmpty
                                            ? const Icon(
                                              Icons.person,
                                              color: Colors.white,
                                              size: 28,
                                            )
                                            : null,
                                  ),
                                ),
                                // Badge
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
                                      Icons
                                          .verified, // or any badge icon you want
                                      color: Colors.black,
                                      size: 16,
                                    ),
                                  ),
                                ),
                                // Status
                                Positioned(
                                  top: 0,
                                  right: 0,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: Colors.yellow[700],
                                      borderRadius: BorderRadius.circular(8),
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
                                crossAxisAlignment: CrossAxisAlignment.start,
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
                                            const SizedBox(width: 8),
                                            // Button to view bookings for this tutor/session
                                            Column(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              children: [
                                                TextButton(
                                                  onPressed: () async {
                                                    final prefs =
                                                        await SharedPreferences.getInstance();
                                                    final token = prefs
                                                        .getString('jwt_token');
                                                    final tid =
                                                        tutor.id is int
                                                            ? tutor.id as int
                                                            : int.tryParse(
                                                                  tutor.id
                                                                      .toString(),
                                                                ) ??
                                                                0;
                                                    final sid =
                                                        sessionInfo.id is int
                                                            ? sessionInfo.id
                                                                as int
                                                            : int.tryParse(
                                                                  sessionInfo.id
                                                                      .toString(),
                                                                ) ??
                                                                0;
                                                    Navigator.of(context).push(
                                                      MaterialPageRoute(
                                                        builder:
                                                            (_) =>
                                                                SessionBookingsScreen(
                                                                  tutorId: tid,
                                                                  sessionId:
                                                                      sid,
                                                                  jwtToken:
                                                                      token,
                                                                ),
                                                      ),
                                                    );
                                                  },
                                                  child: const Text(
                                                    'View Bookings',
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                      Expanded(
                                        child: Column(
                                          children: [
                                            Text(
                                              tutor.totalSessions.toString(),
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
                  // TODO: Start the Buzz action
                },
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Stack(
                      children: [
                        // Use backend-hosted beehive icon for Start the Buzz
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
                              size: 28,
                            );
                          },
                        ),
                        // overlay badge removed: only backend icon will be shown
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
                  // Open the shared booking sheet for quick catch action
                  final sessionPayload = {
                    'session_id': sessionInfo.id,
                    'sessionName': sessionInfo.title,
                    'tutorName': tutor.fullname,
                    'price': sessionInfo.price.replaceFirst('₱', ''),
                    'image':
                        tutor.profileUrl.isNotEmpty ? tutor.profileUrl : null,
                  };
                  debugPrint(
                    'BOTTOM NAV CATCH: sessionPayload=$sessionPayload',
                  );
                  await showBookSessionSheet(
                    context,
                    sessionPayload,
                    confirmLabel: 'Catch',
                    allowVoucher: false,
                    onConfirm: (booking) async {
                      debugPrint('BOTTOM NAV BOOKING onConfirm: $booking');
                      final provider = Provider.of<CartProvider>(
                        context,
                        listen: false,
                      );
                      final slot = booking['slot'] as Map<String, dynamic>?;
                      final sessionMap = Map<String, dynamic>.from(
                        booking['session'] ?? sessionPayload,
                      );
                      if (slot != null) sessionMap['chosen_slot'] = slot;

                      // Try immediate booking if available_time id is present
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
                          debugPrint(
                            'BOOKING: attempting immediate book available_time_id=$availableId',
                          );
                          final resp = await BookingService.bookAvailableTime(
                            availableId,
                          );
                          debugPrint('BOOKING: server response=$resp');
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Booking successful')),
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

                      debugPrint(
                        'BOTTOM NAV BOOKING: adding to cart sessionMap=$sessionMap',
                      );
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
                              size: 28,
                            );
                          },
                        ),
                        // overlay badge removed: only backend icon will be shown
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
                  // Use the shared booking sheet
                  showBookSessionSheet(context, {
                    'session_id': sessionInfo.id,
                    'sessionName': sessionInfo.title,
                    'tutorName': tutor.fullname,
                    'price': sessionInfo.price,
                    'image': '', // Provide image URL if available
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
                        requestSessionPrice,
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
  }
}
