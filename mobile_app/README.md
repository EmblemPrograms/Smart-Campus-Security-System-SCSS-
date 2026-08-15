# SCSS Mobile App (Flutter)

Cross-platform crime-reporting app for students, staff and visitors.

## Run in demo mode (default)

```bash
flutter pub get
flutter run
```

The app ships with `AppConfig.useFirebase = false`
([lib/utils/constants.dart](lib/utils/constants.dart)), so it runs entirely on
in-memory demo services — **no Firebase setup needed**. Sign in with any email
and password to explore every screen. Two sample reports and several
notifications are pre-seeded.

## Project structure

```
lib/
├── main.dart              App entry point + provider setup
├── app.dart               MaterialApp, theme, auth gate
├── models/                AppUser, CrimeReport, AppNotification
├── services/              Auth, reports, media, location, notifications
│                          (each has a demo + Firebase implementation)
├── providers/             AuthProvider, ReportProvider, NotificationProvider
├── screens/               auth · home · report · reports · notifications ·
│                          safety · sos
├── widgets/               HomeActionCard, ReportCard, StatusBadge
└── utils/                 constants, theme, validators, formatters
```

Architecture: `screens` → `providers` (ChangeNotifier) → `services`
(swappable behind interfaces). Flip one flag to move from demo to Firebase.

## Enabling Firebase

1. Install the CLI and configure the project:
   ```bash
   dart pub global activate flutterfire_cli
   flutterfire configure
   ```
   This generates `lib/firebase_options.dart` and the native config files
   (`android/app/google-services.json`, iOS `GoogleService-Info.plist`).
2. In [lib/main.dart](lib/main.dart), uncomment the Firebase imports and the
   `Firebase.initializeApp(...)` call inside `_initFirebase()`.
3. Set `AppConfig.useFirebase = true` in
   [lib/utils/constants.dart](lib/utils/constants.dart).
4. Deploy the security rules from [`../firebase/`](../firebase/).

The `FirebaseAuthService`, `FirebaseReportRepository` (Firestore + Storage)
implementations are already written — enabling the flag activates them.

## Google Maps

Add your API key to `android/app/src/main/AndroidManifest.xml` and the iOS
`AppDelegate`. A map view can then be dropped into the report/detail screens
using `google_maps_flutter` (already a dependency).

## Quality checks

```bash
flutter analyze     # static analysis — currently clean
flutter test        # widget tests — boot + demo sign-in flow
```

## Permissions

Location (`geolocator`) and camera/photos (`image_picker`) permissions must be
declared in `AndroidManifest.xml` and `Info.plist` before running on device.
See the package docs for the exact keys.
