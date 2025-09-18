import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:skillhive/screens/tutor_profile.dart';
import 'package:skillhive/screens/category/category_screen.dart';
import 'package:skillhive/widgets/remote_asset.dart';
import 'package:skillhive/utils/profile_notifier.dart';
import 'package:shared_preferences/shared_preferences.dart';

class CategorySection extends StatefulWidget {
  final VoidCallback? onCategoryTap;
  const CategorySection({Key? key, this.onCategoryTap}) : super(key: key);

  @override
  State<CategorySection> createState() => _CategorySectionState();
}

class _CategorySectionState extends State<CategorySection> {
  late Future<List<Map<String, dynamic>>> _futureTutors;

  @override
  void initState() {
    super.initState();
    _futureTutors = _fetchFeaturedTutors();
  }

  // Normalize incoming image values. Return an object with 'value' and 'isNetwork'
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

  Future<List<Map<String, dynamic>>> _fetchFeaturedTutors() async {
    try {
      final api = dotenv.env['API_BASE_URL'] ?? '';
      final resp = await http.get(Uri.parse('$api/api/featured_tutors'));
      if (resp.statusCode == 200) {
        final decoded = jsonDecode(resp.body);
        if (decoded is List) {
          // Map incoming entries then remove duplicates by resolved id
          final mapped =
              decoded.map<Map<String, dynamic>>((e) {
                // Prefer user_id first (the backend's /api/tutors currently expects
                // a users.user_id). Fall back to tutor_id, id, then user_id if needed.
                final rawId =
                    e['user_id'] ??
                    e['tutor_id'] ??
                    e['tutorId'] ??
                    e['id'] ??
                    '';
                final tutorId = rawId != null ? rawId.toString() : '';
                final name = (e['full_name'] ?? e['name'] ?? '').toString();
                final category =
                    (e['category_name'] ?? e['category'] ?? '').toString();

                final rawImg =
                    e['profile_image'] ??
                    e['profile_pic_url'] ??
                    e['profile_pic'] ??
                    e['image'] ??
                    '';
                final norm = _normalizeImage(rawImg);

                final rawBorder =
                    e['profile_border_url'] ?? e['profile_border'] ?? '';
                final borderNorm = _normalizeImage(rawBorder);

                final rawBadge = e['badge_url'] ?? e['badge'] ?? '';
                final badgeNorm = _normalizeImage(rawBadge);

                // Force the tutor border asset for featured tutors when we have a tutor id
                const tutorAsset =
                    'assets/images/profile_icons/tutor_border.png';
                final resolvedBorder =
                    (tutorId.isNotEmpty)
                        ? tutorAsset
                        : (borderNorm['value'] ?? '');
                final resolvedBorderIsNetwork =
                    (tutorId.isNotEmpty)
                        ? false
                        : (borderNorm['isNetwork'] == true);

                return {
                  'id': tutorId,
                  // keep original tutor_id (table id) when available
                  'tutorTableId': (e['tutor_id'] ?? e['id'] ?? '')?.toString(),
                  'name': name.isNotEmpty ? name : 'Unknown',
                  'category': category.isNotEmpty ? category : 'General',
                  'image': norm['value'] ?? '',
                  'isNetwork': norm['isNetwork'] == true,
                  'border': resolvedBorder,
                  'borderIsNetwork': resolvedBorderIsNetwork,
                  'badge': badgeNorm['value'] ?? '',
                  'badgeIsNetwork': badgeNorm['isNetwork'] == true,
                  'onTap': () {
                    if (tutorId.isNotEmpty) {
                      final parsed = int.tryParse(tutorId);
                      if (parsed != null && parsed > 0) {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => TutorProfileScreen(tutorId: parsed),
                          ),
                        );
                      } else {
                        widget.onCategoryTap?.call();
                      }
                    } else {
                      widget.onCategoryTap?.call();
                    }
                  },
                };
              }).toList();

          // Remove duplicates keeping first occurrence; use id when available
          final seen = <String>{};
          final unique = <Map<String, dynamic>>[];
          for (final t in mapped) {
            final tutorTableId = (t['tutorTableId'] ?? '').toString();
            final userId = (t['id'] ?? '').toString();
            final name = (t['name'] ?? '').toString();
            final image = (t['image'] ?? '').toString();

            // Dedup priority: tutorTableId -> userId -> name|image signature
            final key =
                tutorTableId.isNotEmpty
                    ? 'T:$tutorTableId'
                    : (userId.isNotEmpty ? 'U:$userId' : 'N:${name}|${image}');

            if (seen.contains(key)) continue;
            seen.add(key);
            unique.add(t);
          }

          return unique;
        }
      }
    } catch (e) {
      // ignore and fall back to static sample
    }

    // Fallback static list
    return [
      {
        'id': '1',
        'name': 'Juan Deguzman',
        'category': 'Programming & Development',
        'image': 'assets/images/mainpage_pictures/profile_pic.png',
        'isNetwork': false,
        'border': '',
        'borderIsNetwork': false,
        'badge': '',
        'badgeIsNetwork': false,
        'onTap': () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => TutorProfileScreen(tutorId: 1)),
          );
        },
      },
      {
        'id': '2',
        'name': 'Maria Santos',
        'category': 'Creative & Design',
        'image': 'assets/images/mainpage_pictures/profile_pic.png',
        'isNetwork': false,
        'border': '',
        'borderIsNetwork': false,
        'badge': '',
        'badgeIsNetwork': false,
        'onTap': () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => TutorProfileScreen(tutorId: 2)),
          );
        },
      },
      {
        'id': '3',
        'name': 'Carlos Reyes',
        'category': 'Productivity & Tools',
        'image': 'assets/images/mainpage_pictures/profile_pic.png',
        'isNetwork': false,
        'border': '',
        'borderIsNetwork': false,
        'badge': '',
        'badgeIsNetwork': false,
        'onTap': () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => TutorProfileScreen(tutorId: 3)),
          );
        },
      },
      {
        'id': '4',
        'name': 'Anna Cruz',
        'category': 'Career & Communication',
        'image': 'assets/images/mainpage_pictures/profile_pic.png',
        'isNetwork': false,
        'border': '',
        'borderIsNetwork': false,
        'badge': '',
        'badgeIsNetwork': false,
        'onTap': () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => TutorProfileScreen(tutorId: 4)),
          );
        },
      },
    ];
  }

  @override
  Widget build(BuildContext context) {
    final List<VoidCallback> categoryActions = [
      () => Navigator.push(
        context,
        MaterialPageRoute(
          builder:
              (_) => CategoryScreen(
                categoryId: '1',
                categoryName: 'Programming &\nDevelopment',
              ),
        ),
      ),
      () => Navigator.push(
        context,
        MaterialPageRoute(
          builder:
              (_) => CategoryScreen(
                categoryId: '2',
                categoryName: 'Creative &\nDesign',
              ),
        ),
      ),
      () => Navigator.push(
        context,
        MaterialPageRoute(
          builder:
              (_) => CategoryScreen(
                categoryId: '3',
                categoryName: 'Productivity\n& Tools',
              ),
        ),
      ),
      () => Navigator.push(
        context,
        MaterialPageRoute(
          builder:
              (_) => CategoryScreen(
                categoryId: '4',
                categoryName: 'Career &\nCommunication',
              ),
        ),
      ),
    ];

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.only(top: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(left: 12),
            child: Text(
              'Category',
              style: TextStyle(fontSize: 14, color: Colors.black),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 138,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              children: [
                _buildCategoryItem(
                  'assets/images/mainpage_pictures/pandg.png',
                  'Programming &\nDevelopment',
                  categoryActions[0],
                ),
                const SizedBox(width: 8),
                _buildCategoryItem(
                  'assets/images/mainpage_pictures/candd.png',
                  'Creative &\nDesign',
                  categoryActions[1],
                ),
                const SizedBox(width: 8),
                _buildCategoryItem(
                  'assets/images/mainpage_pictures/pandt.png',
                  'Productivity\n& Tools',
                  categoryActions[2],
                ),
                const SizedBox(width: 8),
                _buildCategoryItem(
                  'assets/images/mainpage_pictures/candc.png',
                  'Career &\nCommunication',
                  categoryActions[3],
                ),
              ],
            ),
          ),
          const Divider(thickness: 1.5, height: 20),
          const Padding(
            padding: EdgeInsets.only(left: 12),
            child: Text(
              'Featured Tutors for Every Category',
              style: TextStyle(fontSize: 14, color: Colors.black),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            // Increased height slightly to prevent bottom overflow on smaller screens
            height: 150,
            child: FutureBuilder<List<Map<String, dynamic>>>(
              future: _futureTutors,
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting)
                  return const Center(child: CircularProgressIndicator());
                final tutors = snap.data ?? [];
                return ClipRect(
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    itemCount: tutors.length,
                    itemBuilder: (context, index) {
                      final tutor = tutors[index];
                      return _buildTutorCard(
                        (tutor['id'] ?? '').toString(),
                        tutor['name'] ?? 'Unknown',
                        tutor['category'] ?? 'General',
                        tutor['image'] ??
                            'assets/images/mainpage_pictures/profile_pic.png',
                        tutor['border'] ?? '',
                        tutor['borderIsNetwork'] == true,
                        tutor['badge'] ?? '',
                        tutor['badgeIsNetwork'] == true,
                        tutor['onTap'] ?? () {},
                        tutor['isNetwork'] == true,
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryItem(
    String imagePath,
    String title,
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          RemoteAsset(
            imagePath,
            width: 100,
            height: 100,
            fit: BoxFit.cover,
            backendBase: dotenv.env['API_BASE_URL'] ?? 'http://localhost:3000',
          ),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget _buildTutorCard(
    String id,
    String name,
    String category,
    String imagePath,
    String borderPath,
    bool borderIsNetwork,
    String badgePath,
    bool badgeIsNetwork,
    VoidCallback onTap,
    bool isNetwork,
  ) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: SizedBox(
        width: 120,
        child: InkWell(
          onTap: onTap,
          child: Column(
            mainAxisSize: MainAxisSize.max,
            children: [
              SizedBox(
                width: 100,
                height: 100,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Draw the profile image first so it sits behind the decorative border
                    // If this tile corresponds to the logged-in user, prefer the
                    // globally-notified profile pic so updates appear instantly.
                    FutureBuilder<String?>(
                      future: SharedPreferences.getInstance().then(
                        (p) => p.getString('user_id'),
                      ),
                      builder: (ctx, sp) {
                        final currentUserId = sp.data?.toString() ?? '';
                        final tileId = id;
                        final isCurrent =
                            currentUserId.isNotEmpty &&
                            tileId.isNotEmpty &&
                            currentUserId == tileId;
                        final imageWidget = ClipRRect(
                          borderRadius: BorderRadius.circular(42),
                          child: SizedBox(
                            width: 84,
                            height: 84,
                            child: RemoteAsset(
                              imagePath,
                              backendBase:
                                  dotenv.env['API_BASE_URL'] ??
                                  'http://localhost:3000',
                              width: 84,
                              height: 84,
                              fit: BoxFit.cover,
                            ),
                          ),
                        );

                        if (!isCurrent) return imageWidget;

                        // current user: listen to ProfileNotifier for instant updates
                        return ValueListenableBuilder<String?>(
                          valueListenable: ProfileNotifier.profilePic,
                          builder: (c, pic, _) {
                            final effective =
                                (pic != null && pic.isNotEmpty)
                                    ? pic
                                    : imagePath;
                            return ClipRRect(
                              borderRadius: BorderRadius.circular(42),
                              child: SizedBox(
                                width: 84,
                                height: 84,
                                child: RemoteAsset(
                                  effective,
                                  backendBase:
                                      dotenv.env['API_BASE_URL'] ??
                                      'http://localhost:3000',
                                  width: 84,
                                  height: 84,
                                  fit: BoxFit.cover,
                                ),
                              ),
                            );
                          },
                        );
                      },
                    ),

                    // Decorative border drawn on top so it frames the profile picture
                    if (borderPath.isNotEmpty)
                      ClipOval(
                        child: SizedBox(
                          width: 100,
                          height: 100,
                          child: RemoteAsset(
                            borderPath,
                            backendBase:
                                dotenv.env['API_BASE_URL'] ??
                                'http://localhost:3000',
                            width: 100,
                            height: 100,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),

                    if (badgePath.isNotEmpty)
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: SizedBox(
                          width: 24,
                          height: 24,
                          child: RemoteAsset(
                            badgePath,
                            backendBase:
                                dotenv.env['API_BASE_URL'] ??
                                'http://localhost:3000',
                            width: 24,
                            height: 24,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Flexible(
                child: Text(
                  category,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
              Flexible(
                child: Text(
                  name,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 10, color: Colors.grey),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
