import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/app_notification.dart';
import '../utils/constants.dart';

/// Abstraction over notification retrieval. In production this is backed by
/// Firestore (`notifications`) with delivery via Firebase Cloud Messaging.
abstract class NotificationService {
  factory NotificationService.create() => AppConfig.useFirebase
      ? FirebaseNotificationService()
      : DemoNotificationService();

  Stream<List<AppNotification>> watch(String userId);
}

/// Streams the shared `notifications` collection (announcements/alerts the
/// Security Unit broadcasts from the dashboard), newest first.
class FirebaseNotificationService implements NotificationService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  @override
  Stream<List<AppNotification>> watch(String userId) {
    return _db
        .collection(Collections.notifications)
        .orderBy('createdAt', descending: true)
        .limit(50)
        .snapshots()
        .map((QuerySnapshot<Map<String, dynamic>> snap) => snap.docs
            .map((QueryDocumentSnapshot<Map<String, dynamic>> d) =>
                AppNotification.fromMap(d.id, d.data()))
            .toList());
  }
}

/// In-memory notifications for demo mode.
class DemoNotificationService implements NotificationService {
  DemoNotificationService() {
    _items.addAll(_seed());
  }

  final List<AppNotification> _items = <AppNotification>[];

  @override
  Stream<List<AppNotification>> watch(String userId) async* {
    yield List<AppNotification>.unmodifiable(_items);
  }

  List<AppNotification> _seed() {
    final DateTime now = DateTime.now();
    return <AppNotification>[
      AppNotification(
        id: 'n1',
        title: 'Report Received',
        body: 'Your report about a theft in the Main Library has been received.',
        type: NotificationType.reportReceived,
        createdAt: now.subtract(const Duration(hours: 5)),
      ),
      AppNotification(
        id: 'n2',
        title: 'Report Under Investigation',
        body: 'An officer has been assigned to your library theft report.',
        type: NotificationType.underInvestigation,
        createdAt: now.subtract(const Duration(hours: 4)),
      ),
      AppNotification(
        id: 'n3',
        title: 'Security Alert',
        body: 'Increased patrols around Hostel B tonight. Stay alert and report anything unusual.',
        type: NotificationType.securityAlert,
        createdAt: now.subtract(const Duration(days: 1)),
      ),
      AppNotification(
        id: 'n4',
        title: 'Campus Announcement',
        body: 'The Security Unit hotline is now available 24/7. Save it on your phone.',
        type: NotificationType.announcement,
        createdAt: now.subtract(const Duration(days: 3)),
      ),
    ];
  }
}
