// Smoke tests for the SCSS app.
//
// Run with: flutter test

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:scss_mobile/app.dart';
import 'package:scss_mobile/providers/auth_provider.dart';
import 'package:scss_mobile/providers/notification_provider.dart';
import 'package:scss_mobile/providers/report_provider.dart';
import 'package:scss_mobile/services/auth_service.dart';
import 'package:scss_mobile/services/notification_service.dart';
import 'package:scss_mobile/services/report_repository.dart';

// Inject in-memory demo services so tests never touch Firebase, regardless of
// the AppConfig.useFirebase flag.
Widget _wrapWithProviders() {
  return MultiProvider(
    providers: <ChangeNotifierProvider<ChangeNotifier>>[
      ChangeNotifierProvider<AuthProvider>(
        create: (_) => AuthProvider(service: DemoAuthService()),
      ),
      ChangeNotifierProvider<ReportProvider>(
        create: (_) => ReportProvider(repository: DemoReportRepository()),
      ),
      ChangeNotifierProvider<NotificationProvider>(
        create: (_) => NotificationProvider(service: DemoNotificationService()),
      ),
    ],
    child: const ScssApp(),
  );
}

/// Pump several discrete frames. Avoids pumpAndSettle (home has looping
/// animations) and flushes flutter_animate's one-shot restart timers.
Future<void> _settleFrames(WidgetTester tester, {int frames = 8}) async {
  for (int i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 150));
  }
}

void main() {
  testWidgets('App boots to the login screen', (WidgetTester tester) async {
    await tester.pumpWidget(_wrapWithProviders());
    await _settleFrames(tester);

    expect(find.text('Sign In'), findsOneWidget);
    expect(find.text('Sign up'), findsOneWidget);
  });

  testWidgets('Demo sign-in navigates to the home screen',
      (WidgetTester tester) async {
    await tester.pumpWidget(_wrapWithProviders());
    await _settleFrames(tester);

    await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'), 'student@fedpolyede.edu.ng');
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'), 'password');
    await tester.tap(find.text('Sign In'));
    await _settleFrames(tester);

    expect(find.textContaining('Hey'), findsOneWidget);
    expect(find.textContaining('Report an'), findsOneWidget);
  });
}
