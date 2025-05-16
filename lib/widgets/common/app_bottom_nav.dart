import 'package:flutter/material.dart';
import '/screens/home/main_screen.dart'; // Import MainScreen
import '/screens/profile/profile_screen.dart'; // Import ProfileScreen

class AppBottomNav extends StatelessWidget {
  final int currentIndex;
  final Function(int) onTap;

  const AppBottomNav({
    Key? key,
    required this.currentIndex,
    required this.onTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return BottomNavigationBar(
      items: const [
        BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
        BottomNavigationBarItem(
          icon: Icon(Icons.notifications),
          label: 'Notifications',
        ),
        BottomNavigationBarItem(icon: Icon(Icons.bar_chart), label: 'Stats'),
        BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profile'),
      ],
      currentIndex: currentIndex,
      selectedItemColor: Colors.grey, // Ensure selected icon color is grey
      unselectedItemColor: Colors.grey, // Ensure unselected icon color is grey
      type: BottomNavigationBarType.fixed, // Ensure consistent icon behavior
      onTap: (index) {
        if (index == 0) {
          Navigator.pushReplacementNamed(
            context,
            '/main',
          ); // Navigate to MainScreen
        } else if (index == 1) {
          Navigator.pushReplacementNamed(
            context,
            '/notifications',
          ); // Navigate to Notifications
        } else if (index == 2) {
          Navigator.pushReplacementNamed(
            context,
            '/leaderboard',
          ); // Navigate to Stats
        } else if (index == 3) {
          Navigator.pushReplacementNamed(
            context,
            '/profile',
          ); // Navigate to ProfileScreen
        }
      },
    );
  }
}
