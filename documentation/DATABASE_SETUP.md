# Connecting SCSS to Firebase (Firestore) — Setup Runbook

This moves the app from the in-memory **demo** backend to a real **Firebase**
backend (Auth + Firestore + Storage). You are already logged into the Firebase
CLI, so start at Step 1.

> Run the numbered commands yourself. Steps marked **(browser)** are done in the
> Firebase Console because they need your Google account.

Chosen project id used below: **`scss-fedpolyede`** (change it if that id is
taken — ids are globally unique).

---

## Step 1 — Create the Firebase project

```powershell
firebase projects:create scss-fedpolyede --display-name "SCSS"
```

If the id is taken, pick another (e.g. `scss-fedpolyede-2026`) and use that id
everywhere below.

## Step 2 — Generate the app's Firebase config

From the Flutter app folder:

```powershell
cd "C:/Users/emble/StudioProjects/Smart Campus Security System (SCSS)/mobile_app"
```

```powershell
dart pub global run flutterfire_cli:flutterfire configure --project=scss-fedpolyede --platforms=android --yes
```

This creates `android/app/google-services.json` and `lib/firebase_options.dart`,
and patches the Gradle files automatically. (It registers the Android app using
the package id `ng.edu.fedpolyede.scss.scss_mobile`.)

## Step 3 — Enable services **(browser)**

Open <https://console.firebase.google.com>, pick the **SCSS** project, then:

1. **Authentication** → *Get started* → *Sign-in method* → **Email/Password** →
   toggle **Enable** → Save.
2. **Firestore Database** → *Create database* → **Production mode** → choose a
   location (e.g. `eur3` or `nam5`) → *Enable*.
3. **Storage** → *Get started* → accept defaults → *Done*.
   (If it insists on a billing/Blaze upgrade, you can skip Storage — the app
   still works; only photo/video **upload** is disabled.)

## Step 4 — Turn Firebase on in the app

Tell me once Steps 1–3 succeed and I will:

- set `AppConfig.useFirebase = true` in
  [`lib/utils/constants.dart`](../mobile_app/lib/utils/constants.dart), and
- deploy the security rules (Step 5).

(Or do it yourself: change that one constant to `true`.)

## Step 5 — Deploy the security rules & indexes

From the `firebase/` folder:

```powershell
cd "C:/Users/emble/StudioProjects/Smart Campus Security System (SCSS)/firebase"
```

```powershell
firebase deploy --only firestore,storage --project scss-fedpolyede
```

This uploads [`firestore.rules`](../firebase/firestore.rules),
[`firestore.indexes.json`](../firebase/firestore.indexes.json) and
[`storage.rules`](../firebase/storage.rules).

## Step 6 — Rebuild and test

```powershell
cd "C:/Users/emble/StudioProjects/Smart Campus Security System (SCSS)/mobile_app"
```

```powershell
flutter run -d "SM A075F"
```

Now **Register** creates a real account, and reports/notifications read and
write to Firestore. Data appears live in the Console under *Firestore Database*.

---

## Notes

- **Physical phone is fine** — Firebase works over the internet, so your phone
  talks to Firestore directly (unlike the local Flask AI service, which needs
  your PC's LAN IP).
- **Making an account a Security Officer:** register normally, then in the
  Console open *Firestore → users → {your doc}* and change `role` from
  `student` to `security`. Security role can read all reports (per the rules).
- **First run creates collections automatically** as documents are written —
  you don't need to pre-create `users`, `crime_reports`, etc.
