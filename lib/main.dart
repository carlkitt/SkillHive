import 'package:flutter/material.dart';
import 'login.dart';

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
    );
  }
}
