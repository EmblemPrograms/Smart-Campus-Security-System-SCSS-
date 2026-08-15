"""Data access for the dashboard.

Ships with a synthetic-data generator so the dashboard runs out of the box.
To connect real data, implement :func:`load_reports_from_firestore` using the
``firebase-admin`` SDK and switch :func:`load_reports` over to it.
"""

from __future__ import annotations

import numpy as np
import pandas as pd

CATEGORIES = [
    "Theft",
    "Assault",
    "Harassment",
    "Vandalism",
    "Burglary",
    "Trespassing",
    "Suspicious Activity",
    "Fire / Safety Hazard",
    "Medical Emergency",
]

STATUSES = ["received", "underInvestigation", "resolved", "dismissed"]

# Approximate campus locations (Federal Polytechnic Ede area) used as cluster
# centres for the synthetic data.
_HOTSPOT_CENTRES = [
    ("Main Library", 7.7411, 4.4370),
    ("Hostel B Gate", 7.7398, 4.4402),
    ("Sports Complex", 7.7385, 4.4358),
    ("Cafeteria", 7.7420, 4.4385),
    ("Main Gate", 7.7375, 4.4415),
]


def generate_sample_reports(n: int = 240, seed: int = 42) -> pd.DataFrame:
    """Create a reproducible synthetic ``crime_reports`` table."""
    rng = np.random.default_rng(seed)

    centre_idx = rng.integers(0, len(_HOTSPOT_CENTRES), size=n)
    lat = np.empty(n)
    lng = np.empty(n)
    location_label = []
    for i, ci in enumerate(centre_idx):
        name, clat, clng = _HOTSPOT_CENTRES[ci]
        lat[i] = clat + rng.normal(0, 0.0012)
        lng[i] = clng + rng.normal(0, 0.0012)
        location_label.append(name)

    days_ago = rng.integers(0, 90, size=n)
    created_at = pd.Timestamp.now(tz="UTC").normalize() - pd.to_timedelta(days_ago, unit="D")

    df = pd.DataFrame(
        {
            "id": [f"RPT-{1000 + i}" for i in range(n)],
            "category": rng.choice(
                CATEGORIES,
                size=n,
                p=_category_weights(),
            ),
            "status": rng.choice(STATUSES, size=n, p=[0.25, 0.35, 0.30, 0.10]),
            "latitude": lat,
            "longitude": lng,
            "locationLabel": location_label,
            "createdAt": created_at,
            "isAnonymous": rng.random(n) < 0.3,
            "aiConfidence": np.round(rng.uniform(0.6, 0.99, size=n), 2),
        }
    )
    return df.sort_values("createdAt", ascending=False).reset_index(drop=True)


def _category_weights() -> list[float]:
    # Theft and Suspicious Activity are most common on campus.
    raw = [0.24, 0.10, 0.09, 0.11, 0.08, 0.07, 0.18, 0.07, 0.06]
    total = sum(raw)
    return [w / total for w in raw]


def load_reports() -> tuple[pd.DataFrame, str]:
    """Return ``(df, source)`` where source is 'firestore' or 'sample'.

    Uses live Firestore data when a service account is configured, otherwise
    falls back to reproducible synthetic data so the dashboard still runs.
    """
    try:
        import firestore_service

        if firestore_service.is_available():
            df = firestore_service.load_reports()
            if not df.empty:
                return df, "firestore"
            # Connected but no reports yet — still report as live (empty).
            return df, "firestore"
    except Exception:
        pass
    return generate_sample_reports(), "sample"
