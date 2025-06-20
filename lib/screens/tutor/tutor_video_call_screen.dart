import 'package:flutter/material.dart';
import 'package:jitsi_meet_wrapper/jitsi_meet_wrapper.dart';

class TutorVideoCallScreen extends StatefulWidget {
  const TutorVideoCallScreen({Key? key}) : super(key: key);

  @override
  State<TutorVideoCallScreen> createState() => _TutorVideoCallScreenState();
}

class _TutorVideoCallScreenState extends State<TutorVideoCallScreen> {
  bool micOn = true;
  bool camOn = true;

  // Mock tutor and learners
  final Map<String, dynamic> tutor = {
    'name': 'Juan Deguzman',
    'profile': 'assets/images/profile_tutor.png', // Replace with actual asset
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
    _joinMeeting();
  }

  void _joinMeeting() {
    final options = JitsiMeetingOptions(
      roomNameOrUrl: "SkillHiveJavaFundamentalsRoom",
      userDisplayName: tutor['name'],
      userAvatarUrl: tutor['profile'],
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

  @override
  void dispose() {
    // JitsiMeetWrapper.leaveMeeting(); // Method does not exist in the plugin
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            // Session title
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16.0),
              child: Text(
                'Java Fundamentals',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            // Tutor video (large) - JitsiMeetConferencing widget removed (not part of this plugin)
            Expanded(
              flex: 4,
              child: Stack(
                children: [
                  Container(
                    color: Colors.black26,
                    child: const Center(
                      child: Icon(
                        Icons.videocam,
                        color: Colors.white24,
                        size: 80,
                      ),
                    ),
                  ),
                  // Mute icon (bottom right)
                  Positioned(
                    bottom: 24,
                    right: 32,
                    child: _muteStatusIcon(tutor['muted'] ?? false),
                  ),
                ],
              ),
            ),
            // Student videos (small)
            SizedBox(
              height: 100,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
                itemCount: learners.length,
                separatorBuilder: (_, __) => const SizedBox(width: 16),
                itemBuilder: (context, i) {
                  final l = learners[i];
                  return Stack(
                    children: [
                      Container(
                        width: 90,
                        height: 90,
                        decoration: BoxDecoration(
                          color: Colors.grey[300],
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Center(
                          child: Icon(
                            Icons.person,
                            size: 48,
                            color: Colors.black38,
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: 8,
                        right: 8,
                        child: _muteStatusIcon(l['muted'] ?? false),
                      ),
                    ],
                  );
                },
              ),
            ),
            // Tutor profile
            Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 4),
              child: Column(
                children: [
                  Stack(
                    children: [
                      CircleAvatar(
                        radius: 38,
                        backgroundColor: tutor['color'],
                        child: const CircleAvatar(
                          radius: 34,
                          backgroundColor: Colors.white,
                          child: Icon(
                            Icons.person,
                            size: 40,
                            color: Colors.black38,
                          ),
                        ),
                      ),
                      // Badge (top right)
                      Positioned(
                        top: 0,
                        right: 0,
                        child: CircleAvatar(
                          radius: 14,
                          backgroundColor: Colors.white,
                          child: Icon(
                            tutor['badge'],
                            color: Colors.amber,
                            size: 18,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    tutor['name'],
                    style: const TextStyle(color: Colors.white, fontSize: 16),
                  ),
                ],
              ),
            ),
            // Student profiles
            SizedBox(
              height: 80,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 24),
                itemCount: learners.length,
                separatorBuilder: (_, __) => const SizedBox(width: 16),
                itemBuilder: (context, i) {
                  final l = learners[i];
                  return Column(
                    children: [
                      Stack(
                        children: [
                          CircleAvatar(
                            radius: 28,
                            backgroundColor: l['color'],
                            child: const CircleAvatar(
                              radius: 24,
                              backgroundColor: Colors.white,
                              child: Icon(
                                Icons.person,
                                size: 28,
                                color: Colors.black38,
                              ),
                            ),
                          ),
                          // Badge (top right)
                          Positioned(
                            top: 0,
                            right: 0,
                            child: CircleAvatar(
                              radius: 10,
                              backgroundColor: Colors.white,
                              child: Icon(
                                l['badge'],
                                color: Colors.blue,
                                size: 14,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        l['name'],
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
            // Toolbar
            Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _toolbarButton(
                    icon: camOn ? Icons.videocam : Icons.videocam_off,
                    onTap: _toggleCam,
                  ),
                  _toolbarButton(
                    icon: micOn ? Icons.mic : Icons.mic_off,
                    onTap: _toggleMic,
                  ),
                  _toolbarButton(icon: Icons.chat_bubble_outline, onTap: () {}),
                  _toolbarButton(
                    icon: Icons.call_end,
                    color: Colors.red,
                    onTap: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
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
