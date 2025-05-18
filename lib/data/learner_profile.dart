import 'package:flutter/foundation.dart';

class LearnerProfile extends ChangeNotifier {
  int level = 3;
  int exp = 120;
  int expMax = 200;
  int points = 500;

  void setPoints(int value) {
    points = value;
    notifyListeners();
  }

  void addPoints(int value) {
    points += value;
    notifyListeners();
  }

  void subtractPoints(int value) {
    points -= value;
    notifyListeners();
  }

  // Add similar setters for level/exp if needed
}

// Singleton instance for app-wide access
final learnerProfile = LearnerProfile();

// Centralized learner profile assets
const String learnerProfilePicture =
    'assets/images/learner/profile/profile_pic.png';
const String learnerProfileBorder =
    'assets/images/learner/borders/profile_border.png';
const String learnerBadge = 'assets/images/learner/badges/badge.png';
