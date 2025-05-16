import 'package:flutter/material.dart';
import '/screens/shop/shop_screen.dart'; // Import ShopScreen
import '/widgets/app_bottom_nav.dart'; // Import AppBottomNav
import 'package:skillhive/data/learner_profile.dart'; // <-- Add this import

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[200],
      appBar: AppBar(
        backgroundColor: Colors.orange,
        elevation: 0,
        title: Row(
          children: [
            Image.asset('assets/images/skillhive_logo.png', height: 40),
            const Spacer(),
            IconButton(
              icon: const Icon(Icons.message),
              onPressed: () {
                // Handle message icon tap
              },
            ),
            IconButton(
              icon: const Icon(Icons.shopping_cart),
              onPressed: () {
                // Handle cart icon tap
              },
            ),
            IconButton(
              icon: const Icon(Icons.settings),
              onPressed: () {
                // Handle settings icon tap
              },
            ),
            IconButton(
              icon: const Icon(Icons.store),
              onPressed: () {
                Navigator.pushNamed(
                  context,
                  '/shop',
                ); // Use the correct route name
              },
            ),
          ],
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            color: Colors.orange,
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                Stack(
                  alignment: Alignment.center,
                  children: [
                    CircleAvatar(
                      radius: 45, // Profile border size
                      backgroundImage: AssetImage(
                        learnerProfileBorder, // <-- Use centralized border
                      ),
                    ),
                    CircleAvatar(
                      radius: 40, // Profile picture size
                      backgroundImage: AssetImage(
                        learnerProfilePicture, // <-- Use centralized profile picture
                      ),
                    ),
                    Positioned(
                      top: 5,
                      right: 5,
                      child: CircleAvatar(
                        radius: 12,
                        backgroundImage: AssetImage(
                          learnerBadge, // <-- Use centralized badge
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 5,
                      right: 5,
                      child: CircleAvatar(
                        radius: 8,
                        backgroundColor: Colors.green, // Active status color
                        child: const Icon(
                          Icons.circle,
                          size: 8,
                          color: Colors.green,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Carl Ariel Igong-igong',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          GestureDetector(
            onTap: () {
              // Handle card tap
            },
            child: Card(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  children: const [
                    Icon(Icons.phone, color: Colors.black),
                    SizedBox(width: 16),
                    Text('Chat with SkillHive', style: TextStyle(fontSize: 16)),
                  ],
                ),
              ),
            ),
          ),
          const Spacer(),
        ],
      ),
      bottomNavigationBar: AppBottomNav(
        currentIndex: 3, // Set the active tab to Profile
        onTap: (index) {
          if (index == 0) {
            Navigator.pushReplacementNamed(
              context,
              '/main',
            ); // Navigate to MainScreen
          } else if (index == 1) {
            // Navigate to Notifications
          } else if (index == 2) {
            // Navigate to Stats
          } else if (index == 3) {
            // Stay on Profile (do nothing)
          }
        },
      ),
    );
  }
}
