import 'package:flutter/material.dart';

class ShopItem extends StatelessWidget {
  final String title;
  final String points;
  final int level;
  final String imagePath;
  final int userLevel;
  final VoidCallback onTap;

  const ShopItem({
    Key? key,
    required this.title,
    required this.points,
    required this.level,
    required this.imagePath,
    required this.userLevel,
    required this.onTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final isUnlocked = userLevel >= level;

    return GestureDetector(
      onTap: isUnlocked ? onTap : null,
      child: Container(
        width: 120,
        margin: const EdgeInsets.only(right: 16),
        decoration: BoxDecoration(
          color: isUnlocked ? Colors.white : Colors.grey[300],
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black12,
              blurRadius: 4,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset(imagePath, width: 50, height: 50),
            const SizedBox(height: 8),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              points,
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 4),
            Text(
              'Lvl $level',
              style: TextStyle(
                fontSize: 12,
                color: isUnlocked ? Colors.green : Colors.red,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
