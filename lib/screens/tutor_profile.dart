import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:skillhive/data/learner_profile.dart';
import 'package:skillhive/screens/tutor/tutor_session.dart';
// tutor_session import removed because skills/cards were disabled

class TutorProfileScreen extends StatefulWidget {
  final int tutorId;
  const TutorProfileScreen({Key? key, required this.tutorId}) : super(key: key);

  @override
  State<TutorProfileScreen> createState() => _TutorProfileScreenState();
}

class _TutorProfileScreenState extends State<TutorProfileScreen> {
  late Future<Map<String, dynamic>> _futureTutor;

  @override
  void initState() {
    super.initState();
    _futureTutor = _fetchTutor();
  }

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

  Future<Map<String, dynamic>> _fetchTutor() async {
    final api = dotenv.env['API_BASE_URL'] ?? '';
    try {
      // First, try fetching directly by tutor id (tutors table)
      final byTutorResp = await http.get(
        Uri.parse('$api/api/tutors/${widget.tutorId}'),
      );
      if (byTutorResp.statusCode == 200) {
        final decoded = jsonDecode(byTutorResp.body);
        if (decoded is Map && decoded.isNotEmpty)
          return decoded.cast<String, dynamic>();
      }

      // If the above returned nothing, try querying tutors by user_id (some endpoints return tutors list)
      final byUserResp = await http.get(
        Uri.parse('$api/api/tutors?user_id=${widget.tutorId}'),
      );
      if (byUserResp.statusCode == 200) {
        final decoded2 = jsonDecode(byUserResp.body);
        if (decoded2 is List && decoded2.isNotEmpty) {
          final first = decoded2.first;
          if (first is Map) return Map<String, dynamic>.from(first);
        }
        if (decoded2 is Map && decoded2.isNotEmpty)
          return decoded2.cast<String, dynamic>();
      }
    } catch (_) {}
    return {};
  }

  Future<List<Map<String, dynamic>>> fetchTutorSessions() async {
    final apiUrl = dotenv.env['API_BASE_URL'] ?? '';
    // Resolve tutor id first
    final tutor = await _futureTutor;
    // Use tutors table primary key (tutor['id']) as the canonical tutor id.
    // Do NOT use user_id here — the sessions.tutor_id must match tutors.id.
    final resolvedId = (tutor['id'] ?? widget.tutorId).toString();
    final url = Uri.parse('$apiUrl/api/sessions?tutor_id=$resolvedId');
    final response = await http.get(url);
    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);
      // Client-side filter: only keep sessions whose session.tutor_id
      // matches the tutors table id (resolvedId). We intentionally avoid
      // matching on user_id or other fields.
      final filtered =
          data.where((item) {
            final sid = (item['tutor_id'] ?? item['tutorId'] ?? '').toString();
            return sid.isNotEmpty && sid == resolvedId;
          }).toList();

      // Deduplicate: prefer unique session id, then fallback to title+skillTag
      final seen = <String>{};
      final dedupedList = <dynamic>[];
      for (final item in filtered) {
        final sid =
            (item['id'] ?? item['session_id'] ?? item['sessionId'] ?? '')
                .toString();
        if (sid.isNotEmpty) {
          final key = 'S:$sid';
          if (seen.contains(key)) continue;
          seen.add(key);
          dedupedList.add(item);
          continue;
        }

        final title = (item['title'] ?? '').toString().toLowerCase().trim();
        final skillTag =
            (item['skill_tag'] ?? '').toString().toLowerCase().trim();
        final sig = 'X:$title|$skillTag';
        if (seen.contains(sig)) continue;
        seen.add(sig);
        dedupedList.add(item);
      }

      final deduped = dedupedList;

      // Debug: show whether backend returned sessions for other tutors and dedupe result
      print(
        '[TutorProfile] fetchTutorSessions: tutors.id=$resolvedId returned=${data.length} filtered=${filtered.length} deduped=${deduped.length}',
      );

