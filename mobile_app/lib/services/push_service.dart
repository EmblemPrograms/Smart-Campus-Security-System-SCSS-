import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import '../utils/constants.dart';

/// Handles Firebase Cloud Messaging: permission, topic subscription and saving
/// the device token. The admin dashboard broadcasts to the [broadcastTopic],
/// so every app device that subscribes receives the push.
class PushService {
  PushService._();
  static final PushService instance = PushService._();

  static const String broadcastTopic = 'broadcasts';
  static const String securityTopic = 'security_alerts';

  // Lazy so merely referencing PushService.instance never touches Firebase
  // (e.g. in widget tests where Firebase is not initialised).
  FirebaseMessaging get _messaging => FirebaseMessaging.instance;

  /// Subscribe security officers/admins to the emergency alert topic so SOS
  /// relays reach their phones.
  Future<void> subscribeToSecurityAlerts() async {
    try {
      await _messaging.subscribeToTopic(securityTopic);
    } catch (_) {}
  }

  /// Ensure a student/staff device is NOT on the officer topic.
  Future<void> unsubscribeFromSecurityAlerts() async {
    try {
      await _messaging.unsubscribeFromTopic(securityTopic);
    } catch (_) {}
  }

  /// Request permission, set foreground options and subscribe to the broadcast
  /// topic. Safe to call once at startup. No-ops gracefully on failure.
  Future<void> initialize() async {
    try {
      await _messaging.requestPermission(alert: true, badge: true, sound: true);
      await _messaging.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );
      await _messaging.subscribeToTopic(broadcastTopic);
    } catch (_) {
      // Push is best-effort; ignore failures (e.g. no Play Services).
    }
  }

  /// Persist the device's FCM token on the user's profile so the Security Unit
  /// can also target individuals, and keep it fresh on refresh.
  Future<void> saveToken(String uid) async {
    if (uid.isEmpty) return;
    try {
      final DocumentReference<Map<String, dynamic>> doc =
          FirebaseFirestore.instance.collection(Collections.users).doc(uid);
      final String? token = await _messaging.getToken();
      if (token != null) {
        await doc.set(<String, dynamic>{'fcmToken': token}, SetOptions(merge: true));
      }
      _messaging.onTokenRefresh.listen((String t) {
        doc.set(<String, dynamic>{'fcmToken': t}, SetOptions(merge: true));
      });
    } catch (_) {
      // Ignore — token persistence is non-critical.
    }
  }
}
