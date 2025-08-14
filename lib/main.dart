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

import 'screens/payment/payment_screen.dart';
import 'screens/shop/user_inventory_screen.dart';

import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';
import 'package:flutter_dotenv/flutter_dotenv.dart';

Future<String?> getInitialRoute() async {
  final prefs = await SharedPreferences.getInstance();
  final token = prefs.getString('jwt_token');
  return token != null ? '/main' : '/login';
}

void main() async {
  print("Loading .env file...");
  await dotenv.load(fileName: ".env");
  print("Loaded .env file successfully.");
  WidgetsFlutterBinding.ensureInitialized();
  final initialRoute = await getInitialRoute() ?? '/login';
  runApp(SkillHiveApp(initialRoute: initialRoute));
}

class SkillHiveApp extends StatelessWidget {
  final String initialRoute;
  const SkillHiveApp({Key? key, required this.initialRoute}) : super(key: key);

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
      initialRoute: initialRoute,
      debugShowCheckedModeBanner: false,
      routes: {
        '/login': (context) => LoginScreen(),
        '/shop': (context) => ShopScreen(),
        '/main': (context) => MainScreen(),
        '/profile': (context) => ProfileScreen(),
        '/tutor_session': (context) {
          // Retrieve sessionId from shared preferences or pass via arguments
          return FutureBuilder<String?>(
            future: SharedPreferences.getInstance().then(
              (prefs) => prefs.getString('current_session_id'),
            ),
            builder: (context, snapshot) {
              final sessionId = snapshot.data ?? '';
              return TutorSessionScreen(sessionId: sessionId);
            },
          );
        },
        '/notifications': (context) => const NotificationScreen(),
        '/leaderboard': (context) => const LeaderboardScreen(),
        '/hivecart': (context) => HiveCartScreen(),
        '/messenger': (context) => const MessengerScreen(),
        '/register': (context) => const RegisterScreen(),
        '/payment': (context) => PaymentScreen(), // <-- Add this route
        '/user_inventory': (context) => const UserInventoryScreen(),
      },
    );
  }
}
