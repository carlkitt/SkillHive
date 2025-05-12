import 'package:flutter/material.dart';
import '/screens/home/main_screen.dart'; // Import MainScreen

class AppBottomNav extends StatelessWidget {
  final int currentIndex;
  final Function(int) onTap;

  const AppBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return BottomNavigationBar(
      currentIndex: currentIndex,
      onTap: (index) {
        if (index == 0) {
          // Navigate to MainScreen when "Beehive" is tapped
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const MainScreen()),
          );
        } else {
          // Call the provided onTap callback for other actions
          onTap(index);
        }
      },
      items: const [
        BottomNavigationBarItem(
          icon: ImageIcon(
            AssetImage('assets/images/bottombar_icons/beehive.png'),
          ),
          label: 'Home',
        ),
        BottomNavigationBarItem(
          icon: ImageIcon(
            AssetImage('assets/images/bottombar_icons/notification.png'),
          ),
          label: 'Notification',
        ),
        BottomNavigationBarItem(
          icon: ImageIcon(
            AssetImage('assets/images/bottombar_icons/leaderboard.png'),
          ),
          label: 'Leaderboard',
        ),
        BottomNavigationBarItem(
          icon: ImageIcon(
            AssetImage('assets/images/bottombar_icons/profile.png'),
          ),
          label: 'Profile',
        ),
      ],
      selectedItemColor: Colors.black,
      unselectedItemColor: Colors.grey,
      backgroundColor: Colors.yellow,
    );
  }
}
