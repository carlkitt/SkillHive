import 'package:flutter/material.dart';
import 'package:skillhive/data/learner_profile.dart'; // Add this import

class UserProfileSection extends StatelessWidget {
  const UserProfileSection({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final int userPoints = learnerProfile.points;

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          color:
              Colors
                  .orange, // <-- Changed from Color.fromARGB(255, 255, 163, 59) to Colors.orange
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () {
                  Navigator.pop(context);
                },
              ),
              Stack(
                alignment: Alignment.center,
                children: [
                  Image.asset(
                    'assets/images/profile_icons/profile_boarder.png',
                    width: 60,
                    height: 60,
                    fit: BoxFit.cover,
                  ),
                  CircleAvatar(
                    radius: 25,
                    backgroundImage: AssetImage(
                      'assets/images/mainpage_pictures/profile_pic.png',
                    ),
                  ),
                  Positioned(
                    top: 4,
                    right: 4,
                    child: Image.asset(
                      'assets/images/profile_icons/badge.png',
                      width: 16,
                      height: 16,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 24),
              // Points section close to profile pic
              Row(
                children: [
                  const Icon(Icons.hive, color: Colors.yellow, size: 24),
                  const SizedBox(width: 8),
                  Text(
                    '$userPoints Points',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                      color: Colors.black87,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Column(
                children: [
                  Image.asset(
                    'assets/images/skillhive_logo.png',
                    width: 50,
                    height: 50,
                  ),
                ],
              ),
            ],
          ),
        ),
        // Remove the points row below, since it's now in the header
      ],
    );
  }
}
