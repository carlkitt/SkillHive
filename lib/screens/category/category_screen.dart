import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:skillhive/data/learner_profile.dart';
import 'package:skillhive/screens/tutor/tutor_session.dart';
import 'package:skillhive/widgets/remote_asset.dart';

class CategoryScreen extends StatefulWidget {
  final String? categoryId;
  final String? categoryName;
  const CategoryScreen({Key? key, this.categoryId, this.categoryName})
    : super(key: key);

  @override
  State<CategoryScreen> createState() => _CategoryScreenState();
}

class _CategoryScreenState extends State<CategoryScreen> {
  late Future<List<Map<String, dynamic>>> _futureSessions;
  String _sortMode = 'combined'; // 'ratings' | 'sessions' | 'combined'

  @override
  void initState() {
    super.initState();
    _futureSessions = _fetchSessions();
  }

  Future<List<Map<String, dynamic>>> _fetchSessions() async {
    final api = dotenv.env['API_BASE_URL'] ?? '';
    if (api.isEmpty) {
      // API base not configured; avoid making requests and return empty list.
      return [];
    }

    List<dynamic> sessions = [];
    try {
      final catId = (widget.categoryId ?? '').toString().trim();
      final uri =
          catId.isNotEmpty
              ? Uri.parse(
                '${api}/api/sessions?category_id=${Uri.encodeComponent(catId)}',
              )
              : Uri.parse('${api}/api/sessions');

      final sessionsResp = await http.get(uri);
      if (sessionsResp.statusCode == 200) {
        sessions = jsonDecode(sessionsResp.body) as List<dynamic>;
      } else {
        return [];
      }
    } catch (e) {
      // Network or parsing error
      return [];
    }

    // fetch users/tutors to map tutor info
    List<dynamic> users = [];
    try {
      final uResp = await http.get(Uri.parse('${api}/api/user'));
      if (uResp.statusCode == 200) {
        users = jsonDecode(uResp.body) as List<dynamic>;
      }
    } catch (_) {
      // ignore and continue with empty users list
    }

    final catName =
        (widget.categoryName ?? '').replaceAll('\n', ' ').toLowerCase().trim();
    final catIdProvided =
        (widget.categoryId ?? '').toString().trim().isNotEmpty;

    final mapped =
        sessions
            .map<Map<String, dynamic>>((item) {
              dynamic tutorObj;
              if (users.isNotEmpty) {
                try {
                  tutorObj = users.firstWhere(
                    (t) =>
                        t['user_id'].toString() ==
                        (item['tutor_id'] ?? '').toString(),
                    orElse: () => null,
                  );
                } catch (_) {
                  tutorObj = null;
                }
              }

              return {
                'sessionId':
                    (item['session_id'] ?? item['id'] ?? '').toString(),
                'title': (item['title'] ?? '').toString(),
                'price': '₱${item['price']?.toString() ?? ''}',
                'tutorId': (item['tutor_id'] ?? '').toString(),
                'tutor':
                    tutorObj != null
                        ? (tutorObj['full_name'] ?? '').toString()
                        : (item['tutor_id'] ?? '').toString(),
                'tutorImage':
                    tutorObj != null
                        ? (tutorObj['profile_pic_url'] ??
                            tutorObj['profile_pic'] ??
                            '')
                        : '',
                'image': 'assets/images/mainpage_pictures/place_holder.png',
                'skillTag': (item['skill_tag'] ?? '').toString(),
                'successfulSessions':
                    int.tryParse(
                      item['successful_sessions']?.toString() ?? '',
                    ) ??
                    0,
                'rating':
                    double.tryParse(item['rating']?.toString() ?? '') ?? 0.0,
                'ratingCount':
                    int.tryParse(item['rating_count']?.toString() ?? '') ?? 0,
              };
            })
            .where((m) {
              // If backend already filtered by category_id, skip client-side tag filtering.
              if (catIdProvided) return true;
              if (catName.isEmpty) return true;
              final tag = (m['skillTag'] ?? '').toString().toLowerCase();
              return tag.contains(catName) ||
                  catName.contains(tag) ||
                  tag.split('/').any((p) => catName.contains(p.trim()));
            })
            .toList();

    // Deduplicate mapped sessions: prefer unique sessionId, then fall back
    // to a signature of tutorId|title|skillTag to collapse visually identical items.
    final seen = <String>{};
    final List<Map<String, dynamic>> uniqueList = [];
    for (final m in mapped) {
      final sessionId = (m['sessionId'] ?? '').toString();
      if (sessionId.isNotEmpty) {
        final key = 'S:$sessionId';
        if (seen.contains(key)) continue;
        seen.add(key);
        uniqueList.add(m);
        continue;
      }

      final tutorId = (m['tutorId'] ?? '').toString();
      final title = (m['title'] ?? '').toString().toLowerCase().trim();
      final skillTag = (m['skillTag'] ?? '').toString().toLowerCase().trim();
      final sig = 'X:$tutorId|$title|$skillTag';
      if (seen.contains(sig)) continue;
      seen.add(sig);
      uniqueList.add(m);
    }

    return uniqueList;
  }

