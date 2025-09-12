import 'package:flutter/material.dart';
import '/widgets/common/app_header.dart';
import '/widgets/common/app_bottom_nav.dart';
import '/widgets/home/search_results.dart';
import '/widgets/home/search_suggestions.dart';
import 'package:skillhive/data/search_mock_data.dart'; // <-- Add this import
import 'package:skillhive/data/learner_profile.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:provider/provider.dart';
import 'package:skillhive/providers/notification_count_provider.dart';
import 'package:skillhive/utils/profile_notifier.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({Key? key}) : super(key: key);

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  int _currentIndex = 0;
  final TextEditingController _searchController = TextEditingController();
  List<Map<String, String>> _searchResults = [];
  List<String> _suggestions = [];
  late Future<Map<String, String>> _headerUrlsFuture;
  late Future<String?> _borderFuture;

  @override
  void initState() {
    super.initState();
    _searchResults = allSearchResults; // <-- Use imported mock data
    _searchController.addListener(() {
      _onSearchChanged(_searchController.text);
    });
    _headerUrlsFuture = _loadHeaderImages();
    _borderFuture = _loadBorderForUser();
  }

  // Normalize image value to a full URL or asset path (consistent with profile_screen)
  String _normalizeImageValue(dynamic raw) {
    if (raw == null) return '';
    final s = raw.toString();
    if (s.isEmpty || s == 'NULL') return '';
    if (s.startsWith('http://') || s.startsWith('https://')) return s;
    final base = dotenv.env['API_BASE_URL'] ?? '';
    final assetIndex = s.indexOf('assets/');
    if (assetIndex != -1) {
      final assetPath = s.substring(assetIndex);
      final sep = base.endsWith('/') ? '' : '/';
      if (base.isNotEmpty) return '$base$sep$assetPath';
      return assetPath;
    }
    if (s.startsWith('/')) {
      final trimmed =
          base.endsWith('/') ? base.substring(0, base.length - 1) : base;
      if (trimmed.isEmpty) return s.replaceFirst(RegExp(r'^/+'), '');
      return '$trimmed$s';
    }
    if (s.contains('uploads') ||
        s.endsWith('.png') ||
        s.endsWith('.jpg') ||
        s.endsWith('.jpeg')) {
      final sep = base.endsWith('/') ? '' : '/';
      if (base.isEmpty) return s;
      return '$base$sep$s';
    }
    return '';
  }

  Future<Map<String, String>> _loadHeaderImages() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('user_id');
    if (userId == null || userId.isEmpty) return {};

    String profileUrl = '';
    String badgeUrl = '';

    try {
      final resp = await http.get(
        Uri.parse('${dotenv.env['API_BASE_URL']}/api/user/$userId'),
      );
      if (resp.statusCode == 200) {
        final decoded = jsonDecode(resp.body);
        final user =
            (decoded is Map && decoded.containsKey('user'))
                ? decoded['user']
                : decoded;
        profileUrl = _normalizeImageValue(
          user['profile_pic_url'] ?? user['profile_pic'] ?? '',
        );
        badgeUrl = _normalizeImageValue(
          user['badge_url'] ?? user['badge'] ?? '',
        );
      }
    } catch (_) {
      // ignore and fall back to inventory or asset
    }

    return {'profileUrl': profileUrl, 'badgeUrl': badgeUrl};
  }

  Future<String?> _loadBorderForUser() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('user_id');
    if (userId == null || userId.isEmpty) return null;
    try {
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
            final val = _normalizeImageValue(img);
            if (val.isNotEmpty) return val;
          }
        } catch (_) {
          continue;
        }
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  void _onSearchChanged(String query) {
    setState(() {
      if (query.isEmpty) {
        _searchResults = allSearchResults; // <-- Use imported mock data
        _suggestions = [];
      } else {
        _searchResults =
            allSearchResults
                .where(
                  (result) => result['title']!.toLowerCase().contains(
                    query.toLowerCase(),
                  ),
                )
                .toList();

        _suggestions =
            allSearchSuggestions
                .where(
                  (suggestion) =>
                      suggestion.toLowerCase().contains(query.toLowerCase()),
                )
                .toList();
      }
    });
  }

  void _onBottomNavTapped(int index) {
    setState(() {
      _currentIndex = index;
    });

    print('Tapped on nav item: $index');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[300],

      // ✅ Reusable bottom navigation with unread badge
      bottomNavigationBar: Consumer<NotificationCountProvider>(
        builder:
            (ctx, notifier, _) => AppBottomNav(
              currentIndex: _currentIndex,
              onTap: _onBottomNavTapped,
              unreadNotifications: notifier.count,
            ),
      ),

      body: SafeArea(
        child: SingleChildScrollView(
          child: Center(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FutureBuilder<Map<String, String>>(
                    future: _headerUrlsFuture,
                    builder: (context, snap) {
                      final urls = snap.data ?? {};
                      return ValueListenableBuilder<String?>(
                        valueListenable: ProfileNotifier.profilePic,
                        builder: (ctx, pic, _) {
                          final effectiveProfile =
                              (pic != null && pic.isNotEmpty)
                                  ? pic
                                  : (urls['profileUrl']?.isNotEmpty == true
                                      ? urls['profileUrl']
                                      : learnerProfilePicture);

                          return FutureBuilder<String?>(
                            future: _borderFuture,
                            builder: (context, borderSnap) {
                              String borderToUse = learnerProfileBorder;
                              if (borderSnap.connectionState ==
                                  ConnectionState.waiting) {
                                borderToUse =
                                    urls['borderUrl']?.isNotEmpty == true
                                        ? urls['borderUrl']!
                                        : learnerProfileBorder;
                              } else if (borderSnap.hasData &&
                                  borderSnap.data!.isNotEmpty) {
                                borderToUse = borderSnap.data!;
                              } else {
                                borderToUse =
                                    urls['borderUrl']?.isNotEmpty == true
                                        ? urls['borderUrl']!
                                        : learnerProfileBorder;
                              }

                              return AppHeader(
                                searchController: _searchController,
                                isSearchScreen: true, // Writable search bar
                                onCartTap: () {
                                  Navigator.pushNamed(context, '/hivecart');
                                },
                                profileUrl: effectiveProfile,
                                borderUrl: borderToUse,
                                badgeUrl:
                                    urls['badgeUrl']?.isNotEmpty == true
                                        ? urls['badgeUrl']
                                        : learnerBadge,
                              );
                            },
                          );
                        },
                      );
                    },
                  ),
                  SearchSuggestions(
                    suggestions: _suggestions,
                    onSuggestionTap: (suggestion) {
                      _searchController.text = suggestion;
                      _onSearchChanged(suggestion);
                    },
                  ),
                  const Padding(
                    padding: EdgeInsets.all(16.0),
                    child: Text(
                      'Search Results',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  SearchResults(searchResults: _searchResults),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
