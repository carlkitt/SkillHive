import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '/widgets/app_bottom_nav.dart';
import 'package:skillhive/data/notification_mock_data.dart'; // kept for fallback
import 'package:skillhive/services/notification_service.dart';
import 'package:provider/provider.dart';
import 'package:skillhive/providers/notification_count_provider.dart';
import 'package:skillhive/widgets/floating_mission.dart'; // <-- Add this import
import 'package:skillhive/data/mock_missions.dart'; // <-- Add this import

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({Key? key}) : super(key: key);

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  List<Map<String, dynamic>> visibleNotifications = [];
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _loadVisibleNotifications();
  }

  Future<void> _loadVisibleNotifications() async {
    setState(() => _loading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final userIdStr =
          prefs.getString('user_id') ?? prefs.getString('userId') ?? '';
      if (userIdStr.isEmpty) {
        setState(() => visibleNotifications = []);
        return;
      }

      final data = await NotificationService.fetchNotifications();
      // expect data as list of maps
      final uid = userIdStr.toString();
      final filtered =
          data.where((n) {
            final target = (n['user_id'] ?? n['userId'] ?? '').toString();
            return target == uid || target == '';
          }).toList();
      setState(
        () =>
            visibleNotifications =
                filtered.map((e) => Map<String, dynamic>.from(e)).toList(),
      );
    } catch (e) {
      // fallback to mock data on error
      final prefs = await SharedPreferences.getInstance();
      final userIdStr =
          prefs.getString('user_id') ?? prefs.getString('userId') ?? '';
      final uid = userIdStr.toString();
      final filtered =
          notificationsMockData.where((n) {
            final target = n['user_id']?.toString() ?? '';
            return target == uid || target == '';
          }).toList();
      setState(
        () =>
            visibleNotifications =
                filtered.map((e) => Map<String, dynamic>.from(e)).toList(),
      );
    } finally {
      setState(() => _loading = false);
    }
  }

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
                  child: RefreshIndicator(
                    onRefresh: _loadVisibleNotifications,
                    child:
                        _loading
                            ? const Center(child: CircularProgressIndicator())
                            : ListView.separated(
                              padding: EdgeInsets.zero,
                              itemCount: visibleNotifications.length,
                              separatorBuilder:
                                  (_, __) => const SizedBox(height: 8),
                              itemBuilder: (context, index) {
                                final notif = visibleNotifications[index];
                                return GestureDetector(
                                  onTap: () async {
                                    final nidRaw = notif['id'];
                                    int? nidInt;
                                    if (nidRaw is int)
                                      nidInt = nidRaw;
                                    else if (nidRaw is String)
                                      nidInt = int.tryParse(nidRaw);
                                    if (nidInt != null) {
                                      try {
                                        await NotificationService.markAsRead(
                                          nidInt,
                                        );
                                        await _loadVisibleNotifications();
                                        try {
                                          final notifier = Provider.of<
                                            NotificationCountProvider
                                          >(context, listen: false);
                                          await notifier.refresh();
                                        } catch (_) {}
                                      } catch (e) {
                                        // ignore
                                      }
                                    }
                                  },
                                  child: Card(
                                    margin: const EdgeInsets.symmetric(
                                      horizontal: 0,
                                    ),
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
                                          const VerticalDivider(
                                            width: 16,
                                            thickness: 1,
                                          ),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  (notif['message'] ??
                                                          notif['msg'] ??
                                                          '')
                                                      .toString(),
                                                  style: const TextStyle(
                                                    fontSize: 14,
                                                  ),
                                                ),
                                                const SizedBox(height: 4),
                                                Text(
                                                  (notif['title'] ?? '')
                                                      .toString(),
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 15,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const VerticalDivider(
                                            width: 16,
                                            thickness: 1,
                                          ),
                                          Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.end,
                                            children: [
                                              Text(
                                                (notif['time'] ??
                                                        notif['created_at'] ??
                                                        '')
                                                    .toString(),
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 16,
                                                ),
                                              ),
                                              Text(
                                                (notif['date'] ?? '')
                                                    .toString(),
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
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
