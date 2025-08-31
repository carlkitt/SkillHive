import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:skillhive/widgets/remote_asset.dart';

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
                  RemoteAsset(
                    imagePath,
                    width: 50,
                    height: 50,
                    backendBase:
                        dotenv.env['API_BASE_URL'] ?? 'http://localhost:3000',
                  ),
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
              // Circular owned badge at top-left
              Positioned(
                top: 8,
                left: 8,
                child: Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: Colors.amber,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black26,
                        blurRadius: 4,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: const Icon(Icons.check, size: 16, color: Colors.white),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
