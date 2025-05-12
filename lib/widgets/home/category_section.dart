import 'package:flutter/material.dart';

class CategorySection extends StatelessWidget {
  const CategorySection({super.key});

  @override
  Widget build(BuildContext context) {
    final List<VoidCallback> categoryActions = [
      () => print('Navigate to Programming & Development'),
      () => print('Navigate to Creative & Design'),
      () => print('Navigate to Productivity & Tools'),
      () => print('Navigate to Career & Communication'),
    ];

    final List<Map<String, dynamic>> tutors = [
      {
        'name': 'Juan Deguzman',
        'category': 'Programming & Development',
        'image': 'assets/images/mainpage_pictures/profile_pic.png',
        'onTap': () => print('Tapped on Juan Deguzman'),
      },
      {
        'name': 'Maria Santos',
        'category': 'Creative & Design',
        'image': 'assets/images/mainpage_pictures/profile_pic.png',
        'onTap': () => print('Tapped on Maria Santos'),
      },
      {
        'name': 'Carlos Reyes',
        'category': 'Productivity & Tools',
        'image': 'assets/images/mainpage_pictures/profile_pic.png',
        'onTap': () => print('Tapped on Carlos Reyes'),
      },
      {
        'name': 'Anna Cruz',
        'category': 'Career & Communication',
        'image': 'assets/images/mainpage_pictures/profile_pic.png',
        'onTap': () => print('Tapped on Anna Cruz'),
      },
    ];

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.only(top: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(left: 12),
            child: Text(
              'Category',
              style: TextStyle(fontSize: 14, color: Colors.black),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 138,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              children: [
                _buildCategoryItem(
                  'assets/images/mainpage_pictures/pandg.png',
                  'Programming &\nDevelopment',
                  categoryActions[0],
                ),
                const SizedBox(width: 8),
                _buildCategoryItem(
                  'assets/images/mainpage_pictures/candd.png',
                  'Creative &\nDesign',
                  categoryActions[1],
                ),
                const SizedBox(width: 8),
                _buildCategoryItem(
                  'assets/images/mainpage_pictures/pandt.png',
                  'Productivity\n& Tools',
                  categoryActions[2],
                ),
                const SizedBox(width: 8),
                _buildCategoryItem(
                  'assets/images/mainpage_pictures/candc.png',
                  'Career &\nCommunication',
                  categoryActions[3],
                ),
              ],
            ),
          ),
          const Divider(thickness: 1.5, height: 20),
          const Padding(
            padding: EdgeInsets.only(left: 12),
            child: Text(
              'Featured Tutors for Every Category',
              style: TextStyle(fontSize: 14, color: Colors.black),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 138,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              itemCount: tutors.length,
              itemBuilder: (context, index) {
                final tutor = tutors[index];
                return _buildTutorCard(
                  tutor['name']!,
                  tutor['category']!,
                  tutor['image']!,
                  tutor['onTap'],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryItem(
    String imagePath,
    String title,
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: onTap,
      child: Column(
        children: [
          Image.asset(imagePath, width: 100, height: 100, fit: BoxFit.cover),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget _buildTutorCard(
    String name,
    String category,
    String imagePath,
    VoidCallback onTap,
  ) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: SizedBox(
        width: 120,
        child: InkWell(
          onTap: onTap,
          child: Column(
            children: [
              Image.asset(imagePath, width: 80, height: 80, fit: BoxFit.cover),
              const SizedBox(height: 8),
              Text(
                category,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
              Text(
                name,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 10, color: Colors.grey),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
