import 'package:flutter/material.dart';
import 'login.dart';
import 'screens/shop/shop_screen.dart'; // Import the ShopScreen
import 'screens/profile/profile_screen.dart'; // Import ProfileScreen
import 'screens/tutor/tutor_session.dart'; // adjust path as needed
import 'models/session_info.dart';
import 'models/feedback.dart';
import 'models/tutor.dart';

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
              sessionInfo: SessionInfo(
                price: '₱100',
                title: 'Graphic Design (Canva, Photoshop)',
                successfulSessions: 8,
                rating: 4.3,
                ratingCount: 10,
              ),
              feedbacks: [
                FeedbackModel(
                  profileUrl: '',
                  name: 'Angelo',
                  helpfulCount: 16,
                  rating: 5,
                  comment: 'Great tutor! Very helpful and knowledgeable.',
                ),
                FeedbackModel(
                  profileUrl: '',
                  name: 'Jong',
                  helpfulCount: 12,
                  rating: 4,
                  comment: 'Explains concepts clearly. Would recommend!',
                ),
              ],
              tutor: Tutor(
                profileUrl: '',
                status: 'IN SESSION',
                fullname: 'Jenna Tangogo',
                course: 'BS Information Technology, 3rd Year',
                totalRating: 4.4,
                totalSessions: 8,
                chatResponse: '80%',
              ),
            ),
      },
    );
  }
}
