import 'package:flutter/material.dart';
import '/screens/shop/shop_screen.dart'; // Import ShopScreen
import '/widgets/app_bottom_nav.dart'; // Import AppBottomNav
import 'package:skillhive/data/learner_profile.dart'; // <-- Add this import
import 'package:skillhive/screens/messenger/_messenger_screen.dart'; // <-- Add this import
import 'package:skillhive/widgets/floating_mission.dart'; // Add this import
import 'package:skillhive/data/mock_missions.dart'; // Add this import
import 'package:skillhive/screens/tutor/tutor_video_call_screen.dart'; // Add this import

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final level = learnerProfile.level;
    final exp = learnerProfile.exp;
    final expMax = learnerProfile.expMax;
    final points = learnerProfile.points;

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
                Navigator.pushNamed(context, '/messenger');
              },
            ),
            IconButton(
              icon: const Icon(Icons.shopping_cart),
              onPressed: () {
                Navigator.pushNamed(context, '/hivecart');
              },
            ),
            IconButton(
              icon: const Icon(Icons.settings),
              onPressed: () async {
                final selected = await showMenu<String>(
                  context: context,
                  position: const RelativeRect.fromLTRB(1000, 80, 16, 0),
                  items: [
                    const PopupMenuItem<String>(
                      value: 'edit_profile',
                      child: Text('Edit Profile'),
                    ),
                    const PopupMenuItem<String>(
                      value: 'settings',
                      child: Text('Settings'),
                    ),
                    const PopupMenuItem<String>(
                      value: 'logout',
                      child: Text('Logout'),
                    ),
                  ],
                );
                // Handle menu selection
                if (selected == 'edit_profile') {
                  // Navigate to edit profile screen or show dialog
                } else if (selected == 'settings') {
                  // Navigate to settings screen or show dialog
                } else if (selected == 'logout') {
                  // Handle logout logic
                }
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
      body: Stack(
        children: [
          Column(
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
                            backgroundColor:
                                Colors.green, // Active status color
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
                        // --- Add learner level, exp bar, and points ---
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Text(
                              'Level $level',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              '$exp/$expMax EXP',
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        SizedBox(
                          width: 120,
                          child: LinearProgressIndicator(
                            value: exp / expMax,
                            backgroundColor: Colors.white24,
                            color: Colors.yellow[700],
                            minHeight: 8,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Icon(
                              Icons.hive,
                              color: Colors.yellow,
                              size: 20,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '$points Points',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                        // --- End learner info additions ---
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const TutorVideoCallScreen(),
                    ),
                  );
                },
                child: Card(
                  margin: const EdgeInsets.symmetric(horizontal: 16),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Row(
                      children: const [
                        Icon(Icons.phone, color: Colors.black),
                        SizedBox(width: 16),
                        Text(
                          'Chat with SkillHive',
                          style: TextStyle(fontSize: 16),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const Spacer(),
            ],
          ),
          // Add the floating mission widget
          FloatingMission(
            dailyMissions: mockDailyMissions,
            weeklyMissions: mockWeeklyMissions,
          ),
        ],
      ),
      bottomNavigationBar: AppBottomNav(
        currentIndex: 3, // Set the active tab to Profile
        onTap: (index) {
          // Navigation handled by AppBottomNav
        },
      ),
    );
  }
}
