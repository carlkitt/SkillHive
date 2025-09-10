import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:skillhive/widgets/remote_asset.dart';
import '/screens/home/main_screen.dart'; // Import MainScreen
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:skillhive/models/tutor.dart';
import 'package:skillhive/screens/tutor_profile_screen.dart';
import 'package:skillhive/api/fetch_tutor_and_feedback.dart';
//import '/screens/profile/profile_screen.dart'; // Import ProfileScreen
//import '/screens/leaderboard/leaderboard_screen.dart'; // Import LeaderboardScreen

class AppBottomNav extends StatelessWidget {
  final int currentIndex;
  final Function(int) onTap;
  final int unreadNotifications;

  const AppBottomNav({
    Key? key,
    required this.currentIndex,
    required this.onTap,
    this.unreadNotifications = 0,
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
        BottomNavigationBarItem(
          icon: Stack(
            clipBehavior: Clip.none,
            children: [
              const Icon(Icons.notifications),
              if (unreadNotifications > 0)
                Positioned(
                  right: -6,
                  top: -6,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    constraints: const BoxConstraints(
                      minWidth: 16,
                      minHeight: 16,
                    ),
                    child: Center(
                      child: Text(
                        unreadNotifications > 99
                            ? '99+'
                            : unreadNotifications.toString(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          label: 'Notifications',
        ),
        const BottomNavigationBarItem(
          icon: Icon(Icons.bar_chart),
          label: 'Leaderboard',
        ),
        const BottomNavigationBarItem(
          icon: Icon(Icons.person, color: Colors.grey),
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
          return;
        }
        if (index == 1) {
          if (ModalRoute.of(context)?.settings.name != '/notifications') {
            Navigator.pushReplacementNamed(context, '/notifications');
          }
          return;
        }
        if (index == 2) {
          if (ModalRoute.of(context)?.settings.name != '/leaderboard') {
            Navigator.pushReplacementNamed(context, '/leaderboard');
          }
          return;
        }

        if (index == 3) {
          // Async decision: if the logged-in user is a tutor, open TutorProfileScreen
          void handleTap() async {
            final navigator = Navigator.of(context);
            try {
              final prefs = await SharedPreferences.getInstance();

              final rawCandidates = <String?>[
                prefs.getString('role'),
                prefs.getString('user_role'),
                prefs.getString('user_type'),
                prefs.getString('account_type'),
                prefs.getString('type'),
              ];
              final jsonBlobs = <String?>[
                prefs.getString('user'),
                prefs.getString('profile'),
              ];

              String normalized(String? s) =>
                  (s ?? '').toString().trim().toLowerCase();

              bool looksLikeTutor = false;
              for (final c in rawCandidates) {
                final n = normalized(c);
                if (n.contains('tutor') || n.contains('teacher')) {
                  looksLikeTutor = true;
                  break;
                }
              }
              if (!looksLikeTutor) {
                for (final blob in jsonBlobs) {
                  if (blob == null || blob.isEmpty) continue;
                  try {
                    final Map<String, dynamic> m = jsonDecode(blob);
                    final roleVal =
                        (m['role'] ?? m['type'] ?? m['user_type'] ?? '')
                            .toString();
                    final n = normalized(roleVal);
                    if (n.contains('tutor') || n.contains('teacher')) {
                      looksLikeTutor = true;
                      break;
                    }
                  } catch (_) {}
                }
              }

              bool looksLikeStudent = false;
              for (final c in rawCandidates) {
                final n = normalized(c);
                if (n.contains('student') || n.contains('learner')) {
                  looksLikeStudent = true;
                  break;
                }
              }
              if (!looksLikeStudent) {
                for (final blob in jsonBlobs) {
                  if (blob == null || blob.isEmpty) continue;
                  try {
                    final Map<String, dynamic> m = jsonDecode(blob);
                    final roleVal =
                        (m['role'] ?? m['type'] ?? m['user_type'] ?? '')
                            .toString();
                    final n = normalized(roleVal);
                    if (n.contains('student') || n.contains('learner')) {
                      looksLikeStudent = true;
                      break;
                    }
                  } catch (_) {}
                }
              }

              final negativeFlag =
                  (prefs.getString('is_tutor') ??
                          prefs.getString('isTutor') ??
                          '')
                      .toString()
                      .trim()
                      .toLowerCase();
              if (negativeFlag == '0' ||
                  negativeFlag == 'false' ||
                  negativeFlag == 'no') {
                navigator.pushReplacementNamed('/profile');
                return;
              }

              if (looksLikeStudent) {
                navigator.pushReplacementNamed('/profile');
                return;
              }

              if (!looksLikeTutor) {
                final boolFlag =
                    (prefs.getString('is_tutor') ??
                            prefs.getString('isTutor') ??
                            '')
                        .toString()
                        .trim()
                        .toLowerCase();
                if (boolFlag == '1' ||
                    boolFlag == 'true' ||
                    boolFlag == 'yes') {
                  looksLikeTutor = true;
                }
              }

              if (looksLikeTutor) {
                final tutor = Tutor(
                  id: prefs.getString('user_id') ?? prefs.getString('id') ?? '',
                  profileUrl:
                      prefs.getString('profile_pic_url') ??
                      prefs.getString('profileUrl') ??
                      '',
                  status: prefs.getString('status') ?? '',
                  fullname:
                      prefs.getString('full_name') ??
                      prefs.getString('name') ??
                      '',
                  course: prefs.getString('course') ?? '',
                  totalRating:
                      prefs.getDouble('totalRating') ??
                      double.tryParse(prefs.getString('total_rating') ?? '') ??
                      0.0,
                  totalSessions:
                      prefs.getInt('totalSessions') ??
                      int.tryParse(prefs.getString('total_sessions') ?? '') ??
                      0,
                  chatResponse: prefs.getString('chat_response') ?? '',
                  availableDays:
                      (prefs.getString('available_days') ?? '')
                          .split(',')
                          .map((s) => s.trim())
                          .where((s) => s.isNotEmpty)
                          .toList(),
                );
                navigator.push(
                  MaterialPageRoute(
                    builder: (_) => TutorProfileScreen(tutor: tutor),
                  ),
                );
                return;
              }

              final fallbackId =
                  prefs.getString('user_id') ?? prefs.getString('id') ?? '';
              if (fallbackId.isNotEmpty) {
                showDialog(
                  context: navigator.context,
                  barrierDismissible: false,
                  builder:
                      (_) => const Center(child: CircularProgressIndicator()),
                );
                try {
                  final tutors = await fetchTutorInfo(fallbackId);
                  navigator.pop();
                  if (tutors.isNotEmpty) {
                    final t = tutors.first;
                    navigator.push(
                      MaterialPageRoute(
                        builder: (_) => TutorProfileScreen(tutor: t),
                      ),
                    );
                    return;
                  }
                } catch (_) {
                  try {
                    navigator.pop();
                  } catch (_) {}
                }
              }
            } catch (e) {
              // ignore and fallback
            }
            // Fallback to regular profile
            // ignore: use_build_context_synchronously
            Navigator.of(context).pushReplacementNamed('/profile');
          }

          handleTap();
          return;
        }

        onTap(index);
      },
    );
  }
}
