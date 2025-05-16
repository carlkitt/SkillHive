import 'package:flutter/material.dart';
import 'login.dart';
import 'screens/shop/shop_screen.dart'; // Import the ShopScreen
import 'screens/profile/profile_screen.dart'; // Import ProfileScreen
import 'screens/tutor/tutor_session.dart'; // adjust path as needed
import 'screens/notification/notification_screen.dart'; // Add this import
import 'screens/leaderboard/leaderboard_screen.dart'; // Add this import
import 'models/session_info.dart';
import 'models/feedback.dart';
import 'models/tutor.dart';
import 'data/mock_data.dart';
import 'screens/home/main_screen.dart'; // Import MainScreen
import 'screens/cart/hivecart_screen.dart'; // Import HiveCartScreen
import 'package:skillhive/data/learner_profile.dart'; // <-- Add this import

void main() {
  runApp(SkillHiveApp());
}

class SkillHiveApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SkillHive',
      theme: ThemeData(
        bottomNavigationBarTheme: const BottomNavigationBarThemeData(
          selectedItemColor: Colors.grey,
          unselectedItemColor: Colors.grey,
          showSelectedLabels: true,
          showUnselectedLabels: false,
        ),
      ),
      home: LoginScreen(),
      debugShowCheckedModeBanner: false,
      routes: {
        '/shop': (context) => ShopScreen(),
        '/profile': (context) => ProfileScreen(),
        '/tutor_session':
            (context) => TutorSessionScreen(
              sessionInfo: mockSessionInfo,
              feedbacks: mockFeedbacks,
              tutor: mockTutor,
            ),
        '/notifications': (context) => const NotificationScreen(),
        '/leaderboard': (context) => const LeaderboardScreen(),
        '/main': (context) => const MainScreen(), // Add this if not present
        '/hivecart': (context) => HiveCartScreen(),
        // '/stats': ... <-- REMOVE any '/stats' route
      },
    );
  }
}
