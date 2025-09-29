import 'package:flutter/material.dart';
import 'package:skillhive/screens/tutor/tutor_video_call_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class WaitingScreen extends StatefulWidget {
  final String sessionId;
  final String sessionTitle;
  final String tutorName;
  final String tutorProfileUrl;
  final String? tutorId; // optional tutor id of the session owner
  final String tutorBadge;
  final List<Map<String, String>> students;
  final String topicTitle;
  final String topicDescription;
  final String timeLabel;

  const WaitingScreen({
    Key? key,
    required this.sessionId,
    required this.sessionTitle,
    required this.tutorName,
    required this.tutorProfileUrl,
    this.tutorId,
    this.tutorBadge = '',
    this.students = const [],
    this.topicTitle = '',
    this.topicDescription = '',
    this.timeLabel = '',
  }) : super(key: key);

  factory WaitingScreen.fromSession(Map<String, dynamic> data) {
    final tutor = data['tutor'] ?? {};
    final students = <Map<String, String>>[];
    if (data['students'] is List) {
      for (final s in data['students']) {
        if (s is Map)
          students.add({
            'name': s['full_name'] ?? '',
            'profile': s['profile_pic_url'] ?? '',
          });
      }
    }

    // Try extract tutor id from common fields
    String? tutorId;
    try {
      tutorId =
          (tutor['id'] ?? tutor['user_id'] ?? tutor['userId'] ?? tutor['uid'])
              ?.toString();
    } catch (_) {
      tutorId = null;
    }

    return WaitingScreen(
      sessionId: data['sessionId'].toString(),
      sessionTitle: data['sessionTitle'] ?? '',
      tutorName: tutor['full_name'] ?? '',
      tutorProfileUrl: tutor['profile_pic_url'] ?? '',
      tutorId: tutorId,
      students: students,
      topicTitle: data['topic'] != null ? (data['topic']['title'] ?? '') : '',
      topicDescription:
          data['topic'] != null ? (data['topic']['description'] ?? '') : '',
      timeLabel: data['timeLabel'] ?? '',
    );
  }

  @override
  State<WaitingScreen> createState() => _WaitingScreenState();
}

class _WaitingScreenState extends State<WaitingScreen> {
  bool _joining = false;
  List<Map<String, dynamic>> participants = [];
  String _topicTitle = '';
  String _topicDescription = '';
  String _tutorNameState = '';
  String _tutorProfileUrlState = '';
  int? _availableTimeId;

  ImageProvider? _resolveImageProvider(String? src) {
    if (src == null || src.isEmpty) return null;
    // treat strings starting with http or https as network images
    final lower = src.toLowerCase();
    if (lower.startsWith('http://') || lower.startsWith('https://')) {
      return NetworkImage(src);
    }
    // treat file:// or asset paths as asset images
    if (lower.startsWith('file://')) {
      // strip file://
      final path = src.replaceFirst(RegExp(r'^file://'), '');
      return AssetImage(path);
    }
    // commonly assets are referenced like assets/images/.. or assets/..
    if (lower.startsWith('assets/') || lower.startsWith('package:')) {
      return AssetImage(src);
    }
    // fallback: try network
    try {
      return NetworkImage(src);
    } catch (_) {
      return AssetImage('assets/images/profile_placeholder.png');
    }
  }

  @override
  void initState() {
    super.initState();
    // Avoid showing the session title as the topic by default.
    _topicTitle =
        (widget.topicTitle.isNotEmpty &&
                widget.topicTitle != widget.sessionTitle)
            ? widget.topicTitle
            : '';
    _topicDescription = widget.topicDescription;
    _tutorNameState = widget.tutorName;
    _tutorProfileUrlState = widget.tutorProfileUrl;
    _fetchParticipants();
    _fetchAvailableTime();
    _fetchSessionInfo();
  }

