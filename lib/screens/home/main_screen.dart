import 'package:flutter/material.dart';
import '/widgets/common/app_header.dart';
import '/widgets/home/category_section.dart';
import '/widgets/home/skills_section.dart';
import '/screens/home/search_screen.dart'; // Import the SearchScreen
import '/screens/shop/shop_screen.dart';
import '/widgets/common/app_bottom_nav.dart';
import '/screens/profile/profile_screen.dart'; // Import AppBottomNav
import 'package:skillhive/data/learner_profile.dart';
import 'package:skillhive/screens/leaderboard/leaderboard_screen.dart'; // Import LeaderboardScreen
import '/screens/category/category_screen.dart'; // Add this import
import 'package:skillhive/widgets/floating_mission.dart'; // <-- Add this import
import 'package:skillhive/data/mock_missions.dart'; // <-- Add this import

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
          // Navigation handled by AppBottomNav
        },
      ),

      body: Stack(
        children: [
          SafeArea(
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
                        // If AppHeader has a showCartIcon or similar parameter, set it to false:
                        // showCartIcon: false,
                      ), // ✅ Reusable header with search navigation
                      CategorySection(
                        onCategoryTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => CategoryScreen(),
                            ),
                          );
                        },
                      ),
                      const SkillsSection(),
                    ],
                  ),
                ),
              ),
            ),
          ),
          // Add the floating mission widget
          FloatingMission(
            dailyMissions: mockDailyMissions,
            weeklyMissions: mockWeeklyMissions,
          ),
        ],
      ),
    );
  }
}
