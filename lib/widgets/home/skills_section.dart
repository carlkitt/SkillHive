import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:skillhive/screens/tutor/tutor_session.dart';
import 'dart:convert';
import 'package:skillhive/data/learner_profile.dart';
import 'package:skillhive/widgets/remote_asset.dart';

class SkillsSection extends StatelessWidget {
  const SkillsSection({super.key});

  // Normalize incoming image values. Returns an object with 'value' and 'isNetwork'.
  Map<String, dynamic> _normalizeImage(dynamic raw) {
    if (raw == null) return {'value': '', 'isNetwork': false};
    final s = raw.toString();
    if (s.isEmpty || s == 'NULL') return {'value': '', 'isNetwork': false};
    final assetIndex = s.indexOf('assets/');
    if (assetIndex != -1)
      return {'value': s.substring(assetIndex), 'isNetwork': false};
    if (s.startsWith('http://') || s.startsWith('https://'))
      return {'value': s, 'isNetwork': true};
    if (s.startsWith('/')) {
      final base = dotenv.env['API_BASE_URL'] ?? '';
      final trimmed =
          base.endsWith('/') ? base.substring(0, base.length - 1) : base;
      return {'value': '$trimmed$s', 'isNetwork': true};
    }
    if (s.contains('uploads') ||
        s.endsWith('.png') ||
        s.endsWith('.jpg') ||
        s.endsWith('.jpeg')) {
      final base = dotenv.env['API_BASE_URL'] ?? '';
      final sep = base.endsWith('/') ? '' : '/';
      return {'value': '$base$sep$s', 'isNetwork': true};
    }
    return {'value': '', 'isNetwork': false};
  }