  Future<void> _fetchSessionInfo() async {
    try {
      final env = dotenv.env['API_BASE_URL'];
      final base = env != null && env.isNotEmpty ? env : 'http://10.0.2.2:3000';
      final url = '$base/api/sessions/${widget.sessionId}';
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('jwt_token') ?? '';
      final resp = await http.get(
        Uri.parse(url),
        headers: {if (token.isNotEmpty) 'Authorization': 'Bearer $token'},
      );
      if (resp.statusCode == 200) {
        final decoded = jsonDecode(resp.body);
        if (decoded is Map) {
          final tutorName =
              decoded['tutor_full_name'] ?? decoded['tutor_name'] ?? '';
          final tutorProfile =
              decoded['tutor_profile_url'] ?? decoded['tutor_profile'] ?? '';
          if (mounted)
            setState(() {
              if (tutorName is String && tutorName.isNotEmpty)
                _tutorNameState = tutorName;
              if (tutorProfile is String && tutorProfile.isNotEmpty)
                _tutorProfileUrlState = tutorProfile;
            });
        }
      }
    } catch (_) {
      // ignore errors; keep any provided values
    }
  }

  Future<void> _fetchAvailableTime() async {
    try {
      final env = dotenv.env['API_BASE_URL'];
      final base = env != null && env.isNotEmpty ? env : 'http://10.0.2.2:3000';
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('jwt_token') ?? '';

      // Use the backend's available-times endpoints (note hyphen). Try by id then by session_id.
      // Prefer querying by session_id first (widget.sessionId is usually the session id)
      final candidates = [
        '$base/api/available-times?session_id=${widget.sessionId}',
        '$base/api/available-times/${widget.sessionId}',
      ];

      Map<String, dynamic>? row;
      for (final url in candidates) {
        try {
          if (kDebugMode) print('WaitingScreen: trying $url');
          final resp = await http.get(
            Uri.parse(url),
            headers: {if (token.isNotEmpty) 'Authorization': 'Bearer $token'},
          );
          if (kDebugMode) print('WaitingScreen: $url -> ${resp.statusCode}');
          if (resp.statusCode != 200) continue;
          final decoded = jsonDecode(resp.body);
          if (kDebugMode) {
            print('WaitingScreen: decoded for $url -> ${decoded.runtimeType}');
            print('WaitingScreen: body: ${resp.body}');
          }

          if (decoded is Map) {
            final decodedMap = Map<String, dynamic>.from(decoded);
            // If API returns an array under a key, extract it
            if (decodedMap.containsKey('available_times') &&
                decodedMap['available_times'] is List &&
                decodedMap['available_times'].isNotEmpty) {
              final first = decodedMap['available_times'][0];
              if (first is Map) row = Map<String, dynamic>.from(first);
            } else if (decodedMap.containsKey('available_time') &&
                decodedMap['available_time'] is Map) {
              row = Map<String, dynamic>.from(decodedMap['available_time']);
            } else if (decodedMap.containsKey('topic_title') ||
                decodedMap.containsKey('topicDescription') ||
                decodedMap.containsKey('topic_description')) {
              row = decodedMap;
            }
          } else if (decoded is List && decoded.isNotEmpty) {
            final first = decoded[0];
            if (first is Map) row = Map<String, dynamic>.from(first);
          }

          if (row != null) break;
        } catch (_) {
          // try next candidate
        }
      }

      if (row != null) {
        final tTitle =
            row['topic_title'] ?? row['topicTitle'] ?? row['title'] ?? '';
        final tDesc =
            row['topic_description'] ??
            row['topicDescription'] ??
            row['description'] ??
            '';
        // capture available_time id for potential bookings lookup
        int? atId;
        try {
          final rawId =
              row['id'] ??
              row['available_time_id'] ??
              row['available_time'] ??
              row['available_time_id'];
          if (rawId is int)
            atId = rawId;
          else if (rawId is String)
            atId = int.tryParse(rawId);
        } catch (_) {
          atId = null;
        }

        if (mounted)
          setState(() {
            if (tTitle is String && tTitle.isNotEmpty) _topicTitle = tTitle;
            if (tDesc is String && tDesc.isNotEmpty) _topicDescription = tDesc;
            _availableTimeId = atId;
          });
      }
    } catch (_) {
      // ignore errors and keep existing topic values
    }
  }

