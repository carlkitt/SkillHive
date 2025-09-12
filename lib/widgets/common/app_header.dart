import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:skillhive/data/learner_profile.dart'; // <-- Add this import
import 'package:skillhive/widgets/remote_asset.dart';
import 'package:skillhive/utils/profile_notifier.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class AppHeader extends StatelessWidget {
  final TextEditingController? searchController;
  final bool isSearchScreen;
  final VoidCallback? onCartTap;
  final VoidCallback? onSearchTap;
  final VoidCallback? onSearchSubmitted;
  final String? profileUrl;
  final String? borderUrl;
  final String? badgeUrl;

  const AppHeader({
    Key? key,
    this.searchController,
    this.isSearchScreen = false,
    this.onCartTap,
    this.onSearchTap,
    this.onSearchSubmitted,
    this.profileUrl,
    this.borderUrl,
    this.badgeUrl,
  }) : super(key: key);

  // Image loading is handled by RemoteAsset; helpers removed.

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.yellow[400],
        border: Border.all(color: Colors.grey[800]!),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Profile Picture with Border and Badge (profile behind border; listens to ProfileNotifier)
          Stack(
            alignment: Alignment.center,
            children: [
              // Profile picture drawn first so it sits behind the decorative border
              ClipOval(
                child: ValueListenableBuilder<String?>(
                  valueListenable: ProfileNotifier.profilePic,
                  builder: (ctx, pic, _) {
                    final effective =
                        (pic != null && pic.isNotEmpty)
                            ? pic
                            : (profileUrl != null && profileUrl!.isNotEmpty
                                ? profileUrl!
                                : learnerProfilePicture);
                    return RemoteAsset(
                      effective,
                      width: 48,
                      height: 48,
                      fit: BoxFit.cover,
                      backendBase:
                          dotenv.env['API_BASE_URL'] ?? 'http://localhost:3000',
                    );
                  },
                ),
              ),

              // Decorative border drawn on top (prefer notifier value, then inventory)
              ValueListenableBuilder<String?>(
                valueListenable: ProfileNotifier.profileBorder,
                builder: (ctx, notifiedBorder, _) {
                  // Decide border using async logic: tutor role overrides everything.
                  return FutureBuilder<String?>(
                    future: _resolveBorder(notifiedBorder),
                    builder: (ctx, snap) {
                      if (snap.connectionState == ConnectionState.waiting) {
                        final initial = (borderUrl != null && borderUrl!.isNotEmpty)
                            ? borderUrl!
                            : learnerProfileBorder;
                        return ClipOval(
                          child: RemoteAsset(
                            initial,
                            width: 74,
                            height: 74,
                            fit: BoxFit.cover,
                            backendBase: dotenv.env['API_BASE_URL'] ??
                                'http://localhost:3000',
                          ),
                        );
                      }

                      final resolved = snap.data;
                      if (resolved != null && resolved.isNotEmpty) {
                        return ClipOval(
                          child: RemoteAsset(
                            resolved,
                            width: 74,
                            height: 74,
                            fit: BoxFit.cover,
                            backendBase: dotenv.env['API_BASE_URL'] ??
                                'http://localhost:3000',
                          ),
                        );
                      }

                      final fallback = (borderUrl != null && borderUrl!.isNotEmpty)
                          ? borderUrl!
                          : learnerProfileBorder;
                      return ClipOval(
                        child: RemoteAsset(
                          fallback,
                          width: 74,
                          height: 74,
                          fit: BoxFit.cover,
                          backendBase: dotenv.env['API_BASE_URL'] ??
                              'http://localhost:3000',
                        ),
                      );
                    },
                  );
                },
              ),

              // Badge remains on the top-right of the framed avatar
              Positioned(
                top: 6,
                right: 6,
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: RemoteAsset(
                    (badgeUrl != null && badgeUrl!.isNotEmpty)
                        ? badgeUrl!
                        : learnerBadge,
                    width: 24,
                    height: 24,
                    fit: BoxFit.cover,
                    backendBase:
                        dotenv.env['API_BASE_URL'] ?? 'http://localhost:3000',
                  ),
                ),
              ),
            ],
          ),

          // Search Bar
          Expanded(
            child:
                isSearchScreen
                    ? _buildWritableSearchBar() // Writable search bar for SearchScreen
                    : _buildTappableSearchBar(), // Tappable search bar for other screens
          ),
        ],
      ),
    );
  }

  Widget _buildTappableSearchBar() {
    return GestureDetector(
      onTap: onSearchTap, // Trigger the callback when tapped
      child: Container(
        margin: const EdgeInsets.only(left: 16),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(30),
          boxShadow: [
            BoxShadow(
              color: Colors.black12,
              blurRadius: 4,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: const [
            Icon(Icons.search, color: Colors.grey),
            SizedBox(width: 10),
            Expanded(
              child: Text('Search...', style: TextStyle(color: Colors.grey)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWritableSearchBar() {
    return Container(
      margin: const EdgeInsets.only(left: 16),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2)),
        ],
      ),
      child: Row(
        children: [
          const Icon(Icons.search, color: Colors.grey),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: searchController,
              decoration: const InputDecoration(
                hintText: 'Search...',
                border: InputBorder.none,
              ),
              onSubmitted: (_) {
                if (onSearchSubmitted != null) {
                  onSearchSubmitted!();
                }
              },
            ),
          ),
        ],
      ),
    );
  }

  // Fetch active border from inventory for current user (on_use == 1)
  Future<String?> _fetchActiveBorder() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('user_id');
      if (userId == null || userId.isEmpty) return null;
      final resp = await http.get(
        Uri.parse('${dotenv.env['API_BASE_URL']}/api/inventory/$userId'),
      );
      if (resp.statusCode != 200) return null;
      final invData = jsonDecode(resp.body) as Map<String, dynamic>?;
      final borders = invData?['borders'] as List? ?? [];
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
    } catch (_) {}
    return null;
  }

  // Determine the appropriate border value, preferring tutor role, then notifier, then inventory
  Future<String?> _resolveBorder(String? notifiedBorder) async {
    try {
      // If the current user is a tutor, force the tutor border asset
      final isTutor = await _isCurrentUserTutor();
      if (isTutor) {
        // Use the project asset for tutor border
        const tutorAsset = 'assets/images/profile_icons/tutor_border.png';
        final norm = _normalizeImage(tutorAsset);
        final val = norm['value']?.toString() ?? tutorAsset;
        if (val.isNotEmpty) return val;
      }

      // If notifier provided a border, prefer it
      if (notifiedBorder != null && notifiedBorder.isNotEmpty) {
        final norm = _normalizeImage(notifiedBorder);
        final val = norm['value']?.toString() ?? notifiedBorder;
        if (val.isNotEmpty) return val;
      }

      // Fallback to active border from inventory
      final inv = await _fetchActiveBorder();
      if (inv != null && inv.isNotEmpty) return inv;
    } catch (_) {}
    return null;
  }

  // Helper to determine if the current logged-in user has role 'tutor'
  Future<bool> _isCurrentUserTutor() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final candidates = <String?>[
        prefs.getString('role'),
        prefs.getString('user_role'),
        prefs.getString('account_type'),
        prefs.getString('user_type'),
      ];
      for (final c in candidates) {
        if (c != null && c.isNotEmpty) {
          final lower = c.toLowerCase();
          if (lower.contains('tutor')) return true;
        }
      }
    } catch (_) {}
    return false;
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
}
