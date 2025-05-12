import 'package:flutter/material.dart';
import 'login.dart';
import 'screens/shop/shop_screen.dart'; // Import the ShopScreen
import 'screens/profile/profile_screen.dart'; // Import ProfileScreen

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
      },
    );
  }
}
