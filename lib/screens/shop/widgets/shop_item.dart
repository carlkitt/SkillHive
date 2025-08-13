import 'package:flutter/material.dart';

class ShopItem extends StatelessWidget {
  final String title;
  final String points;
  final int? level;
  final String imagePath;
  final int userLevel;
  final VoidCallback onTap;
  final bool owned;

  const ShopItem({
    Key? key,
    required this.title,
    required this.points,
    this.level,
    required this.imagePath,
    required this.userLevel,
    required this.onTap,
    this.owned = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final isUnlocked = level == null ? true : userLevel >= level!;

    return GestureDetector(
      onTap: (isUnlocked && !owned) ? onTap : null,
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
        child: Stack(
          alignment: Alignment.center,
          children: [
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Image.asset(imagePath, width: 50, height: 50),
                  const SizedBox(height: 8),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    points,
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                  const SizedBox(height: 4),
                  if (level != null)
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
            if (owned)
              Positioned(
                top: 8,
                left: 0,
                right: 0,
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.blue,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'Owned',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
