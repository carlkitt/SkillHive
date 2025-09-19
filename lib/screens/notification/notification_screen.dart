import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '/widgets/app_bottom_nav.dart';
import 'package:skillhive/data/notification_mock_data.dart'; // kept for fallback
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:skillhive/services/notification_service.dart';
import 'package:skillhive/services/session_service.dart';
import 'package:skillhive/screens/tutor/waiting_screen.dart';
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

  // Safe timestamp formatter: accepts ISO strings, epoch seconds/ms, or already formatted strings
  String _formatTimestamp(dynamic raw) {
    try {
      if (raw == null) return '';
      if (raw is String) {
        final s = raw.trim();
        // If it's already short (user-friendly), return as-is
        if (s.length <= 20 && RegExp(r"^\d{1,2}[:/\-T\s]").hasMatch(s)) {
          // try parsing ISO-like
          final dt = DateTime.tryParse(s);
          if (dt != null) {
            return _formatDt(dt.toLocal());
          }
        }
        // Try parse ISO generally
        final dt2 = DateTime.tryParse(s);
        if (dt2 != null) return _formatDt(dt2.toLocal());
        // try numeric string
        final n = int.tryParse(s);
        if (n != null) {
          // guess seconds vs milliseconds
          final dt3 = DateTime.fromMillisecondsSinceEpoch(
            n > 9999999999 ? n : n * 1000,
          );
          return _formatDt(dt3.toLocal());
        }
        // fallback: return original short-cropped
        return s.length > 0 ? s : '';
      } else if (raw is int) {
        final dt = DateTime.fromMillisecondsSinceEpoch(
          raw > 9999999999 ? raw : raw * 1000,
        );
        return _formatDt(dt.toLocal());
      } else if (raw is DateTime) {
        return _formatDt(raw.toLocal());
      }
    } catch (_) {}
    return '';
  }

  String _pad(int n) => n < 10 ? '0$n' : '$n';

  String _formatDt(DateTime dt) {
    final mm = _pad(dt.month);
    final dd = _pad(dt.day);
    final yy = dt.year % 100; // two-digit year
    final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final hStr = _pad(hour);
    final min = _pad(dt.minute);
    final ampm = dt.hour >= 12 ? 'PM' : 'AM';
    return '$mm/$dd/${_pad(yy)} $hStr:$min $ampm';
  }

  Future<void> _loadVisibleNotifications() async {
    if (mounted) setState(() => _loading = true);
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
      if (mounted) {
        setState(
          () =>
              visibleNotifications =
                  filtered.map((e) => Map<String, dynamic>.from(e)).toList(),
        );
      }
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
      if (mounted) {
        setState(
          () =>
              visibleNotifications =
                  filtered.map((e) => Map<String, dynamic>.from(e)).toList(),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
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

                                    // If notification relates to a session or available_time, open waiting screen
                                    final payload =
                                        notif['payload'] ?? notif['data'] ?? {};
                                    dynamic sessionId;
                                    dynamic availableTimeId;
                                    try {
                                      if (payload is String) {
                                        final parsed = jsonDecode(payload);
                                        if (parsed is Map) {
                                          sessionId =
                                              parsed['session_id'] ??
                                              parsed['sessionId'];
                                          availableTimeId =
                                              parsed['available_time_id'] ??
                                              parsed['availableTimeId'];
                                        }
                                      } else if (payload is Map) {
                                        sessionId =
                                            payload['session_id'] ??
                                            payload['sessionId'];
                                        availableTimeId =
                                            payload['available_time_id'] ??
                                            payload['availableTimeId'];
                                      }
                                    } catch (_) {}

                                    // Mark as read in background (do not await navigation)
                                    if (nidInt != null) {
                                      NotificationService.markAsRead(nidInt)
                                          .then((_) async {
                                            if (!mounted) return;
                                            await _loadVisibleNotifications();
                                            try {
                                              if (!mounted) return;
                                              final notifier = Provider.of<
                                                NotificationCountProvider
                                              >(context, listen: false);
                                              await notifier.refresh();
                                            } catch (_) {}
                                          })
                                          .catchError((_) {});
                                    }

                                    // Immediately navigate to a lightweight loader which will resolve the session
                                    int? sid;
                                    if (sessionId != null)
                                      sid = int.tryParse(sessionId.toString());
                                    final int? atid =
                                        availableTimeId != null
                                            ? int.tryParse(
                                              availableTimeId.toString(),
                                            )
                                            : null;
                                    final relatedId =
                                        notif['related_id'] ??
                                        notif['relatedId'] ??
                                        notif['related'];

                                    if (!mounted) return;
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder:
                                            (_) => _WaitingScreenLauncher(
                                              initialSessionId: sid,
                                              availableTimeId: atid,
                                              relatedId: relatedId,
                                            ),
                                      ),
                                    );
                                    return;
                                  },
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12.0,
                                    ),
                                    child: Card(
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      elevation: 4,
                                      color: Colors.white,
                                      margin: const EdgeInsets.symmetric(
                                        vertical: 6,
                                      ),
                                      child: Padding(
                                        padding: const EdgeInsets.all(12.0),
                                        child: Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Container(
                                              width: 48,
                                              height: 48,
                                              decoration: BoxDecoration(
                                                color: Colors.red[50],
                                                shape: BoxShape.circle,
                                              ),
                                              child: const Icon(
                                                Icons.notifications,
                                                color: Colors.red,
                                                size: 26,
                                              ),
                                            ),
                                            const SizedBox(width: 12),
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
                                                      color: Colors.black87,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 8),
                                                  Text(
                                                    (notif['title'] ?? '')
                                                        .toString(),
                                                    style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      fontSize: 15,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.end,
                                              children: [
                                                Text(
                                                  _formatTimestamp(
                                                    notif['time'] ??
                                                        notif['created_at'] ??
                                                        notif['date'],
                                                  ),
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 14,
                                                  ),
                                                ),
                                                const SizedBox(height: 6),
                                                Text(
                                                  (notif['date'] ?? '')
                                                      .toString(),
                                                  style: const TextStyle(
                                                    fontSize: 12,
                                                    color: Colors.black54,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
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

class _WaitingScreenLauncher extends StatefulWidget {
  final int? initialSessionId;
  final int? availableTimeId;
  final dynamic relatedId;

  const _WaitingScreenLauncher({
    Key? key,
    this.initialSessionId,
    this.availableTimeId,
    this.relatedId,
  }) : super(key: key);

  @override
  State<_WaitingScreenLauncher> createState() => _WaitingScreenLauncherState();
}

class _WaitingScreenLauncherState extends State<_WaitingScreenLauncher> {
  String _status = 'Loading session...';

  @override
  void initState() {
    super.initState();
    _resolveAndNavigate();
  }

  Future<void> _resolveAndNavigate() async {
    try {
      int? sid = widget.initialSessionId;

      // If we don't have a session id, try to resolve from availableTimeId via debug endpoint
      if (sid == null && widget.availableTimeId != null) {
        final at = widget.availableTimeId!;
        final env = dotenv.env['API_BASE_URL'];
        final base =
            env != null && env.isNotEmpty ? env : 'http://10.0.2.2:3000';
        final url = '$base/api/bookings/debug/available/$at';
        final resp = await http.get(Uri.parse(url));
        if (resp.statusCode == 200) {
          final decoded = jsonDecode(resp.body);
          if (decoded is Map &&
              decoded['bookings'] is List &&
              decoded['bookings'].isNotEmpty) {
            final first = decoded['bookings'][0];
            final sidRaw = first['session_id'] ?? first['sessionId'];
            if (sidRaw != null) sid = int.tryParse(sidRaw.toString());
          }
        }
      }

      // Fallback to relatedId booking lookup
      if (sid == null && widget.relatedId != null) {
        final url =
            (dotenv.env['API_BASE_URL'] ?? 'http://10.0.2.2:3000') +
            '/api/bookings/${widget.relatedId}';
        final resp = await http.get(Uri.parse(url));
        if (resp.statusCode == 200) {
          final decoded = jsonDecode(resp.body);
          if (decoded is Map && decoded['booking'] is Map) {
            final bookingRow = decoded['booking'];
            final sidRaw = bookingRow['session_id'] ?? bookingRow['sessionId'];
            if (sidRaw != null) sid = int.tryParse(sidRaw.toString());
          }
        }
      }

      if (sid != null) {
        setState(() => _status = 'Opening session...');
        final sessionPayload = await SessionApi.loadSessionPayload(sid);
        // If we were given an availableTimeId, try to restrict students to those
        // who booked that specific available time slot.
        if (widget.availableTimeId != null) {
          try {
            final at = widget.availableTimeId!;
            final env = dotenv.env['API_BASE_URL'];
            final base = env != null && env.isNotEmpty ? env : 'http://10.0.2.2:3000';
            final url = '$base/api/bookings/debug/available/$at';
            final resp = await http.get(Uri.parse(url));
            if (resp.statusCode == 200) {
              final decoded = jsonDecode(resp.body);
              final bookingRows = (decoded is Map && decoded['bookings'] is List)
                  ? decoded['bookings'] as List
                  : (decoded is List ? decoded : <dynamic>[]);

              final found = <Map<String, dynamic>>[];
              final userIds = <int>{};

              for (final br in bookingRows) {
                if (br is Map) {
                  // try nested student/user map
                  final maybeStudent = br['student'] ?? br['user'] ?? br['students'] ?? br['participant'];
                  if (maybeStudent is Map) {
                    found.add(Map<String, dynamic>.from(maybeStudent));
                    continue;
                  }

                  // collect user_id for lookup
                  final rawUid = br['user_id'] ?? br['userId'] ?? br['user'];
                  if (rawUid is int) userIds.add(rawUid);
                  else if (rawUid is String) {
                    final parsed = int.tryParse(rawUid);
                    if (parsed != null) userIds.add(parsed);
                  }
                }
              }

              // If we have user ids, try fetching their profiles (best-effort)
              if (userIds.isNotEmpty) {
                for (final uid in userIds) {
                  try {
                    final userCandidates = [
                      '$base/api/users/$uid',
                      '$base/api/user/$uid',
                      '$base/api/users?id=$uid',
                      '$base/api/users?user_id=$uid',
                    ];
                    for (final uurl in userCandidates) {
                      try {
                        final uresp = await http.get(Uri.parse(uurl));
                        if (uresp.statusCode != 200) continue;
                        final udec = jsonDecode(uresp.body);
                        Map<String, dynamic>? userMap;
                        if (udec is Map) {
                          if (udec.containsKey('user') && udec['user'] is Map) userMap = Map<String, dynamic>.from(udec['user']);
                          else if (udec.containsKey('data') && udec['data'] is Map) userMap = Map<String, dynamic>.from(udec['data']);
                          else if (udec.containsKey('users') && udec['users'] is List && udec['users'].isNotEmpty) {
                            final first = udec['users'][0];
                            if (first is Map) userMap = Map<String, dynamic>.from(first);
                          } else {
                            userMap = Map<String, dynamic>.from(udec);
                          }
                        } else if (udec is List && udec.isNotEmpty && udec[0] is Map) {
                          userMap = Map<String, dynamic>.from(udec[0]);
                        }

                        if (userMap != null) {
                          found.add(userMap);
                          break;
                        }
                      } catch (_) {}
                    }
                  } catch (_) {}
                }
              }

              // Normalize found entries into the shape expected by WaitingScreen.fromSession
              final normalized = found.map<Map<String, dynamic>>((p) {
                final name = (p['full_name'] ?? p['student_name'] ?? p['name'] ?? p['user_name'] ?? '').toString();
                final profile = (p['profile_pic_url'] ?? p['profile'] ?? p['avatar'] ?? p['image'] ?? '').toString();
                return {'full_name': name, 'profile_pic_url': profile};
              }).toList();

              if (normalized.isNotEmpty) sessionPayload['students'] = normalized;
            }
          } catch (_) {}
        }
        if (!mounted) return;
        final screen = WaitingScreen.fromSession(sessionPayload);
        Navigator.of(
          context,
        ).pushReplacement(MaterialPageRoute(builder: (_) => screen));
        return;
      }
    } catch (e) {
      print('WaitingScreenLauncher failed to resolve session: $e');
    }

    // If resolution failed, pop back.
    if (mounted) {
      setState(() => _status = 'Could not resolve session');
      await Future.delayed(const Duration(seconds: 1));
      if (mounted) Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Joining...')),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 12),
            Text(_status),
          ],
        ),
      ),
    );
  }
}