  Future<List<Map<String, dynamic>>> fetchSkillsFromBackend() async {
    final apiUrl = dotenv.env['API_BASE_URL'] ?? '';
    final url = Uri.parse('$apiUrl/api/sessions'); // Use sessions endpoint
    final response = await http.get(url);
    if (response.statusCode != 200) throw Exception('Failed to load skills');

    final List<dynamic> data = jsonDecode(response.body);

    // Fetch legacy users list to use as a fallback when tutors table doesn't have a record
    final usersResp = await http.get(Uri.parse('$apiUrl/api/user'));
    List<dynamic> users = [];
    if (usersResp.statusCode == 200) {
      try {
        users = jsonDecode(usersResp.body) as List<dynamic>;
      } catch (_) {
        users = [];
      }
    }

    final usersList = users.cast<Map<String, dynamic>>();
    final List<Map<String, dynamic>> mapped = [];
    // Cache tutor records by tutors.id to avoid multiple network calls and
    // ensure every card for the same tutor uses identical name/image data.
    final Map<String, Map<String, dynamic>> tutorCache = {};

    for (final item in data) {
      final tutorIdStr = (item['tutor_id'] ?? '').toString();
      final tutorTableId = (item['tutor_table_id'] ?? '').toString();

      // Collect embedded fields (may be present for backwards compatibility)
      final embeddedTutorFullName =
          (item['tutor_full_name'] ??
                  item['tutorFullName'] ??
                  item['tutor_fullname'] ??
                  '')
              .toString();
      final embeddedTutorProfile =
          (item['tutor_profile_url'] ??
                  item['tutor_profile'] ??
                  item['tutor_profileUrl'] ??
                  '')
              .toString();
      final embeddedTutorUserId =
          (item['tutor_user_id'] ??
                  item['tutor_userid'] ??
                  item['tutor_userId'] ??
                  '')
              .toString();

      Map<String, dynamic>? tutorObj;
      // Prefer matching by users.user_id (the user_id mapping, e.g. 6) so the
      // displayed name/image comes from the users table when available. This
      // ensures cards will use user_id=6 (Jorge) instead of mismatched tutors.id.
      if (usersList.isNotEmpty) {
        final matches =
            usersList.where((t) {
              final candidateId =
                  (t['user_id'] ?? t['id'] ?? t['userId'] ?? '').toString();
              final roleVal = (t['role'] ?? '').toString().toLowerCase();
              final idsMatch =
                  candidateId == tutorIdStr ||
                  candidateId == embeddedTutorUserId ||
                  candidateId == (item['tutor_user_id'] ?? '').toString();
              final roleOk = roleVal.isEmpty || roleVal == 'tutor';
              return idsMatch && roleOk;
            }).toList();
        if (matches.isNotEmpty) {
          // Prefer a match where the candidateId equals the canonical session tutor id
          final preferred = matches.firstWhere((t) {
            final candidateId =
                (t['user_id'] ?? t['id'] ?? t['userId'] ?? '').toString();
            return candidateId == tutorIdStr;
          }, orElse: () => matches.first);
          // Ensure we have a mutable Map<String, dynamic>
          tutorObj = Map<String, dynamic>.from(preferred);
        }
      }

      // If users table didn't resolve the tutor, try tutors table by tutorTableId
      if (tutorObj == null && tutorTableId.isNotEmpty) {
        tutorObj = tutorCache[tutorTableId];
        if (tutorObj == null) {
          try {
            final tResp = await http.get(
              Uri.parse('$apiUrl/api/tutors/$tutorTableId'),
            );
            if (tResp.statusCode == 200) {
              tutorObj = jsonDecode(tResp.body) as Map<String, dynamic>;
              tutorCache[tutorTableId] = tutorObj;
            }
          } catch (_) {
            tutorObj = null;
          }
        }
      }

      // If no tutors/users record, prefer embedded session fields (back-compat)
      if (tutorObj == null && embeddedTutorFullName.isNotEmpty) {
        tutorObj = {
          'full_name': embeddedTutorFullName,
          'profile_pic_url': embeddedTutorProfile,
        };
      }

      final badgeRaw =
          tutorObj != null
              ? (tutorObj['badge_url'] ?? tutorObj['badge'] ?? '')
              : '';
      final badgeNorm = _normalizeImage(badgeRaw);

      // Decide tutor name & image: prefer tutors table (if available), then embedded, then legacy user
      final tutorName =
          tutorObj != null
              ? (tutorObj['full_name'] ??
                      tutorObj['name'] ??
                      tutorObj['fullName'] ??
                      '')
                  .toString()
              : (item['tutor_name'] ?? item['tutor_id'] ?? '').toString();

      final tutorImageRaw =
          tutorObj != null
              ? (tutorObj['profile_pic_url'] ??
                  tutorObj['profile_pic'] ??
                  tutorObj['avatar'] ??
                  tutorObj['profile_image'] ??
                  '')
              : '';
      final tutorImageNorm = _normalizeImage(tutorImageRaw);

      // Use tutors table id (tutorTableId) as canonical tutor id when available.
      final canonicalTutorId =
          tutorTableId.isNotEmpty
              ? tutorTableId
              : (item['tutor_id'] ?? '').toString();

      mapped.add({
        'sessionId': (item['id'] ?? item['session_id'] ?? '').toString(),
        'title': (item['title'] ?? '').toString(),
        'price': '₱${item['price']?.toString() ?? ''}',
        // expose both: canonical tutors.id and original session.tutor_id
        'tutorTableId': tutorTableId,
        'tutorId': canonicalTutorId,
        'tutor': tutorName,
        'tutorImage': tutorImageNorm['value'] ?? '',
        'tutorBadge': badgeNorm['value'] ?? '',
        'tutorBadgeIsNetwork': badgeNorm['isNetwork'] == true,
        'image': 'assets/images/mainpage_pictures/place_holder.png',
        'skillTag': (item['skill_tag'] ?? '').toString(),
        'successfulSessions':
            int.tryParse(item['successful_sessions']?.toString() ?? '') ?? 0,
        'rating': double.tryParse(item['rating']?.toString() ?? '') ?? 0.0,
        'ratingCount':
            int.tryParse(item['rating_count']?.toString() ?? '') ?? 0,
      });
    }

    // Deduplicate robustly: prefer unique sessionId when available, then
    // fall back to a signature of tutor+title+skillTag to catch duplicates
    final seen = <String>{};
    final List<Map<String, dynamic>> uniqueList = [];
    for (final s in mapped) {
      final sessionId = (s['sessionId'] ?? '').toString();
      if (sessionId.isNotEmpty) {
        final key = 'S:$sessionId';
        if (seen.contains(key)) continue;
        seen.add(key);
        uniqueList.add(s);
        continue;
      }

      final tutorId = (s['tutorTableId'] ?? s['tutorId'] ?? '').toString();
      final title = (s['title'] ?? '').toString().toLowerCase().trim();
      final skillTag = (s['skillTag'] ?? '').toString().toLowerCase().trim();
      final sig = 'T:$tutorId|$title|$skillTag';
      if (seen.contains(sig)) continue;
      seen.add(sig);
      uniqueList.add(s);
    }

    return uniqueList;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Skills',
            style: TextStyle(fontSize: 14, color: Colors.black),
          ),
          const SizedBox(height: 10),
          FutureBuilder<List<Map<String, dynamic>>>(
            future: fetchSkillsFromBackend(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              } else if (snapshot.hasError) {
                return Center(child: Text('Error: ${snapshot.error}'));
              }
              final skills = snapshot.data ?? [];
              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                  childAspectRatio: 0.75,
                ),
                itemCount: skills.length,
                itemBuilder: (context, index) {
                  final skill = skills[index];
                  return _buildSkillCard(
                    context,
                    skill['title'] ?? '',
                    skill['price'] ?? '',
                    skill['tutor'] ?? '',
                    skill['tutorImage'] ?? '',
                    skill['image'] ??
                        'assets/images/mainpage_pictures/place_holder.png',
                    skill['tutorId'] ?? '',
                    skill['sessionId'] ?? '',
                    skill['tutorBadge'] ?? '',
                    skill['tutorBadgeIsNetwork'] == true,
                    () {
                      final sessionId = skill['sessionId'];
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder:
                              (context) => TutorSessionScreen(
                                sessionId: sessionId,
                                reviewsTitle: 'Other Session Reviews',
                                requestSessionPrice: skill['price'] ?? '₱50',
                              ),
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
    );
  }

  Widget _buildSkillCard(
    BuildContext context,
    String title,
    String price,
    String tutor,
    String tutorImage,
    String image,
    String tutorId,
    String sessionId,
    String tutorBadge,
    bool tutorBadgeIsNetwork,
    VoidCallback onTap,
  ) {
    final backendBase = dotenv.env['API_BASE_URL'] ?? 'http://localhost:3000';

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        splashColor: Colors.yellow.withOpacity(0.3),
        child: Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 4,
          margin: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(12),
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    height: double.infinity,
                    child: RemoteAsset(
                      image,
                      backendBase: backendBase,
                      fit: BoxFit.cover,
                      width: double.infinity,
                      height: double.infinity,
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8.0),
                child: Text(
                  price,
                  style: const TextStyle(color: Colors.green, fontSize: 12),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Row(
                  children: [
                    SizedBox(
                      width: 24,
                      height: 24,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          ClipOval(
                            child: SizedBox(
                              width: 24,
                              height: 24,
                              child:
                                  (tutorImage.isNotEmpty &&
                                          tutorImage != 'NULL')
                                      ? RemoteAsset(
                                        tutorImage,
                                        backendBase: backendBase,
                                        width: 24,
                                        height: 24,
                                        fit: BoxFit.cover,
                                      )
                                      : Image.asset(
                                        learnerProfilePicture,
                                        fit: BoxFit.cover,
                                        width: 24,
                                        height: 24,
                                      ),
                            ),
                          ),
                          if (tutorBadge.isNotEmpty)
                            Positioned(
                              right: -4,
                              bottom: -4,
                              child: SizedBox(
                                width: 20,
                                height: 20,
                                child: RemoteAsset(
                                  tutorBadge,
                                  backendBase: backendBase,
                                  width: 20,
                                  height: 20,
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        tutor,
                        style: const TextStyle(fontSize: 12),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
