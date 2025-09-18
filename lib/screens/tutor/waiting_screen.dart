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

    return WaitingScreen(
      sessionId: data['sessionId'].toString(),
      sessionTitle: data['sessionTitle'] ?? '',
      tutorName: tutor['full_name'] ?? '',
      tutorProfileUrl: tutor['profile_pic_url'] ?? '',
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
    _fetchParticipants();
    _fetchAvailableTime();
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
        if (mounted)
          setState(() {
            if (tTitle is String && tTitle.isNotEmpty) _topicTitle = tTitle;
            if (tDesc is String && tDesc.isNotEmpty) _topicDescription = tDesc;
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
      final url = '$base/api/session/${widget.sessionId}/participants';
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('jwt_token') ?? '';
      final resp = await http.get(
        Uri.parse(url),
        headers: {if (token.isNotEmpty) 'Authorization': 'Bearer $token'},
      );
      if (resp.statusCode == 200) {
        final decoded = jsonDecode(resp.body);
        if (decoded is Map && decoded['participants'] is List) {
          if (mounted)
            setState(
              () =>
                  participants = List<Map<String, dynamic>>.from(
                    decoded['participants'],
                  ),
            );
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
              backgroundImage: _resolveImageProvider(widget.tutorProfileUrl),
              backgroundColor: Colors.grey[200],
            ),
            const SizedBox(height: 8),
            Text(
              widget.tutorName,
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
                itemCount: widget.students.length,
                itemBuilder: (ctx, idx) {
                  final s = widget.students[idx];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8.0),
                    child: Column(
                      children: [
                        CircleAvatar(
                          radius: 28,
                          backgroundImage: _resolveImageProvider(s['profile']),
                        ),
                        const SizedBox(height: 6),
                        SizedBox(
                          width: 64,
                          child: Text(
                            s['name'] ?? '',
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