      final mapped =
          deduped.map<Map<String, dynamic>>((item) {
            return {
              'sessionId': (item['id'] ?? item['session_id'] ?? '').toString(),
              'title': (item['title'] ?? '').toString(),
              'price': '₱${item['price']?.toString() ?? ''}',
              'tutorId': (item['tutor_id'] ?? '').toString(),
              'tutor': (tutor['full_name'] ?? tutor['name'] ?? '').toString(),
              'tutorImage':
                  (tutor['profile_pic_url'] ?? tutor['profile_pic'] ?? '')
                      .toString(),
              'tutorBadge':
                  (tutor['badge_url'] ?? tutor['badge'] ?? '').toString(),
              'tutorBadgeIsNetwork': (tutor['badge_url'] ?? '')
                  .toString()
                  .startsWith('http'),
              'image': 'assets/images/mainpage_pictures/place_holder.png',
              'skillTag': (item['skill_tag'] ?? '').toString(),
              'successfulSessions':
                  int.tryParse(item['successful_sessions']?.toString() ?? '') ??
                  0,
              'rating':
                  double.tryParse(item['rating']?.toString() ?? '') ?? 0.0,
              'ratingCount':
                  int.tryParse(item['rating_count']?.toString() ?? '') ?? 0,
            };
          }).toList();
      return mapped.cast<Map<String, dynamic>>();
    }
    return [];
  }

  Widget _buildSessionCard(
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
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(12),
                    ),
                    image: DecorationImage(
                      image: AssetImage(image),
                      fit: BoxFit.cover,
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
                          CircleAvatar(
                            radius: 12,
                            backgroundColor: Colors.yellow,
                            backgroundImage:
                                (tutorImage.isNotEmpty && tutorImage != 'NULL')
                                    ? (tutorImage.startsWith('http')
                                        ? NetworkImage(tutorImage)
                                            as ImageProvider
                                        : AssetImage(tutorImage)
                                            as ImageProvider)
                                    : AssetImage(learnerProfilePicture)
                                        as ImageProvider,
                          ),
                          if (tutorBadge.isNotEmpty)
                            Positioned(
                              right: -4,
                              bottom: -4,
                              child: SizedBox(
                                width: 20,
                                height: 20,
                                child:
                                    tutorBadgeIsNetwork
                                        ? Image.network(
                                          tutorBadge,
                                          fit: BoxFit.cover,
                                          errorBuilder:
                                              (c, e, s) =>
                                                  const SizedBox.shrink(),
                                        )
                                        : Image.asset(
                                          tutorBadge,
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

  Widget _buildAvatar(
    String imagePath,
    bool isNetwork,
    String borderPath,
    bool borderNetwork,
    String badgePath,
    bool badgeNetwork,
  ) {
    return SizedBox(
      width: 120,
      height: 120,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (borderPath.isNotEmpty)
            borderNetwork
                ? Image.network(
                  borderPath,
                  width: 120,
                  height: 120,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                )
                : Image.asset(
                  borderPath,
                  width: 120,
                  height: 120,
                  fit: BoxFit.cover,
                ),

          ClipRRect(
            borderRadius: BorderRadius.circular(60),
            child:
                isNetwork
                    ? Image.network(
                      imagePath,
                      width: 100,
                      height: 100,
                      fit: BoxFit.cover,
                      errorBuilder:
                          (_, __, ___) => Image.asset(
                            'assets/images/mainpage_pictures/profile_pic.png',
                            width: 100,
                            height: 100,
                            fit: BoxFit.cover,
                          ),
                    )
                    : Image.asset(
                      imagePath.isNotEmpty
                          ? imagePath
                          : 'assets/images/mainpage_pictures/profile_pic.png',
                      width: 100,
                      height: 100,
                      fit: BoxFit.cover,
                    ),
          ),

          if (badgePath.isNotEmpty)
            Positioned(
              right: 0,
              bottom: 0,
              child:
                  badgeNetwork
                      ? Image.network(
                        badgePath,
                        width: 30,
                        height: 30,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                      )
                      : Image.asset(
                        badgePath,
                        width: 30,
                        height: 30,
                        fit: BoxFit.cover,
                      ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tutor Profile'), centerTitle: true),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FutureBuilder<Map<String, dynamic>>(
              future: _futureTutor,
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting)
                  return const Center(child: CircularProgressIndicator());
                final t = snap.data ?? {};
                final profRaw =
                    t['profile_image'] ??
                    t['profile_pic_url'] ??
                    t['profile_pic_asset'] ??
                    t['profile_pic'] ??
                    '';
                final prof = _normalizeImage(profRaw);
                final borderRaw =
                    t['border_image'] ??
                    t['profile_border_url'] ??
                    t['profile_border'] ??
                    '';
                final border = _normalizeImage(borderRaw);
                final badgeRaw =
                    t['badge_image'] ?? t['badge_url'] ?? t['badge'] ?? '';
                final badge = _normalizeImage(badgeRaw);

                final rating = t['rating'] ?? 0;
                final bio = t['bio'] ?? '';
                final name = t['full_name'] ?? t['name'] ?? 'Unknown';

                return Column(
                  children: [
                    _buildAvatar(
                      prof['value'] ?? '',
                      prof['isNetwork'] == true,
                      border['value'] ?? '',
                      border['isNetwork'] == true,
                      badge['value'] ?? '',
                      badge['isNetwork'] == true,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      name,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.star, color: Colors.amber, size: 18),
                        const SizedBox(width: 6),
                        Text(
                          rating.toString(),
                          style: const TextStyle(fontSize: 14),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if ((bio as String).isNotEmpty)
                      Text(bio, textAlign: TextAlign.center),
                    const SizedBox(height: 18),
                    const Divider(),
                  ],
                );
              },
            ),

            const SizedBox(height: 8),
            const Text(
              'Sessions',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            FutureBuilder<List<Map<String, dynamic>>>(
              future: fetchTutorSessions(),
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting)
                  return const Center(child: CircularProgressIndicator());
                final sessions = snap.data ?? [];
                if (sessions.isEmpty) return const SizedBox.shrink();
                return GridView.builder(
                  physics: const NeverScrollableScrollPhysics(),
                  shrinkWrap: true,
                  itemCount: sessions.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 0.75,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                  ),
                  itemBuilder: (context, index) {
                    final s = sessions[index];
                    return _buildSessionCard(
                      context,
                      s['title'] ?? '',
                      s['price'] ?? '',
                      s['tutor'] ?? '',
                      s['tutorImage'] ?? '',
                      s['image'] ??
                          'assets/images/mainpage_pictures/place_holder.png',
                      s['tutorId'] ?? '',
                      s['sessionId'] ?? '',
                      s['tutorBadge'] ?? '',
                      s['tutorBadgeIsNetwork'] == true,
                      () {
                        final sessionId = s['sessionId'] ?? '';
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder:
                                (context) => TutorSessionScreen(
                                  sessionId: sessionId,
                                  requestSessionPrice: s['price'] ?? '₱50',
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
      ),
    );
  }
}
