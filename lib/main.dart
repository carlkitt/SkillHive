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
// ...existing imports...
import 'screens/home/main_screen.dart';
import 'screens/cart/hivecart_screen.dart';
import 'screens/messenger/_messenger_screen.dart';
import 'screens/register/register_screen.dart';
import 'screens/tutor_profile_screen.dart';
import 'api/fetch_tutor_and_feedback.dart';
import 'models/tutor.dart';

import 'screens/payment/payment_screen.dart';
import 'screens/shop/user_inventory_screen.dart';

import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:provider/provider.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'providers/cart_provider.dart';
import 'providers/notification_count_provider.dart';
import 'package:skillhive/utils/profile_notifier.dart';

Future<String?> getInitialRoute() async {
  final prefs = await SharedPreferences.getInstance();
  final token = prefs.getString('jwt_token');
  return token != null ? '/main' : '/login';
}

void main() {
  // Run the app inside a guarded zone and perform binding initialization
  // inside that zone to avoid Flutter's "Zone mismatch" assertion.
  runZonedGuarded(
    () async {
      // Ensure binding is initialized in the same zone as runApp
      WidgetsFlutterBinding.ensureInitialized();

      // Load dotenv safely (do not fail startup if .env missing)
      try {
        await dotenv.load(fileName: ".env");
        print("Loaded .env file successfully.");
      } catch (e) {
        print("dotenv load error: $e");
      }

      // Make Flutter errors visible and render a friendly error widget instead of a black screen
      FlutterError.onError = (details) {
        FlutterError.dumpErrorToConsole(details);
        print('FLUTTER ERROR: ' + details.exceptionAsString());
        if (details.stack != null) print(details.stack);
      };

      ErrorWidget.builder = (FlutterErrorDetails details) {
        return Material(
          color: Colors.white,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Text(
                'Unexpected UI error:\n${details.exception}',
                style: const TextStyle(color: Colors.red),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        );
      };

      // Resolve the initial route after binding is ready
      final initialRoute = await getInitialRoute() ?? '/login';

      // Initialize ProfileNotifier with saved profile picture so widgets display it on cold start
      try {
        final prefs = await SharedPreferences.getInstance();
        final pic = prefs.getString('profile_pic_url');
        ProfileNotifier.notify(pic);
      } catch (e) {
        print('[main] profile notifier init error: $e');
      }

      // init hive
      try {
        await Hive.initFlutter();
      } catch (e) {
        print('Hive init error: $e');
      }

      runApp(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => CartProvider()),
            ChangeNotifierProvider(create: (_) => NotificationCountProvider()),
          ],
          child: SkillHiveApp(initialRoute: initialRoute),
        ),
      );
    },
    (error, stack) {
      print('UNCAUGHT ZONE ERROR: $error');
      print(stack);
    },
  );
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
              // Defensive: If sessionId is a list, use the first item
              final safeSessionId =
                  sessionId is List && sessionId.isNotEmpty
                      ? sessionId[0].toString()
                      : sessionId.toString();
              return TutorSessionScreen(sessionId: safeSessionId);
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
        // Preview route for the new Tutor profile screen
        '/tutor_profile_preview': (context) {
          // Show a preview that fetches a real tutor from the backend when possible.
          final previewId = dotenv.env['PREVIEW_TUTOR_ID'] ?? '1';
          return FutureBuilder<List<Tutor>>(
            future: fetchTutorInfo(previewId),
            builder: (ctx, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                );
              }
              if (snap.hasData && snap.data!.isNotEmpty) {
                return TutorProfileScreen(tutor: snap.data!.first);
              }
              // Fallback to a small local sample if API call fails
              return TutorProfileScreen(
                tutor: Tutor(
                  id: previewId,
                  profileUrl: '',
                  status: 'Top',
                  fullname: 'Carl Ariel Igong-igong',
                  course: 'Java Fundamentals',
                  totalRating: 4.8,
                  totalSessions: 12,
                  chatResponse: '0',
                  availableDays: ['Mon', 'Wed', 'Fri'],
                ),
              );
            },
          );
        },
      },
    );
  }
}
