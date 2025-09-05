import 'package:flutter/material.dart';
import 'package:skillhive/services/notification_service.dart';

class NotificationCountProvider extends ChangeNotifier {
  int _count = 0;
  int get count => _count;

  NotificationCountProvider() {
    // initial refresh
    refresh();
  }

  Future<void> refresh() async {
    try {
      final list = await NotificationService.fetchNotifications();
      final unread =
          list
              .where(
                (n) =>
                    (n['is_read'] == 0 ||
                        n['is_read'] == '0' ||
                        n['is_read'] == false),
              )
              .length;
      _count = unread;
      notifyListeners();
    } catch (e) {
      // ignore errors
    }
  }
}
