import 'package:flutter/material.dart';
import '/widgets/common/app_header.dart';
import '/widgets/common/app_bottom_nav.dart';
import '/widgets/home/category_section.dart';
import '/widgets/home/skills_section.dart';
import '/screens/home/search_screen.dart'; // Import the SearchScreen
import '/screens/shop/shop_screen.dart'; // Import the ShopScreen

class MainScreen extends StatefulWidget {
  const MainScreen({Key? key}) : super(key: key);

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;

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
                    onSearchTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const SearchScreen(),
                        ),
                      );
                    },
                  ), // ✅ Reusable header with search navigation
                  const CategorySection(),
                  const SkillsSection(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
