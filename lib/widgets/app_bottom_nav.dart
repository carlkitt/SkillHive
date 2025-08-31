import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:skillhive/widgets/remote_asset.dart';
import '/screens/home/main_screen.dart'; // Import MainScreen
//import '/screens/profile/profile_screen.dart'; // Import ProfileScreen
//import '/screens/leaderboard/leaderboard_screen.dart'; // Import LeaderboardScreen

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
      items: [
        BottomNavigationBarItem(
          icon: RemoteAsset(
            'assets/images/skillhive_logo.png',
            width: 28,
            height: 28,
            backendBase: dotenv.env['API_BASE_URL'] ?? 'http://localhost:3000',
          ),
          label: 'Home',
        ),
        const BottomNavigationBarItem(
          icon: Icon(Icons.notifications),
          label: 'Notifications',
        ),
        const BottomNavigationBarItem(
          icon: Icon(Icons.bar_chart),
          label: 'Leaderboard',
        ),
        const BottomNavigationBarItem(
          icon: Icon(Icons.person),
          label: 'Profile',
        ),
      ],
      currentIndex: currentIndex,
      selectedItemColor: Colors.grey, // Set active icon color to grey
      unselectedItemColor: Colors.grey, // Set inactive icon color to grey
      showSelectedLabels: true, // Show label only for the active tab
      showUnselectedLabels: false, // Hide labels for inactive tabs
      type: BottomNavigationBarType.fixed, // Ensure consistent behavior
      onTap: (index) {
        if (index == 0) {
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (context) => const MainScreen()),
            (route) => false,
          );
        } else if (index == 1) {
          if (ModalRoute.of(context)?.settings.name != '/notifications') {
            Navigator.pushReplacementNamed(context, '/notifications');
          }
        } else if (index == 2) {
          if (ModalRoute.of(context)?.settings.name != '/leaderboard') {
            Navigator.pushReplacementNamed(context, '/leaderboard');
          }
        } else if (index == 3) {
          if (ModalRoute.of(context)?.settings.name != '/profile') {
            Navigator.pushReplacementNamed(context, '/profile');
          }
        } else {
          onTap(index); // Call the provided callback for other tabs
        }
      },
    );
  }
}
