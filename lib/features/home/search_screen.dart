import 'package:flutter/material.dart';
import '/widgets/common/app_header.dart';
import '/widgets/common/app_bottom_nav.dart';
import '/widgets/home/search_results.dart';
import '/widgets/home/search_suggestions.dart';
import 'package:skillhive/data/search_mock_data.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'dart:io';

class SearchScreen extends StatefulWidget {
  const SearchScreen({Key? key}) : super(key: key);

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  int _currentIndex = 0;
  final TextEditingController _searchController = TextEditingController();
  List<Map<String, dynamic>> _searchResults = [];
  List<Map<String, dynamic>> _allSessions = [];
  List<String> _suggestions = [];

  @override
  void initState() {
    super.initState();
    _loadSessions();
    _searchController.addListener(() {
      _onSearchChanged(_searchController.text);
    });
  }

  Future<void> _loadSessions() async {
    try {
      final apiEnv = dotenv.env['API_BASE_URL'] ?? '';
      String base;
      if (apiEnv.isNotEmpty) {
        base = apiEnv;
      } else {
        // Running on Android emulator, localhost refers to device; use 10.0.2.2
        if (Platform.isAndroid) {
          base = 'http://10.0.2.2:3000';
        } else {
          base = 'http://localhost:3000';
        }
      }
      final uri = Uri.parse('$base/api/sessions');
      final resp = await http.get(uri).timeout(const Duration(seconds: 8));
      if (resp.statusCode == 200) {
        final List<dynamic> data = jsonDecode(resp.body) as List<dynamic>;
        final List<Map<String, dynamic>> mapped =
            data.map((item) {
              final title = (item['title'] ?? '').toString();
              final priceRaw = item['price'] ?? item['cost'] ?? '';
              final price =
                  priceRaw.toString().isNotEmpty
                      ? '₱${priceRaw.toString()}'
                      : '';
              final tutorName =
                  (item['tutor_full_name'] ??
                          item['tutor_name'] ??
                          item['tutor'] ??
                          '')
                      .toString();
              final tutorImage =
                  (item['tutor_profile_url'] ??
                          item['tutor_profile'] ??
                          item['tutorImage'] ??
                          '')
                      .toString();
              return {
                'sessionId':
                    (item['id'] ?? item['session_id'] ?? '').toString(),
                'title': title,
                'price': price,
                'tutor': tutorName,
                'tutorImage': tutorImage,
                'image': 'assets/images/mainpage_pictures/place_holder.png',
              };
            }).toList();

        setState(() {
          _allSessions = mapped;
          _searchResults = List.of(_allSessions);
        });
      } else {
        // fall back to mock data
        setState(() {
          _allSessions = List<Map<String, dynamic>>.from(
            allSearchResults.map(
              (m) => {'title': m['title'], 'image': m['image']},
            ),
          );
          _searchResults = List.of(_allSessions);
        });
      }
    } catch (e) {
      // ignore and keep mock data
      setState(() {
        _allSessions = List<Map<String, dynamic>>.from(
          allSearchResults.map(
            (m) => {'title': m['title'], 'image': m['image']},
          ),
        );
        _searchResults = List.of(_allSessions);
      });
    }
  }

  void _onSearchChanged(String query) {
    setState(() {
      if (query.isEmpty) {
        _searchResults = List.of(_allSessions);
        _suggestions = [];
      } else {
        final q = query.toLowerCase();
        _searchResults =
            _allSessions.where((result) {
              final title = (result['title'] ?? '').toString().toLowerCase();
              return title.contains(q);
            }).toList();

        // simple suggestions by matching session titles that start with the query
        _suggestions =
            _allSessions
                .map((s) => (s['title'] ?? '').toString())
                .where((t) => t.toLowerCase().contains(q))
                .take(5)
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
      bottomNavigationBar: AppBottomNav(
        currentIndex: _currentIndex,
        onTap: _onBottomNavTapped,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Center(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppHeader(
                    searchController: _searchController,
                    isSearchScreen: true,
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
