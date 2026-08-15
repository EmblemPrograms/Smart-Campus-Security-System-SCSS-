import 'package:flutter/foundation.dart';

import '../models/app_notification.dart';
import '../services/notification_service.dart';

/// Exposes the current user's notifications and unread count.
class NotificationProvider extends ChangeNotifier {
  NotificationProvider({NotificationService? service})
      : _service = service ?? NotificationService.create();

  final NotificationService _service;

  List<AppNotification> _items = <AppNotification>[];
  List<AppNotification> get items => _items;

  int get unreadCount => _items.where((AppNotification n) => !n.read).length;

  void bind(String userId) {
    _service.watch(userId).listen((List<AppNotification> data) {
      _items = data;
      notifyListeners();
    });
  }

  void markAllRead() {
    _items = _items.map((AppNotification n) => n.copyWith(read: true)).toList();
    notifyListeners();
  }
}
