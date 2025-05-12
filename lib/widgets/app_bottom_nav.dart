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
      selectedItemColor: Colors.grey, // Set active icon color to grey
      unselectedItemColor: Colors.grey, // Set inactive icon color to grey
      showSelectedLabels: true, // Show label only for the active tab
      showUnselectedLabels: false, // Hide labels for inactive tabs
      type: BottomNavigationBarType.fixed, // Ensure consistent behavior
      onTap: (index) {
        if (index == 0) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const MainScreen()),
          );
        } else if (index == 3) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const ProfileScreen()),
          );
        } else {
          onTap(index); // Call the provided callback for other tabs
        }
      },
    );
  }
}
