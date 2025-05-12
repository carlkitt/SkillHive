import 'package:flutter/material.dart';
import '/widgets/common/app_header.dart';
import '/widgets/common/app_bottom_nav.dart';
import '/widgets/home/search_results.dart';
import '/widgets/home/search_suggestions.dart';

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
  final List<Map<String, String>> _allResults = [
    {
      'title': 'Java Fundamentals',
      'image': 'assets/images/mainpage_pictures/place_holder.png',
    },
    {
      'title': 'Array - Java Language',
      'image': 'assets/images/mainpage_pictures/place_holder.png',
    },
    {
      'title': 'Flutter Development',
      'image': 'assets/images/mainpage_pictures/place_holder.png',
    },
    {
      'title': 'Python Basics',
      'image': 'assets/images/mainpage_pictures/place_holder.png',
    },
  ];

  final List<String> _allSuggestions = [
    'Java Basics',
    'Java Fundamentals',
    'Flutter Development',
    'Python Basics',
    'Array - Java Language',
  ];

  @override
  void initState() {
    super.initState();
    _searchResults = _allResults; // Initially show all results
    _searchController.addListener(() {
      _onSearchChanged(_searchController.text);
    });
  }

  void _onSearchChanged(String query) {
    setState(() {
      if (query.isEmpty) {
        _searchResults = _allResults;
        _suggestions = [];
      } else {
        _searchResults =
            _allResults
                .where(
                  (result) => result['title']!.toLowerCase().contains(
                    query.toLowerCase(),
                  ),
                )
                .toList();

        _suggestions =
            _allSuggestions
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

      // ✅ Reusable bottom navigation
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
                    isSearchScreen: true, // Writable search bar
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
