import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class TutorProfileScreen extends StatefulWidget {
  final int tutorId;
  const TutorProfileScreen({Key? key, required this.tutorId}) : super(key: key);

  @override
  State<TutorProfileScreen> createState() => _TutorProfileScreenState();
}

class _TutorProfileScreenState extends State<TutorProfileScreen> {
  late Future<Map<String, dynamic>> _futureTutor;
  late Future<List<Map<String, dynamic>>> _futureSkills;

  @override
  void initState() {
    super.initState();
    _futureTutor = _fetchTutor();
    _futureSkills = _fetchSkills();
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
      final resp = await http.get(
        Uri.parse('$api/api/tutors/${widget.tutorId}'),
      );
      if (resp.statusCode == 200) {
        final decoded = jsonDecode(resp.body);
        if (decoded is Map) return decoded.cast<String, dynamic>();
      }
    } catch (_) {}
    return {};
  }

  Future<List<Map<String, dynamic>>> _fetchSkills() async {
    final api = dotenv.env['API_BASE_URL'] ?? '';
    try {
      final resp = await http.get(
        Uri.parse('$api/api/tutors/${widget.tutorId}/skills'),
      );
      if (resp.statusCode == 200) {
        final decoded = jsonDecode(resp.body);
        if (decoded is List) {
          final list =
              decoded
                  .map<Map<String, dynamic>>(
                    (e) => Map<String, dynamic>.from(e),
                  )
                  .toList();
          list.sort((a, b) {
            final pa = (a['popularity'] ?? a['count'] ?? 0);
            final pb = (b['popularity'] ?? b['count'] ?? 0);
            return (pb as num).compareTo(pa as num);
          });
          return list;
        }
      }
    } catch (_) {}
    return [];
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

            const SizedBox(height: 12),
            const Text(
              'Skills',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),

            FutureBuilder<List<Map<String, dynamic>>>(
              future: _futureSkills,
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting)
                  return const Center(child: CircularProgressIndicator());
                final skills = snap.data ?? [];
                if (skills.isEmpty) return const Text('No skills available');

                return GridView.builder(
                  physics: const NeverScrollableScrollPhysics(),
                  shrinkWrap: true,
                  itemCount: skills.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 3 / 2,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                  ),
                  itemBuilder: (context, index) {
                    final s = skills[index];
                    final title = s['name'] ?? s['skill'] ?? 'Skill';
                    final pop = s['popularity'] ?? s['count'] ?? 0;
                    final imgRaw = s['image'] ?? s['image_url'] ?? '';
                    final n = _normalizeImage(imgRaw);
                    final isNet = n['isNetwork'] == true;
                    final img = n['value'] ?? '';

                    return Card(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: InkWell(
                        onTap: () {},
                        child: Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child:
                                    img.isEmpty
                                        ? Container(color: Colors.grey.shade200)
                                        : isNet
                                        ? Image.network(
                                          img,
                                          width: double.infinity,
                                          fit: BoxFit.cover,
                                          errorBuilder:
                                              (_, __, ___) => Container(
                                                color: Colors.grey.shade200,
                                              ),
                                        )
                                        : Image.asset(
                                          img,
                                          width: double.infinity,
                                          fit: BoxFit.cover,
                                        ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                title,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Popularity: $pop',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey,
                                    ),
                                  ),
                                  Icon(
                                    Icons.arrow_forward_ios,
                                    size: 12,
                                    color: Colors.grey,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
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
