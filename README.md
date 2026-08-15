# Smart Campus Security System (SCSS)

**Mobile-Based Crime Reporting System with AI-Based Pattern Analysis**
Federal Polytechnic Ede — HND Project

A campus safety platform that lets students, staff and visitors report incidents
instantly with GPS location and photo/video evidence, notifies the Security Unit
in real time, automatically classifies reports with machine learning, detects
crime hotspots, and surfaces analytics through an admin dashboard.

## Architecture

```
 Flutter Mobile App ──▶ Firebase (Auth · Firestore · Storage · FCM) ──▶ Streamlit Dashboard
        │                          ▲
        └──────────────▶ Flask AI Service (classification · hotspots) ──┘
                                    │
                          Google Maps / Geolocation
```

## Repository layout

| Folder            | Component                    | Stack                                   | Status |
|-------------------|------------------------------|-----------------------------------------|--------|
| [`mobile_app/`](mobile_app/)   | Cross-platform mobile app    | Flutter · Dart · Provider               | **Built** — runs in demo mode, `flutter analyze` clean, tests pass |
| [`ai_service/`](ai_service/)   | AI classification microservice | Python · Flask · scikit-learn          | Scaffold — trainable model + REST API |
| [`dashboard/`](dashboard/)     | Security admin dashboard     | Python · Streamlit · Plotly             | Scaffold — runs on synthetic data |
| [`firebase/`](firebase/)       | Backend security rules/config | Firestore · Storage rules              | Scaffold — rules + indexes |
| [`documentation/`](documentation/) | Project documentation    | —                                       | Placeholders |

## Quick start

Each component runs independently. Start with whichever you need.

### Mobile app (runs immediately in demo mode)
```bash
cd mobile_app
flutter pub get
flutter run
```
Demo mode uses in-memory data — no Firebase config required. See
[`mobile_app/README.md`](mobile_app/README.md) to enable Firebase.

### AI service
```bash
cd ai_service
pip install -r requirements.txt
python train_model.py     # creates model.pkl
python app.py             # http://localhost:5000
```

### Dashboard
```bash
cd dashboard
pip install -r requirements.txt
streamlit run dashboard.py
```

## Firestore collections

`users` · `crime_reports` · `crime_categories` · `notifications` ·
`ai_predictions` · `hotspots`

Collection and field names are mirrored in
[`mobile_app/lib/utils/constants.dart`](mobile_app/lib/utils/constants.dart)
(`Collections`) and [`dashboard/data_source.py`](dashboard/data_source.py).

## Tooling
Flutter · Firebase · Python/Flask · scikit-learn · Streamlit · Plotly ·
Google Maps API · Git.
