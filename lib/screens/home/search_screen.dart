import 'package:flutter/material.dart';
import '/widgets/common/app_header.dart';
import '/widgets/common/app_bottom_nav.dart';
import '/widgets/home/search_results.dart';
import '/widgets/home/search_suggestions.dart';
import 'package:skillhive/data/search_mock_data.dart'; // <-- Add this import
import 'package:skillhive/screens/cart/hivecart_screen.dart'; // <-- Add this import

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

  @override
  void initState() {
    super.initState();
    _searchResults = allSearchResults; // <-- Use imported mock data
    _searchController.addListener(() {
      _onSearchChanged(_searchController.text);
    });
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
                    onCartTap: () {
                      Navigator.pushNamed(context, '/hivecart');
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