  Future<void> _fetchParticipants() async {
    try {
      final env = dotenv.env['API_BASE_URL'];
      final base = env != null && env.isNotEmpty ? env : 'http://10.0.2.2:3000';
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('jwt_token') ?? '';

      final tried = <String>[];

      // candidate endpoints to try (some backends expose different shapes)
      final candidates = [
        '$base/api/session/${widget.sessionId}/participants',
        '$base/api/sessions/${widget.sessionId}/participants',
        '$base/api/sessions/${widget.sessionId}/bookings',
        '$base/api/bookings?session_id=${widget.sessionId}',
        '$base/api/session/${widget.sessionId}/bookings',
      ];

      List<Map<String, dynamic>> found = [];

      // Helper: recursively search an arbitrary decoded JSON value for participant-like maps
      List<Map<String, dynamic>> _extractParticipantsFrom(dynamic v) {
        final out = <Map<String, dynamic>>[];
        try {
          if (v == null) return out;
          if (v is Map) {
            // If this map looks like a participant
            final keys = v.keys.map((k) => k.toString().toLowerCase()).toList();
            if (keys.any(
              (k) =>
                  k.contains('full_name') ||
                  k.contains('student_name') ||
                  k.contains('profile_pic') ||
                  k.contains('avatar') ||
                  k.contains('name'),
            )) {
              out.add(Map<String, dynamic>.from(v));
              return out;
            }
            // Otherwise, scan values
            for (final val in v.values) {
              out.addAll(_extractParticipantsFrom(val));
            }
            return out;
          } else if (v is List) {
            for (final it in v) {
              out.addAll(_extractParticipantsFrom(it));
            }
            return out;
          }
        } catch (_) {}
        return out;
      }

      for (final url in candidates) {
        try {
          tried.add(url);
          final resp = await http.get(
            Uri.parse(url),
            headers: {if (token.isNotEmpty) 'Authorization': 'Bearer $token'},
          );
          if (kDebugMode)
            print(
              'WaitingScreen: trying participants url $url -> ${resp.statusCode}',
            );
          if (resp.statusCode != 200) continue;
          final decoded = jsonDecode(resp.body);
          if (kDebugMode)
            print(
              'WaitingScreen: decoded participants for $url -> ${decoded.runtimeType}',
            );

          // Try a recursive extractor first (handles nested maps/lists)
          final extracted = _extractParticipantsFrom(decoded);
          if (extracted.isNotEmpty) {
            found.addAll(extracted);
          } else if (decoded is List) {
            // Fallback: inspect a top-level list of maps
            for (final it in decoded) {
              if (it is Map) {
                if (it.containsKey('students') && it['students'] is List) {
                  for (final s in it['students'])
                    if (s is Map) found.add(Map<String, dynamic>.from(s));
                } else if (it.containsKey('student') && it['student'] is Map) {
                  found.add(Map<String, dynamic>.from(it['student']));
                } else {
                  found.add(Map<String, dynamic>.from(it));
                }
              }
            }
          }

          if (found.isNotEmpty) {
            if (kDebugMode)
              print(
                'WaitingScreen: found ${found.length} participants from $url',
              );
            break;
          }
        } catch (_) {
          // try next endpoint
        }
      }

      if (kDebugMode)
        print(
          'WaitingScreen: tried participant endpoints: $tried, found ${found.length} total',
        );

      if (found.isNotEmpty) {
        // Normalize common profile fields to the keys used by WaitingScreen
        final normalized =
            found.map<Map<String, dynamic>>((p) {
              final name =
                  (p['full_name'] ??
                          p['student_name'] ??
                          p['name'] ??
                          p['user_name'] ??
                          '')
                      .toString();
              final profile =
                  (p['profile_pic_url'] ??
                          p['profile'] ??
                          p['avatar'] ??
                          p['profile_pic'] ??
                          p['image'] ??
                          '')
                      .toString();
              return {'full_name': name, 'profile_pic_url': profile};
            }).toList();
        if (mounted) setState(() => participants = normalized);
      }

      // Fallback: if participants still empty, try resolving bookings by available_time id
      if (found.isEmpty && _availableTimeId != null) {
        final at = _availableTimeId!;
        final bookingCandidates = [
          '$base/api/bookings/debug/available/$at',
          '$base/api/bookings/available/$at',
          '$base/api/bookings/$at',
          '$base/api/bookings?available_time_id=$at',
        ];
        final bookingFound = <Map<String, dynamic>>[];
        for (final url in bookingCandidates) {
          try {
            if (kDebugMode) print('WaitingScreen: trying booking url $url');
            final resp = await http.get(
              Uri.parse(url),
              headers: {if (token.isNotEmpty) 'Authorization': 'Bearer $token'},
            );
            if (kDebugMode)
              print('WaitingScreen: booking url $url -> ${resp.statusCode}');
            if (resp.statusCode != 200) continue;
            final decoded = jsonDecode(resp.body);
            if (kDebugMode)
              print(
                'WaitingScreen: decoded booking for $url -> ${decoded.runtimeType}',
              );

            // Use recursive extractor to find student/participant maps anywhere in the decoded payload
            final extracted = _extractParticipantsFrom(decoded);
            if (extracted.isNotEmpty) {
              bookingFound.addAll(extracted);
              if (kDebugMode)
                print(
                  'WaitingScreen: extractor found ${extracted.length} entries in booking payload',
                );
            } else {
              // Fallback handling for common shapes
              if (decoded is Map) {
                if (kDebugMode)
                  print(
                    'WaitingScreen: booking map keys -> ${decoded.keys.toList()}',
                  );
                if (decoded['bookings'] is List &&
                    decoded['bookings'].isNotEmpty) {
                  final bookings = decoded['bookings'];
                  for (final bk in bookings) {
                    if (bk is! Map) continue;
                    if (kDebugMode)
                      print(
                        'WaitingScreen: booking entry keys -> ${bk.keys.toList()}',
                      );

                    // Try recursive extraction on each booking entry
                    final extractedFromBooking = _extractParticipantsFrom(bk);
                    if (extractedFromBooking.isNotEmpty) {
                      bookingFound.addAll(extractedFromBooking);
                      continue;
                    }

                    // Common shapes: booking contains a list of 'students' or a single 'user'/'student' map
                    final maybeStudents =
                        bk['students'] ??
                        bk['participants'] ??
                        bk['attendees'] ??
                        bk['users'];
                    if (maybeStudents is List) {
                      for (final s in maybeStudents)
                        if (s is Map)
                          bookingFound.add(Map<String, dynamic>.from(s));
                      continue;
                    }

                    final maybeUser =
                        bk['user'] ??
                        bk['student'] ??
                        bk['registrant'] ??
                        bk['booker'] ??
                        bk['booking_user'];
                    if (maybeUser is Map) {
                      bookingFound.add(Map<String, dynamic>.from(maybeUser));
                      continue;
                    }

                    // Finally, the booking object itself might carry participant-like fields
                    final bkKeys =
                        bk.keys.map((k) => k.toString().toLowerCase()).toList();
                    if (bkKeys.any(
                      (k) =>
                          k.contains('full_name') ||
                          k.contains('student_name') ||
                          k.contains('name') ||
                          k.contains('profile'),
                    )) {
                      bookingFound.add(Map<String, dynamic>.from(bk));
                      continue;
                    }
                  }
                } else {
                  final b = decoded['booking'] ?? decoded;
                  if (b is Map) {
                    final maybeStudents =
                        b['students'] ??
                        b['participants'] ??
                        b['attendees'] ??
                        b['users'];
                    if (maybeStudents is List)
                      for (final s in maybeStudents)
                        if (s is Map)
                          bookingFound.add(Map<String, dynamic>.from(s));
                  }
                }
              } else if (decoded is List && decoded.isNotEmpty) {
                for (final it in decoded) {
                  if (it is Map) {
                    final u =
                        it['student'] ??
                        it['user'] ??
                        it['participant'] ??
                        it['students'] ??
                        it;
                    if (u is Map)
                      bookingFound.add(Map<String, dynamic>.from(u));
                  }
                }
              }
            }

            if (bookingFound.isNotEmpty) {
              if (kDebugMode)
                print(
                  'WaitingScreen: found ${bookingFound.length} students via booking endpoint $url',
                );
              break;
            }
          } catch (_) {}
        }

        if (bookingFound.isNotEmpty) {
          // If booking entries only have user_id but no name/profile, try fetching user records
          final idsToFetch = <int>{};
          for (final p in bookingFound) {
            final hasName =
                (p['full_name'] ??
                        p['student_name'] ??
                        p['name'] ??
                        p['user_name'] ??
                        p['fullName']) !=
                    null &&
                p.values.any((v) => v is String && v.isNotEmpty);
            if (!hasName) {
              final raw = p['user_id'] ?? p['userId'] ?? p['user'];
              if (raw is int)
                idsToFetch.add(raw);
              else if (raw is String) {
                final parsed = int.tryParse(raw);
                if (parsed != null) idsToFetch.add(parsed);
              }
            }
          }

          if (idsToFetch.isNotEmpty) {
            if (kDebugMode)
              print(
                'WaitingScreen: will fetch user profiles for ids: $idsToFetch',
              );
            for (final uid in idsToFetch) {
              try {
                final userCandidates = [
                  '$base/api/users/$uid',
                  '$base/api/user/$uid',
                  '$base/api/users?id=$uid',
                  '$base/api/users?user_id=$uid',
                ];
                for (final uurl in userCandidates) {
                  try {
                    if (kDebugMode)
                      print('WaitingScreen: trying user url $uurl');
                    final uresp = await http.get(
                      Uri.parse(uurl),
                      headers: {
                        if (token.isNotEmpty) 'Authorization': 'Bearer $token',
                      },
                    );
                    if (kDebugMode)
                      print(
                        'WaitingScreen: user url $uurl -> ${uresp.statusCode}',
                      );
                    if (uresp.statusCode != 200) continue;
                    final udec = jsonDecode(uresp.body);
                    Map<String, dynamic>? userMap;
                    if (udec is Map) {
                      if (udec.containsKey('user') && udec['user'] is Map)
                        userMap = Map<String, dynamic>.from(udec['user']);
                      else if (udec.containsKey('data') && udec['data'] is Map)
                        userMap = Map<String, dynamic>.from(udec['data']);
                      else if (udec.containsKey('users') &&
                          udec['users'] is List &&
                          udec['users'].isNotEmpty) {
                        final first = udec['users'][0];
                        if (first is Map)
                          userMap = Map<String, dynamic>.from(first);
                      } else {
                        // maybe the map is the user itself
                        userMap = Map<String, dynamic>.from(udec);
                      }
                    } else if (udec is List &&
                        udec.isNotEmpty &&
                        udec[0] is Map) {
                      userMap = Map<String, dynamic>.from(udec[0]);
                    }

                    if (userMap != null) {
                      // Normalize common fields and append to bookingFound
                      final name =
                          (userMap['full_name'] ??
                                  userMap['name'] ??
                                  userMap['username'] ??
                                  userMap['user_name'] ??
                                  '')
                              .toString();
                      final profile =
                          (userMap['profile_pic_url'] ??
                                  userMap['profile'] ??
                                  userMap['avatar'] ??
                                  userMap['image'] ??
                                  '')
                              .toString();
                      bookingFound.add({
                        'full_name': name,
                        'profile_pic_url': profile,
                        'user_id': uid,
                      });
                      break; // stop trying other user endpoints for this uid
                    }
                  } catch (_) {}
                }
              } catch (_) {}
            }
          }
          final normalized =
              bookingFound.map<Map<String, dynamic>>((p) {
                final name =
                    (p['full_name'] ??
                            p['student_name'] ??
                            p['name'] ??
                            p['user_name'] ??
                            '')
                        .toString();
                final profile =
                    (p['profile_pic_url'] ??
                            p['profile'] ??
                            p['avatar'] ??
                            p['profile_pic'] ??
                            p['image'] ??
                            '')
                        .toString();
                return {'full_name': name, 'profile_pic_url': profile};
              }).toList();
          if (mounted) setState(() => participants = normalized);
        }
      }
    } catch (e) {
      // ignore
    }
  }

