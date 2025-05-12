import 'package:flutter/material.dart';

void handleItemTap(
  BuildContext context,
  String itemName,
  int requiredLevel,
  int userLevel,
) {
  if (userLevel >= requiredLevel) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Item Purchased'),
          content: Text('You purchased $itemName.'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: const Text('OK'),
            ),
          ],
        );
      },
    );
  } else {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Level Too Low'),
          content: Text(
            'You need to be at least level $requiredLevel to purchase $itemName.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: const Text('OK'),
            ),
          ],
        );
      },
    );
  }
}
