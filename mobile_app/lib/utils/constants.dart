import 'package:flutter/material.dart';

/// Global, compile-time configuration flags and constant values used across
/// the app.
class AppConfig {
  AppConfig._();

  /// Master switch between the in-memory demo backend and the real Firebase
  /// backend.
  ///
  /// The project ships in **demo mode** so the UI runs immediately after
  /// `flutter run` without any Firebase configuration (great for screenshots
  /// and coursework demos). Once you have run `flutterfire configure` and
  /// dropped in your `google-services.json` / `GoogleService-Info.plist`,
  /// flip this to `true` to use Firebase Auth, Firestore, Storage and FCM.
  static const bool useFirebase = true;

  /// Google Maps API key placeholder. Supply your key in the native config
  /// (AndroidManifest.xml / AppDelegate) and, if needed, here.
  static const String googleMapsApiKey = 'YOUR_GOOGLE_MAPS_API_KEY';

  /// Base URL of the Python Flask AI microservice (deployed on Render).
  static const String aiServiceBaseUrl = 'https://scss-ai.onrender.com';

  /// Optional shared secret for the SOS `/alert` relay. Leave empty unless you
  /// set an `ALERT_TOKEN` env var on the Render service (then match it here).
  static const String alertToken = '';

  /// Cloudinary media storage (photo/video evidence). Used instead of Firebase
  /// Storage so the app runs on Firebase's free Spark plan.
  ///
  /// 1. Create a free account at https://cloudinary.com
  /// 2. Find your **cloud name** on the dashboard.
  /// 3. Settings → Upload → add an **unsigned** upload preset; put its name here.
  static const String cloudinaryCloudName = 'dxpbjxzfv';
  static const String cloudinaryUploadPreset = 'scss-fedpolyede';

  static const String appName = 'SCSS';
  static const String appTagline = 'Smart Campus Security System';
  static const String institution = 'Federal Polytechnic Ede';
}

/// Firestore collection names. Kept in one place so the mobile app, dashboard
/// and AI service all agree on the schema.
class Collections {
  Collections._();

  static const String users = 'users';
  static const String crimeReports = 'crime_reports';
  static const String crimeCategories = 'crime_categories';
  static const String notifications = 'notifications';
  static const String aiPredictions = 'ai_predictions';
  static const String hotspots = 'hotspots';
}

/// The supported crime categories. In production these are also stored in the
/// `crime_categories` collection so the Security Unit can extend them.
class CrimeCategories {
  CrimeCategories._();

  static const List<String> all = <String>[
    'Theft',
    'Assault',
    'Harassment',
    'Vandalism',
    'Burglary',
    'Trespassing',
    'Suspicious Activity',
    'Fire / Safety Hazard',
    'Medical Emergency',
    'Other',
  ];

  static IconData iconFor(String category) {
    switch (category) {
      case 'Theft':
        return Icons.shopping_bag_outlined;
      case 'Assault':
        return Icons.personal_injury_outlined;
      case 'Harassment':
        return Icons.report_gmailerrorred_outlined;
      case 'Vandalism':
        return Icons.broken_image_outlined;
      case 'Burglary':
        return Icons.meeting_room_outlined;
      case 'Trespassing':
        return Icons.do_not_step_outlined;
      case 'Suspicious Activity':
        return Icons.visibility_outlined;
      case 'Fire / Safety Hazard':
        return Icons.local_fire_department_outlined;
      case 'Medical Emergency':
        return Icons.medical_services_outlined;
      default:
        return Icons.help_outline;
    }
  }
}

/// Static safety tips shown on the Safety Tips screen.
class SafetyTips {
  SafetyTips._();

  static const List<(String, String)> tips = <(String, String)>[
    (
      'Stay Aware of Your Surroundings',
      'Avoid using your phone while walking through poorly lit or isolated areas of campus, especially at night.',
    ),
    (
      'Use the Emergency SOS',
      'In immediate danger, press and hold the SOS button. It alerts the Security Unit with your live GPS location.',
    ),
    (
      'Report Early',
      'Report suspicious activity even if you are unsure. Early reports help security prevent incidents.',
    ),
    (
      'Travel in Groups at Night',
      'Whenever possible, walk with friends after dark and stick to well-lit, populated routes.',
    ),
    (
      'Secure Your Belongings',
      'Never leave laptops, phones or bags unattended in lecture halls, the library or hostels.',
    ),
    (
      'Know the Security Contacts',
      'Save the campus Security Unit hotline. Quick access saves critical time in an emergency.',
    ),
  ];
}