  Future<bool> _reportJoin() async {
    setState(() => _joining = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('jwt_token') ?? '';
      final env = dotenv.env['API_BASE_URL'];
      final base = env != null && env.isNotEmpty ? env : 'http://10.0.2.2:3000';
      final url = '$base/api/session/${widget.sessionId}/participant';
      final resp = await http.post(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          if (token.isNotEmpty) 'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'present': true}),
      );
      if (resp.statusCode == 200 || resp.statusCode == 201) {
        await _fetchParticipants();
        return true;
      } else {
        print('reportJoin failed: ${resp.statusCode} ${resp.body}');
      }
    } catch (e) {
      print('reportJoin error: $e');
    } finally {
      if (mounted) setState(() => _joining = false);
    }
    return false;
  }

  Future<void> _reportLeave() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('jwt_token') ?? '';
      final env = dotenv.env['API_BASE_URL'];
      final base = env != null && env.isNotEmpty ? env : 'http://10.0.2.2:3000';
      final url = '$base/api/session/${widget.sessionId}/participant';
      await http.patch(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          if (token.isNotEmpty) 'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'present': false}),
      );
    } catch (e) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            // Top bar with exit
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const SizedBox(width: 48),
                  Text(
                    widget.sessionTitle,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.exit_to_app, color: Colors.white),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // Tutor info
            CircleAvatar(
              radius: 48,
              backgroundImage: _resolveImageProvider(_tutorProfileUrlState),
              backgroundColor: Colors.grey[200],
            ),
            const SizedBox(height: 8),
            Text(
              _tutorNameState,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),

            // Students strip
            SizedBox(
              height: 90,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                itemCount:
                    (participants.isNotEmpty)
                        ? participants.length
                        : widget.students.length,
                itemBuilder: (ctx, idx) {
                  final s =
                      (participants.isNotEmpty)
                          ? participants[idx]
                          : widget.students[idx];
                  final name = (s['full_name'] ?? s['name'] ?? '').toString();
                  final profile =
                      (s['profile_pic_url'] ??
                              s['profile'] ??
                              s['profile_pic_url'] ??
                              '')
                          .toString();
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8.0),
                    child: Column(
                      children: [
                        CircleAvatar(
                          radius: 28,
                          backgroundImage: _resolveImageProvider(profile),
                        ),
                        const SizedBox(height: 6),
                        SizedBox(
                          width: 64,
                          child: Text(
                            name,
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: 12),

            // Topic title
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Topic: ${_topicTitle.isNotEmpty ? _topicTitle : 'Topic not specified'}',
                  style: const TextStyle(color: Colors.white70),
                ),
              ),
            ),

            const SizedBox(height: 8),

            // Description card
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.orange,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  _topicDescription,
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            ),

            const Spacer(),

            // Time and Join button
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 16.0,
                vertical: 12,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Time: ${widget.timeLabel}',
                    style: const TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed:
                        _joining
                            ? null
                            : () async {
                              bool ok = false;
                              try {
                                ok = await _reportJoin();
                              } catch (e) {
                                // ensure any unexpected error doesn't block navigation
                                print('Unexpected error reporting join: $e');
                              }

                              if (!ok) {
                                // Inform user but allow them to proceed to the call.
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Failed to report join to server — proceeding to call',
                                    ),
                                  ),
                                );
                              }

                              // Navigate to video call even if reporting join failed.
                              final prefs =
                                  await SharedPreferences.getInstance();
                              final currentFullName =
                                  prefs.getString('full_name') ?? '';
                              // Resolve current user id from multiple possible stored keys or JSON blobs
                              String resolveCurrentUserId() {
                                final candidates = [
                                  prefs.getString('user_id'),
                                  prefs.getString('userId'),
                                  prefs.getString('student_id_no'),
                                  prefs.getString('student_id'),
                                  prefs.getString('id'),
                                  prefs.getString('uid'),
                                ];
                                for (final c in candidates) {
                                  if (c != null &&
                                      c.toString().trim().isNotEmpty)
                                    return c.toString().trim();
                                }
                                // Try parsing stored JSON blobs
                                for (final key in ['user', 'profile']) {
                                  final raw = prefs.getString(key);
                                  if (raw == null || raw.isEmpty) continue;
                                  try {
                                    final decoded = jsonDecode(raw);
                                    if (decoded is Map) {
                                      final idVal =
                                          (decoded['id'] ??
                                                  decoded['user_id'] ??
                                                  decoded['student_id'] ??
                                                  decoded['uid'])
                                              ?.toString();
                                      if (idVal != null &&
                                          idVal.trim().isNotEmpty)
                                        return idVal.trim();
                                    }
                                  } catch (_) {}
                                }
                                return '';
                              }

                              final currentUserId = resolveCurrentUserId();
                              final isTutorOwner =
                                  (widget.tutorId != null &&
                                      widget.tutorId!.isNotEmpty &&
                                      currentUserId.isNotEmpty &&
                                      currentUserId ==
                                          widget.tutorId!.toString().trim());

                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder:
                                      (_) => TutorVideoCallScreen(
                                        sessionId: widget.sessionId,
                                        sessionTitle: widget.sessionTitle,
                                        tutorName: widget.tutorName,
                                        tutorProfileUrl: widget.tutorProfileUrl,
                                        currentUserName: currentFullName,
                                        participants: participants,
                                        requestModerator: isTutorOwner,
                                        tutorId: widget.tutorId,
                                      ),
                                ),
                              );

                              // Attempt to mark leave; don't block UI on failure.
                              _reportLeave();
                            },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(32),
                      ),
                    ),
                    child:
                        _joining
                            ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                            : const Text(
                              'Join Call',
                              style: TextStyle(fontSize: 18),
                            ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
