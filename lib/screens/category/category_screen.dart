import 'package:flutter/material.dart';

class CategoryScreen extends StatefulWidget {
  @override
  State<CategoryScreen> createState() => _CategoryScreenState();
}

class _CategoryScreenState extends State<CategoryScreen> {
  final List<Map<String, dynamic>> tutors = [
    {
      'name': 'Jenna Tangogo',
      'course': 'BS in Information Technology',
      'specialization': 'UI/UX, Graphic Design',
      'sessions': 10,
      'rating': 4.95,
      'profilePic':
          'assets/images/mainpage_pictures/place_holder.png', // <-- Fixed path
      'badge': Icons.verified, // Use your badge asset/icon
      'status': 'online', // 'online', 'in session', or null
      'skillPic': 'assets/images/mainpage_pictures/place_holder.png',
      'skillName': 'Graphic Design (Canva, Photoshop)',
    },
    // ...add more tutors as needed, sorted by sessions and rating
  ];

  void _showMenu() {
    showMenu(
      context: context,
      position: RelativeRect.fromLTRB(1000, 80, 10, 0),
      items: [
        PopupMenuItem(child: Text('Option 1')),
        PopupMenuItem(child: Text('Option 2')),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // Top bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  IconButton(
                    icon: Icon(Icons.arrow_back, color: Colors.black),
                    onPressed: () => Navigator.pop(context),
                  ),
                  Spacer(),
                  IconButton(
                    icon: Icon(
                      Icons.shopping_cart_outlined,
                      color: Colors.black,
                    ),
                    onPressed: () {
                      Navigator.pushNamed(context, '/hivecart');
                    },
                  ),
                  SizedBox(width: 4),
                  GestureDetector(
                    onTap: _showMenu,
                    child: Icon(Icons.more_vert, color: Colors.black),
                  ),
                ],
              ),
            ),
            Divider(height: 1, thickness: 1, color: Colors.grey[300]),
            // College image
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Image.asset(
                'assets/images/ccs_pic.png', // Replace with your asset
                height: 160,
                fit: BoxFit.contain,
              ),
            ),
            // College theme name and college name
            Column(
              children: [
                Text(
                  'CODE CAVERN',
                  style: TextStyle(
                    fontFamily: 'Times New Roman', // Match font
                    fontSize: 32,
                    color: Color(0xFF2A2FAF), // Match color
                    fontWeight: FontWeight.bold,
                    letterSpacing: 2,
                  ),
                ),
                Text(
                  'College of Computer Studies',
                  style: TextStyle(
                    fontFamily: 'Times New Roman',
                    fontSize: 16,
                    color: Colors.black87,
                  ),
                ),
              ],
            ),
            SizedBox(height: 8),
            Divider(height: 1, thickness: 1, color: Colors.grey[300]),
            // Category icon and name
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                children: [
                  Image.asset(
                    'assets/images/category.png', // Replace with your asset
                    height: 48,
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Creative & Design',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1,
                    ),
                  ),
                ],
              ),
            ),
            Divider(height: 1, thickness: 1, color: Colors.grey[300]),
            // Skill cards
            Expanded(
              child: ListView.separated(
                padding: EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                itemCount: tutors.length,
                separatorBuilder: (_, __) => SizedBox(height: 12),
                itemBuilder: (context, idx) {
                  final tutor = tutors[idx];
                  return Card(
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          // Tutor profile section
                          Column(
                            children: [
                              Stack(
                                children: [
                                  // Profile border
                                  Container(
                                    width: 68,
                                    height: 68,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color:
                                            Colors
                                                .blueAccent, // or your theme color
                                        width: 3,
                                      ),
                                    ),
                                    child: CircleAvatar(
                                      radius: 32,
                                      backgroundColor: Colors.grey[300],
                                      backgroundImage: AssetImage(
                                        tutor['profilePic'],
                                      ),
                                    ),
                                  ),
                                  // Badge
                                  Positioned(
                                    top: 0,
                                    right: 0,
                                    child: CircleAvatar(
                                      radius: 12,
                                      backgroundColor: Colors.white,
                                      child: Icon(
                                        tutor['badge'],
                                        color: Colors.amber,
                                        size: 18,
                                      ),
                                    ),
                                  ),
                                  // Status
                                  if (tutor['status'] == 'online' ||
                                      tutor['status'] == 'in session')
                                    Positioned(
                                      bottom: 0,
                                      right: 0,
                                      child: Container(
                                        padding: EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color:
                                              tutor['status'] == 'online'
                                                  ? Colors.green
                                                  : Colors.orange,
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                        ),
                                        child: Text(
                                          tutor['status'] == 'online'
                                              ? 'Online'
                                              : 'In Session',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              SizedBox(height: 6),
                              Text(
                                tutor['name'],
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                tutor['course'],
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.black54,
                                ),
                                textAlign: TextAlign.center,
                              ),
                              Text(
                                tutor['specialization'],
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.black54,
                                ),
                                textAlign: TextAlign.center,
                              ),
                              SizedBox(height: 4),
                              Row(
                                children: [
                                  Text(
                                    '${tutor['sessions']}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                  SizedBox(width: 2),
                                  Text(
                                    'Sessions Completed',
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: Colors.black54,
                                    ),
                                  ),
                                ],
                              ),
                              Row(
                                children: [
                                  Icon(
                                    Icons.hive,
                                    color: Colors.amber,
                                    size: 16,
                                  ),
                                  SizedBox(width: 2),
                                  Text(
                                    tutor['rating'].toStringAsFixed(2),
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          // Vertical divider
                          Container(
                            margin: EdgeInsets.symmetric(horizontal: 16),
                            width: 1,
                            height: 90,
                            color: Colors.grey[300],
                          ),
                          // Skill section
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Image.asset(
                                  tutor['skillPic'],
                                  height: 64, // Increased from 48 to 64
                                  width: 64, // Increased from 48 to 64
                                  fit: BoxFit.cover,
                                ),
                                SizedBox(height: 8),
                                Text(
                                  tutor['skillName'],
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
