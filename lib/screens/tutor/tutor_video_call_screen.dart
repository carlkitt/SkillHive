import 'package:flutter/material.dart';
import 'package:jitsi_meet_wrapper/jitsi_meet_wrapper.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:skillhive/utils/profile_notifier.dart';
import 'package:flutter/foundation.dart';

Future<void> _requestPermissions() async {
  await Permission.camera.request();
  await Permission.microphone.request();
}

class TutorVideoCallScreen extends StatefulWidget {
  final String sessionId;
  final String? sessionTitle;
  final String? tutorName;
  final String? tutorProfileUrl;
  final String? currentUserName;
  final List<Map<String, dynamic>> participants;
  final bool
  requestModerator; // when true, attempt to obtain a moderator token from backend
  final String? tutorId;

  const TutorVideoCallScreen({
    Key? key,
    required this.sessionId,
    this.sessionTitle,
    this.tutorName,
    this.tutorProfileUrl,
    this.currentUserName,
    this.participants = const [],
    this.requestModerator = false,
    this.tutorId,
  }) : super(key: key);

  @override
  State<TutorVideoCallScreen> createState() => _TutorVideoCallScreenState();
}

class _TutorVideoCallScreenState extends State<TutorVideoCallScreen> {
  bool micOn = true;
  bool camOn = true;
  String currentUserName = '';

  // Tutor info (populated from current logged-in user where possible)
  Map<String, dynamic> tutor = {
    'name': 'You',
    'profile': 'assets/images/profile_tutor.png', // fallback asset
    'badge': Icons.star,
    'color': Colors.yellow,
    'online': true,
    'muted': false,
  };
  final List<Map<String, dynamic>> learners = [
    {
      'name': 'John',
      'profile':
          'assets/images/profile_student1.png', // Replace with actual asset
      'badge': Icons.emoji_events,
      'color': Colors.blue,
      'online': true,
      'muted': true,
    },
    {
      'name': 'Jane',
      'profile': 'assets/images/profile_student2.png',
      'badge': Icons.emoji_events,
      'color': Colors.green,
      'online': true,
      'muted': false,
    },
    {
      'name': 'Alex',
      'profile': 'assets/images/profile_student3.png',
      'badge': Icons.emoji_events,
      'color': Colors.purple,
      'online': false,
      'muted': true,
    },
  ];

  @override
  void initState() {
    super.initState();
    // Initialize tutor and participants from passed-in data when available.
    try {
      if (widget.tutorName != null && widget.tutorName!.isNotEmpty) {
        tutor['name'] = widget.tutorName!;
      }
      if (widget.tutorProfileUrl != null &&
          widget.tutorProfileUrl!.isNotEmpty) {
        tutor['profile'] = widget.tutorProfileUrl!;
      }
    } catch (_) {}

    if (widget.participants.isNotEmpty) {
      // Convert incoming participants to the learners list shape where possible.
      try {
        learners.clear();
        for (final p in widget.participants) {
          learners.add({
            'name': p['name'] ?? p['full_name'] ?? 'Student',
            'profile': p['profile'] ?? p['profile_pic_url'] ?? '',
            'badge': Icons.emoji_events,
            'color': Colors.blue,
            'online': p['online'] ?? true,
            'muted': p['muted'] ?? false,
          });
        }
      } catch (_) {}
    }

    // Request permissions, then load current user (for display name) and join meeting.
    _requestPermissions().then((_) async {
      await _loadCurrentUser();
      _joinMeeting();
    });
  }

  Future<void> _loadCurrentUser() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('user_id');
      if (userId == null || userId.isEmpty) return;

      final apiBase = dotenv.env['API_BASE_URL'] ?? 'http://localhost:3000';
      final uri = Uri.parse('$apiBase/api/user/$userId');
      final resp = await http.get(uri);
      if (resp.statusCode != 200) return;
      final decoded = jsonDecode(resp.body);
      // backend returns { user: { ... } } or a raw user object
      final user =
          decoded is Map && decoded.containsKey('user')
              ? decoded['user']
              : decoded;
      if (user == null) return;

      final name =
          (user['full_name'] ?? user['fullname'] ?? user['username'] ?? '')
              .toString();
      final profile =
          (user['profile_pic_url'] ??
                  user['profile_pic'] ??
                  user['profile_picture'] ??
                  '')
              .toString();

