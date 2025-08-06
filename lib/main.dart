import 'package:flutter/material.dart';
import 'login.dart';
import 'screens/shop/shop_screen.dart';
import 'screens/profile/profile_screen.dart';
import 'screens/tutor/tutor_session.dart';
import 'screens/notification/notification_screen.dart';
import 'screens/leaderboard/leaderboard_screen.dart';
//import 'models/session_info.dart';
//import 'models/feedback.dart';
//import 'models/tutor.dart';
import 'data/mock_data.dart';
import 'screens/home/main_screen.dart';
import 'screens/cart/hivecart_screen.dart';
import 'screens/messenger/_messenger_screen.dart';
import 'screens/register/register_screen.dart';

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
        '/login': (context) => LoginScreen(),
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
        '/main': (context) => const MainScreen(),
        '/hivecart': (context) => HiveCartScreen(),
        '/messenger': (context) => const MessengerScreen(),
        '/register': (context) => const RegisterScreen(),
      },
    );
  }
}
