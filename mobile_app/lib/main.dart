import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'providers/auth_provider.dart';
import 'providers/notification_provider.dart';
import 'providers/report_provider.dart';
import 'services/push_service.dart';
import 'utils/constants.dart';

/// Background/terminated push handler. For "notification" messages Android
/// shows the system-tray notification automatically; this is here so a handler
/// is registered (required by the plugin) and for any future data handling.
@pragma('vm:entry-point')
Future<void> _firebaseBackgroundHandler(RemoteMessage message) async {
  // No work needed: notification messages are shown by the OS.
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Firebase is initialised only when enabled. In demo mode the app runs
  // entirely on in-memory services, so no configuration is required.
  if (AppConfig.useFirebase) {
    await Firebase.initializeApp();

    FirebaseMessaging.onBackgroundMessage(_firebaseBackgroundHandler);
    await PushService.instance.initialize();

    // Foreground: the OS does not show a tray notification, so surface it as a
    // SnackBar via the global messenger key.
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      final RemoteNotification? n = message.notification;
      if (n == null) return;
      scaffoldMessengerKey.currentState?.showSnackBar(
        SnackBar(
          content: Text(
            n.title != null ? '${n.title}: ${n.body ?? ''}' : (n.body ?? ''),
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    });
  }

  runApp(
    MultiProvider(
      providers: <ChangeNotifierProvider<ChangeNotifier>>[
        ChangeNotifierProvider<AuthProvider>(create: (_) => AuthProvider()),
        ChangeNotifierProvider<ReportProvider>(create: (_) => ReportProvider()),
        ChangeNotifierProvider<NotificationProvider>(
          create: (_) => NotificationProvider(),
        ),
      ],
      child: const ScssApp(),
    ),
  );
}
