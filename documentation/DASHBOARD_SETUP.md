# Admin Dashboard — Setup & Run

The Streamlit dashboard reads and manages the live `scss-fedpolyede` Firestore
using a **service account** (admin) credential.

## Step 1 — Get the service account key **(browser)**

1. Open the Firebase Console →
   <https://console.firebase.google.com/project/scss-fedpolyede/settings/serviceaccounts/adminsdk>
2. Click **Generate new private key** → **Generate key**. A JSON file downloads.
3. Rename it to **`serviceAccount.json`** and place it in the **`dashboard/`**
   folder (next to `dashboard.py`).

> 🔒 This key grants full admin access to your project. It is already covered by
> `.gitignore` (`**/serviceAccount*.json`) — never commit or share it.

Alternatives to the file (any one works):
- Env var: set `FIREBASE_SERVICE_ACCOUNT` to the key's full path.
- Streamlit secrets: add a `[firebase_service_account]` table to
  `.streamlit/secrets.toml` (useful for Streamlit Community Cloud).

## Step 2 — Install & run

```powershell
cd "C:/Users/emble/StudioProjects/Smart Campus Security System (SCSS)/dashboard"
```

```powershell
python -m venv .venv; .\.venv\Scripts\Activate.ps1; pip install -r requirements.txt
```

```powershell
streamlit run dashboard.py
```

It opens at <http://localhost:8501>.

- **With** the key → the sidebar shows **“Live Firestore data”** and every
  report your app submitted appears.
- **Without** the key → it still runs on **sample data** so you can explore the
  UI (management actions are disabled).

## What the dashboard does

| Section | Purpose |
|---------|---------|
| **Overview** | KPI cards (total / today / pending / investigating / resolved), category bar, status pie, weekly trend, hotspots |
| **Reports** | Filterable table; select a report to view details, photos and map, then **assign an officer**, **change status**, **add a comment**, or **delete** |
| **Crime Map** | All geolocated incidents + hotspot table |
| **AI Analytics** | Most common crimes, next-week forecast, category heatmap, mean AI confidence per category |
| **Users** | List students/staff/officers; **change a user's role** (e.g. promote to `security`) |
| **Notifications** | Broadcast a Security Alert / Emergency / Announcement into the `notifications` collection |

## Notes
- Saves/deletes write straight to Firestore and appear in the mobile app.
- To make yourself a Security Officer, use **Users → change role → security**
  (or edit your `users` doc in the Firebase console).
- The dashboard reads the whole `crime_reports` collection and sorts in-memory,
  so no extra Firestore index is required.