      setState(() {
        // store the logged-in user's name for use as the meeting display name
        if (name.isNotEmpty) currentUserName = name;
        // only override tutor display if tutor info is missing
        if ((tutor['name'] == null ||
                (tutor['name'] is String &&
                    (tutor['name'] as String).isEmpty)) &&
            name.isNotEmpty)
          tutor['name'] = name;
        if (profile.isNotEmpty &&
            (tutor['profile'] == null ||
                (tutor['profile'] is String &&
                    (tutor['profile'] as String).isEmpty)))
          tutor['profile'] = profile;
      });
      // Initialize global profile notifier so other widgets update instantly
      try {
        if (profile.isNotEmpty) ProfileNotifier.notify(profile);
      } catch (_) {}
    } catch (e) {
      // Non-fatal: keep defaults
      print('Failed to load current user for video call: $e');
    }
  }

  /// Try to request a moderator JWT/token from the backend for the given room.
  /// The backend should validate the caller and issue a Jitsi JWT that sets the
  /// user's moderator role. This function is permissive and returns null on any
  /// failure so the meeting still starts without moderator privileges.
  Future<String?> _fetchModeratorToken(String room) async {
    try {
      final apiBase = dotenv.env['API_BASE_URL'] ?? 'http://10.0.2.2:3000';
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('jwt_token') ?? '';

      // Build candidate URLs. Prefer the tutor-specific endpoint when tutorId is available.
      final candidates = <String>[];
      final tutorId = widget.tutorId?.toString().trim() ?? '';
      if (tutorId.isNotEmpty) {
        candidates.add(
          '$apiBase/api/jitsi/moderator-token?room=${Uri.encodeComponent(room)}&tutor_id=${Uri.encodeComponent(tutorId)}',
        );
      }
      candidates.add(
        '$apiBase/api/jitsi/moderator-token?room=${Uri.encodeComponent(room)}',
      );
      candidates.add(
        '$apiBase/api/jitsi/token?room=${Uri.encodeComponent(room)}&role=moderator',
      );

      for (final url in candidates) {
        try {
          if (kDebugMode) print('Trying moderator token URL: $url');
          final resp = await http.get(
            Uri.parse(url),
            headers: {if (token.isNotEmpty) 'Authorization': 'Bearer $token'},
          );
          if (kDebugMode) print('Moderator token URL -> ${resp.statusCode}');
          if (resp.statusCode != 200) continue;
          final dec = jsonDecode(resp.body);
          if (dec is Map) {
            final t =
                (dec['token'] ??
                        dec['jwt'] ??
                        dec['access'] ??
                        dec['tokenValue'])
                    ?.toString();
            if (t != null && t.isNotEmpty) return t;
          } else if (dec is String && dec.isNotEmpty) {
            return dec;
          }
        } catch (e) {
          if (kDebugMode)
            print('Failed to fetch moderator token from $url: $e');
          // try next candidate
        }
      }
    } catch (e) {
      if (kDebugMode) print('fetchModeratorToken error: $e');
    }
    return null;
  }

  void _joinMeeting() async {
    // Derive a room name from session title or id to allow per-session rooms.
    final raw =
        (widget.sessionTitle != null && widget.sessionTitle!.isNotEmpty)
            ? widget.sessionTitle!
            : widget.sessionId;
    // sanitize: remove spaces and non-alphanumerics, keep it reasonably short
    final sanitized = raw.replaceAll(RegExp(r'[^A-Za-z0-9]'), '').toLowerCase();
    final room = 'skillhive_${sanitized}';

    final displayName =
        (currentUserName.isNotEmpty)
            ? currentUserName
            : (tutor['name'] ?? 'You');
    String? moderatorToken;
    if (widget.requestModerator == true) {
      try {
        moderatorToken = await _fetchModeratorToken(room);
      } catch (_) {
        moderatorToken = null;
      }
    }

    // DEBUG: log and surface whether we received a moderator token.
    if (kDebugMode)
      print(
        'Joining room="$room" as "$displayName" moderatorToken=${moderatorToken ?? '<none>'}',
      );
    // Show brief debug SnackBar in debug mode so you can see token status on device/emulator
    if (kDebugMode && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            moderatorToken != null
                ? 'Moderator token obtained — joining as moderator'
                : 'No moderator token — joining as regular participant',
          ),
          duration: const Duration(seconds: 3),
        ),
      );
    }

    // Build meeting options, include token if available so the server can mark
    // this user as moderator for the room.
    final jitsiServer = dotenv.env['JITSI_SERVER_URL'] ?? 'https://localhost:9443';
    final fullRoomUrl = '$jitsiServer/$room';

    final options = JitsiMeetingOptions(
      roomNameOrUrl: fullRoomUrl,
      userDisplayName: displayName,
      isAudioMuted: !micOn,
      isVideoMuted: !camOn,
      // pass token/jwt if fetched; JitsiMeetWrapper will forward to Jitsi
      // (backend must issue a proper JWT that grants moderator role).
      token: moderatorToken,
    );
    try {
      JitsiMeetWrapper.joinMeeting(options: options);
    } catch (e) {
      print('Failed to join Jitsi meeting: $e');
    }
  }

  void _toggleMic() {
    setState(() {
      micOn = !micOn;
    });
    JitsiMeetWrapper.setAudioMuted(!micOn);
  }

  void _toggleCam() {
    setState(() {
      camOn = !camOn;
    });
    // JitsiMeetWrapper.setVideoMuted(!camOn); // Method does not exist in the plugin
  }

  @override
  Widget build(BuildContext context) {
    // The Jitsi Meet plugin launches its own native UI, so nothing is needed here.
    return const SizedBox.shrink();
  }

  Widget _muteStatusIcon(bool muted) {
    return CircleAvatar(
      radius: 14,
      backgroundColor: Colors.black87,
      child: Icon(
        muted ? Icons.mic_off : Icons.mic,
        color: muted ? Colors.red : Colors.green,
        size: 16,
      ),
    );
  }

  Widget _toolbarButton({
    required IconData icon,
    Color color = Colors.white,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          color: Colors.black54,
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: color, size: 28),
      ),
    );
  }
}
