import 'package:flutter/foundation.dart';

// Global notifier for profile picture URL updates. Other widgets can listen to
// `ProfileNotifier.profilePic` to update UI immediately when a new avatar is uploaded.
class ProfileNotifier {
  static final ValueNotifier<String?> profilePic = ValueNotifier<String?>(null);
  // Notifier for active profile border URL
  static final ValueNotifier<String?> profileBorder = ValueNotifier<String?>(
    null,
  );

  static void notify(String? url) {
    profilePic.value = url;
  }

  static void notifyBorder(String? url) {
    profileBorder.value = url;
  }
}