  List<Map<String, dynamic>> _sortSessions(List<Map<String, dynamic>> list) {
    final copied = List<Map<String, dynamic>>.from(list);
    if (_sortMode == 'ratings') {
      copied.sort((a, b) => (b['rating'] as num).compareTo(a['rating'] as num));
    } else if (_sortMode == 'sessions') {
      copied.sort(
        (a, b) => (b['successfulSessions'] as num).compareTo(
          a['successfulSessions'] as num,
        ),
      );
    } else {
      // combined: simple weighted score = rating * 10 + successfulSessions
      copied.sort((a, b) {
        final sa = (a['rating'] as num) * 10 + (a['successfulSessions'] as num);
        final sb = (b['rating'] as num) * 10 + (b['successfulSessions'] as num);
        return sb.compareTo(sa);
      });
    }
    return copied;
  }

  void _onSortSelected(String mode) {
    setState(() {
      _sortMode = mode;
      // no need to re-fetch; sorting will be applied in FutureBuilder
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // Top bar with back and filter
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  IconButton(
                    icon: Icon(Icons.arrow_back, color: Colors.black),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const Spacer(),
                  PopupMenuButton<String>(
                    icon: const Icon(Icons.filter_list, color: Colors.black),
                    onSelected: _onSortSelected,
                    itemBuilder:
                        (context) => [
                          CheckedPopupMenuItem(
                            value: 'ratings',
                            checked: _sortMode == 'ratings',
                            child: const Text('Most ratings'),
                          ),
                          CheckedPopupMenuItem(
                            value: 'sessions',
                            checked: _sortMode == 'sessions',
                            child: const Text('Most sessions'),
                          ),
                          CheckedPopupMenuItem(
                            value: 'combined',
                            checked: _sortMode == 'combined',
                            child: const Text('Combined'),
                          ),
                        ],
                  ),
                ],
              ),
            ),
            const Divider(height: 1, thickness: 1, color: Colors.grey),
            // Header
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Column(
                children: [
                  SizedBox(
                    height: 48,
                    child: RemoteAsset(
                      'assets/images/category.png',
                      backendBase:
                          dotenv.env['API_BASE_URL'] ?? 'http://localhost:3000',
                      height: 48,
                      fit: BoxFit.contain,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    widget.categoryName ?? '',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, thickness: 1, color: Colors.grey),
            // Sessions grid
            Expanded(
              child: FutureBuilder<List<Map<String, dynamic>>>(
                future: _futureSessions,
                builder: (context, snap) {
                  if (snap.connectionState == ConnectionState.waiting)
                    return const Center(child: CircularProgressIndicator());
                  if (snap.hasError)
                    return Center(child: Text('Error: ${snap.error}'));
                  final sessions = _sortSessions(snap.data ?? []);
                  if (sessions.isEmpty)
                    return const Center(
                      child: Text('No sessions found for this category'),
                    );

                  return GridView.builder(
                    padding: const EdgeInsets.all(12),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 8,
                          mainAxisSpacing: 8,
                          childAspectRatio: 0.75,
                        ),
                    itemCount: sessions.length,
                    itemBuilder: (context, index) {
                      final s = sessions[index];
                      return _buildSkillCard(
                        context,
                        s['title'] ?? '',
                        s['price'] ?? '',
                        s['tutor'] ?? '',
                        s['tutorImage'] ?? '',
                        s['image'] ??
                            'assets/images/mainpage_pictures/place_holder.png',
                        s['tutorId'] ?? '',
                        s['sessionId'] ?? '',
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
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
  ) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder:
                  (context) => TutorSessionScreen(
                    sessionId: sessionId,
                    reviewsTitle: 'Session Reviews',
                    requestSessionPrice: price,
                  ),
            ),
          );
        },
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
                  decoration: const BoxDecoration(
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(12),
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(12),
                    ),
                    child: RemoteAsset(
                      image,
                      backendBase:
                          dotenv.env['API_BASE_URL'] ?? 'http://localhost:3000',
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
                    CircleAvatar(
                      radius: 12,
                      backgroundColor: Colors.yellow,
                      backgroundImage:
                          (tutorImage.isNotEmpty && tutorImage != 'NULL')
                              ? (tutorImage.startsWith('http')
                                  ? NetworkImage(tutorImage) as ImageProvider
                                  : AssetImage(tutorImage) as ImageProvider)
                              : AssetImage(learnerProfilePicture)
                                  as ImageProvider,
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
