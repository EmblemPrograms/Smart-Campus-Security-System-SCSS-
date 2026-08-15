// Smoke tests for the Campus SecureReport app.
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

void main() {
  testWidgets('App boots to the login screen', (WidgetTester tester) async {
    await tester.pumpWidget(_wrapWithProviders());
    await tester.pumpAndSettle();

    expect(find.text('Sign In'), findsOneWidget);
    expect(find.text('Register'), findsOneWidget);
  });

  testWidgets('Demo sign-in navigates to the home screen',
      (WidgetTester tester) async {
    await tester.pumpWidget(_wrapWithProviders());
    await tester.pumpAndSettle();

    await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'), 'student@fedpolyede.edu.ng');
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'), 'password');
    await tester.tap(find.widgetWithText(FilledButton, 'Sign In'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Hello,'), findsOneWidget);
    expect(find.text('Report an Incident'), findsOneWidget);
  });
}
