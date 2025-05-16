import 'package:flutter/material.dart';
import 'login.dart';
import 'screens/shop/shop_screen.dart'; // Import the ShopScreen
import 'screens/profile/profile_screen.dart'; // Import ProfileScreen
import 'screens/tutor/tutor_session.dart'; // adjust path as needed
import 'models/session_info.dart';
import 'models/feedback.dart';
import 'models/tutor.dart';
import 'data/mock_data.dart'; // Import mock data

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
        '/shop': (context) => ShopScreen(), // Define the '/shop' route
        '/profile': (context) => ProfileScreen(), // Define the '/profile' route
        '/tutor_session':
            (context) => TutorSessionScreen(
              sessionInfo: mockSessionInfo,
              feedbacks: mockFeedbacks,
              tutor: mockTutor,
            ),
      },
    );
  }
}
