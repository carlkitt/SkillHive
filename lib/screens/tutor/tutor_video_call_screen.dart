import 'package:flutter/material.dart';
import 'package:jitsi_meet_wrapper/jitsi_meet_wrapper.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:skillhive/utils/profile_notifier.dart';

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

  const TutorVideoCallScreen({
    Key? key,
    required this.sessionId,
    this.sessionTitle,
    this.tutorName,
    this.tutorProfileUrl,
    this.currentUserName,
    this.participants = const [],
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

  void _joinMeeting() {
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
    final options = JitsiMeetingOptions(
      roomNameOrUrl: room,
      userDisplayName: displayName,
      isAudioMuted: !micOn,
      isVideoMuted: !camOn,
    );
    JitsiMeetWrapper.joinMeeting(options: options);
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

  // ...existing code...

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
