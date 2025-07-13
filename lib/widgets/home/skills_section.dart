import 'package:flutter/material.dart';
import 'package:skillhive/data/mock_data.dart';

class SkillsSection extends StatelessWidget {
  const SkillsSection({super.key});

  @override
  Widget build(BuildContext context) {
    // Import mock data

    final List<Map<String, dynamic>> skills = [
      {
        'title': 'C++ Problem Solving',
        'price': '₱100',
        'tutor': 'Juan Deguzman',
        'tutorId': 'tutor1',
        'sessionId': 'session1',
        'image': 'assets/images/mainpage_pictures/place_holder.png',
      },
      {
        'title': 'Java Fundamentals',
        'price': '₱100',
        'tutor': 'Miguel Santos', // Use mockTutor2's fullname
        'tutorId': 'tutor2',
        'sessionId': 'session2',
        'image': 'assets/images/mainpage_pictures/place_holder.png',
      },
      {
        'title': 'SQL and Database Development',
        'price': '₱100',
        'tutor': 'Juan Deguzman',
        'tutorId': 'tutor1',
        'sessionId': 'session3',
        'image': 'assets/images/mainpage_pictures/place_holder.png',
      },
      {
        'title': 'PHP Backend Development',
        'price': '₱100',
        'tutor': 'Juan Deguzman',
        'tutorId': 'tutor1',
        'sessionId': 'session4',
        'image': 'assets/images/mainpage_pictures/place_holder.png',
      },
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Skills',
            style: TextStyle(fontSize: 14, color: Colors.black),
          ),
          const SizedBox(height: 10),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
              childAspectRatio: 0.75,
            ),
            itemCount: skills.length,
            itemBuilder: (context, index) {
              final skill = skills[index];
              return _buildSkillCard(
                context,
                skill['title']!,
                skill['price']!,
                skill['tutor']!,
                skill['image']!,
                skill['tutorId']!,
                skill['sessionId']!,
                () {
                  // Lookup Tutor and feedbacks by ID
                  final tutorId = skill['tutorId'];
                  final sessionId = skill['sessionId'];
                  final tutors = [
                    mockTutor,
                    mockTutor2,
                    mockTutor3,
                    mockTutor4,
                  ];
                  final selectedTutor = tutors.firstWhere(
                    (t) => t.id == tutorId,
                    orElse: () => mockTutor,
                  );
                  final selectedFeedbacks =
                      mockFeedbacks
                          .where(
                            (f) =>
                                f.tutorId == tutorId &&
                                f.sessionId == sessionId,
                          )
                          .toList();
                  Navigator.pushNamed(
                    context,
                    '/tutor_session',
                    arguments: {
                      'tutor': selectedTutor,
                      'sessionId': sessionId,
                      'feedbacks': selectedFeedbacks,
                    },
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSkillCard(
    BuildContext context,
    String title,
    String price,
    String tutor,
    String image,
    String tutorId,
    String sessionId,
    VoidCallback onTap,
  ) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        splashColor: Colors.yellow.withOpacity(0.3),
        child: Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 4,
          margin: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(12),
                    ),
                    image: DecorationImage(
                      image: AssetImage(image),
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8.0),
                child: Text(
                  price,
                  style: const TextStyle(color: Colors.green, fontSize: 12),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Row(
                  children: [
                    const CircleAvatar(
                      radius: 12,
                      backgroundColor: Colors.yellow,
                      child: Icon(Icons.person, size: 16, color: Colors.black),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        tutor,
                        style: const TextStyle(fontSize: 12),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
