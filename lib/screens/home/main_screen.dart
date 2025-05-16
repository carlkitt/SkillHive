import 'package:flutter/material.dart';
import '/widgets/common/app_header.dart';
import '/widgets/home/category_section.dart';
import '/widgets/home/skills_section.dart';
import '/screens/home/search_screen.dart'; // Import the SearchScreen
import '/screens/shop/shop_screen.dart';
import '/widgets/common/app_bottom_nav.dart';
import '/screens/profile/profile_screen.dart'; // Import AppBottomNav
import 'package:skillhive/data/learner_profile.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({Key? key}) : super(key: key);

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[300],

      bottomNavigationBar: AppBottomNav(
        currentIndex: 0, // Set the active tab to Home
        onTap: (index) {
          if (index == 0) {
            //Do nothing, already on Home
          } else if (index == 1) {
            // Navigate to Notifications
          } else if (index == 2) {
            // Navigate to Stats
          } else if (index == 3) {
            Navigator.pushReplacementNamed(
              context,
              '/profile',
            ); // Navigate to ProfileScreen
          }
        },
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
