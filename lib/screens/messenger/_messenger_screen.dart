import 'package:flutter/material.dart';
import 'package:skillhive/data/mock_messenger_chats.dart'; // <-- Import the mock data

class MessengerScreen extends StatelessWidget {
  const MessengerScreen({Key? key}) : super(key: key);

  Color? _statusColor(String? status) {
    if (status == 'online') return Colors.green;
    if (status == 'in_session') return Colors.orange;
    return Colors.grey;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFCF8ED),
      body: Column(
        children: [
          Container(
            color: Colors.amber[700],
            padding: const EdgeInsets.only(
              top: 40,
              left: 8,
              right: 8,
              bottom: 8,
            ),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back, color: Colors.black),
                  onPressed: () => Navigator.pop(context),
                ),
                const SizedBox(width: 4),
                const Text(
                  'HiveChat',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, thickness: 1),
          Expanded(
            child: ListView.separated(
              itemCount: mockMessengerChats.length,
              separatorBuilder: (_, __) => const SizedBox(height: 2),
              itemBuilder: (context, index) {
                final chat = mockMessengerChats[index];
                final lastMsgTime = chat['lastMessageTime'] as DateTime;
                return Container(
                  color: Colors.white,
                  child: Row(
                    children: [
                      // Profile section
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 8,
                        ),
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            // Draw profile pic first, then border on top
                            CircleAvatar(
                              radius: 24,
                              backgroundImage: AssetImage(chat['profilePic']),
                              backgroundColor: Colors.transparent,
                              onBackgroundImageError: (_, __) {
                                // Optionally handle error
                              },
                            ),
                            CircleAvatar(
                              radius: 28,
                              backgroundImage: AssetImage(
                                chat['profileBorder'],
                              ),
                              backgroundColor: Colors.transparent,
                            ),
                            Positioned(
                              top: 4,
                              right: 4,
                              child: Container(
                                width: 20,
                                height: 20,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  image: DecorationImage(
                                    image: AssetImage(chat['badge']),
                                    fit: BoxFit.contain,
                                  ),
                                ),
                              ),
                            ),
                            if (chat['status'] != null)
                              Positioned(
                                bottom: 4,
                                right: 4,
                                child: CircleAvatar(
                                  radius: 7,
                                  backgroundColor: Colors.white,
                                  child: CircleAvatar(
                                    radius: 5,
                                    backgroundColor: _statusColor(
                                      chat['status'],
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      // Vertical divider
                      Container(
                        width: 1,
                        height: 56,
                        color: Colors.grey[300],
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                      ),
                      // Name and message info
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: 8,
                            horizontal: 8,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                chat['name'],
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${chat['unread']} new message${chat['unread'] > 1 ? 's' : ''}',
                                style: const TextStyle(
                                  color: Colors.black87,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      // Vertical divider
                      Container(
                        width: 1,
                        height: 56,
                        color: Colors.grey[300],
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                      ),
                      // Time, day, month
                      Padding(
                        padding: const EdgeInsets.only(right: 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '${lastMsgTime.hour % 12 == 0 ? 12 : lastMsgTime.hour % 12}:${lastMsgTime.minute.toString().padLeft(2, '0')}'
                              '${lastMsgTime.hour >= 12 ? 'PM' : 'AM'}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            Text(
                              '${_weekday(lastMsgTime.weekday)}, ${_month(lastMsgTime.month)} ${lastMsgTime.day}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: Colors.black54,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

String _weekday(int weekday) {
  const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  return days[(weekday - 1) % 7];
}

String _month(int month) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return months[(month - 1) % 12];
}
