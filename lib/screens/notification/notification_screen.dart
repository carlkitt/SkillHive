import 'package:flutter/material.dart';
import '/widgets/app_bottom_nav.dart';
import 'package:skillhive/data/notification_mock_data.dart'; // <-- Add this import
import 'package:skillhive/widgets/floating_mission.dart'; // <-- Add this import
import 'package:skillhive/data/mock_missions.dart'; // <-- Add this import

class NotificationScreen extends StatelessWidget {
  const NotificationScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAF6ED),
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                Container(
                  color: Colors.yellow[700],
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      const Text(
                        'Notifications',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(
                          Icons.shopping_cart,
                          color: Colors.black,
                        ),
                        onPressed: () {
                          Navigator.pushNamed(context, '/shop');
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.forum, color: Colors.black),
                        onPressed: () {
                          // Handle messages tap
                        },
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, thickness: 1),
                Expanded(
                  child: ListView.separated(
                    padding: EdgeInsets.zero,
                    itemCount:
                        notificationsMockData
                            .length, // <-- Use imported mock data
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final notif =
                          notificationsMockData[index]; // <-- Use imported mock data
                      return Card(
                        margin: const EdgeInsets.symmetric(horizontal: 0),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: 8,
                            horizontal: 8,
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.notifications,
                                color: Colors.red,
                                size: 40,
                              ),
                              const VerticalDivider(width: 16, thickness: 1),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      notif['message']!,
                                      style: const TextStyle(fontSize: 14),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      notif['title']!,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const VerticalDivider(width: 16, thickness: 1),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    notif['time']!,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                  Text(
                                    notif['date']!,
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
            // Add the floating mission widget
            FloatingMission(
              dailyMissions: mockDailyMissions,
              weeklyMissions: mockWeeklyMissions,
            ),
          ],
        ),
      ),
      bottomNavigationBar: Theme(
        data: Theme.of(context).copyWith(
          canvasColor: Colors.white, // Background color of the nav bar
        ),
        child: AppBottomNav(
          currentIndex: 1,
          onTap: (index) {
            if (index == 0) {
              Navigator.pushReplacementNamed(context, '/main');
            } else if (index == 1) {
              // Already on Notifications
            } else if (index == 2) {
              Navigator.pushReplacementNamed(context, '/leaderboard');
            } else if (index == 3) {
              Navigator.pushReplacementNamed(context, '/profile');
            }
          },
        ),
      ),
    );
  }
}
