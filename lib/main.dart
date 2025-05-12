import 'package:flutter/material.dart';
import 'login.dart';
import 'screens/shop/shop_screen.dart'; // Import the ShopScreen

void main() {
  runApp(SkillHiveApp());
}

class SkillHiveApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SkillHive',
      home: LoginScreen(),
      debugShowCheckedModeBanner: false,
      routes: {
        '/shop': (context) => ShopScreen(), // Define the '/shop' route
      },
    );
  }
}
