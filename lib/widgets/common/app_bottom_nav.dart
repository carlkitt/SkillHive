import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:skillhive/widgets/remote_asset.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:skillhive/models/tutor.dart';
import 'package:skillhive/screens/tutor_profile_screen.dart';
import 'package:skillhive/api/fetch_tutor_and_feedback.dart';

class AppBottomNav extends StatelessWidget {
  final int currentIndex;
  final Function(int) onTap;
  final int unreadNotifications;

  const AppBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.unreadNotifications = 0,
  });

  @override
  Widget build(BuildContext context) {
    // Force icon color to black for all icons except the logo (which uses its original color)
    return Container(
      color: Colors.white,
      child: BottomNavigationBar(
        items: [
          BottomNavigationBarItem(
            icon: RemoteAsset(
              'assets/images/skillhive_logo.png',
              width: 28,
              height: 28,
              backendBase:
                  dotenv.env['API_BASE_URL'] ?? 'http://localhost:3000',
            ),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(Icons.notifications, color: Colors.grey),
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
          BottomNavigationBarItem(
            icon: Icon(Icons.bar_chart, color: Colors.grey),
            label: 'Stats',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person, color: Colors.grey),
            label: 'Profile',
          ),
        ],
        currentIndex: currentIndex,
        selectedItemColor: Colors.grey,
        unselectedItemColor: Colors.grey,
        backgroundColor: Colors.white,
        type: BottomNavigationBarType.fixed,
        onTap: (index) {
          // Use an async helper since SharedPreferences is async
          void handleTap() async {
            final navigator = Navigator.of(context);
            if (index == 0) {
              navigator.pushReplacementNamed('/main');
              return;
            }
            if (index == 1) {
              navigator.pushReplacementNamed('/notifications');
              return;
            }
            if (index == 2) {
              navigator.pushReplacementNamed('/leaderboard');
              return;
            }
            if (index == 3) {
              try {
                final prefs = await SharedPreferences.getInstance();

                // Collect many possible keys where role/type might be stored
                final rawCandidates = <String?>[
                  prefs.getString('role'),
                  prefs.getString('user_role'),
                  prefs.getString('user_type'),
                  prefs.getString('account_type'),
                  prefs.getString('type'),
                  prefs.getString('status'),
                  prefs.getString('role_label'),
                ];

                // Also check for JSON blob stored under 'user' or 'profile'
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

                // If the stored role explicitly mentions "student" (or similar),
                // force navigation to the regular profile screen.
                bool looksLikeStudent = false;
                for (final c in rawCandidates) {
                  final n = normalized(c);
                  if (n.contains('student') ||
                      n.contains('learner') ||
                      n.contains('pupil') ||
                      n.contains('participant')) {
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
                      if (n.contains('student') ||
                          n.contains('learner') ||
                          n.contains('pupil')) {
                        looksLikeStudent = true;
                        break;
                      }
                    } catch (_) {}
                  }
                }

                // If an explicit false/0/no flag for is_tutor is present, prefer profile.
                final String negativeFlag =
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

                // Also accept explicit boolean-ish flags saved as strings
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
                  // Quickly build a Tutor from prefs so we can open the profile immediately.
                  final tutor = Tutor(
                    id:
                        prefs.getString('user_id') ??
                        prefs.getString('id') ??
                        '',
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
                        double.tryParse(
                          prefs.getString('total_rating') ?? '',
                        ) ??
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
                // Fallback: make an API call to confirm tutor status using server-side data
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
                    navigator.pop(); // dismiss loader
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
                // ignore and fallback to profile
              }
              // navigator was captured before any awaits above; suppress the
              // use_build_context_synchronously lint for this safe use.
              // ignore: use_build_context_synchronously
              navigator.pushReplacementNamed('/profile');
            }
          }

          handleTap();
        },
      ),
    );
  }
}
