"""Prediction helpers used by the Flask API.

Loads the trained pipeline once (lazily) and exposes:
  * classify(text)          -> (category, confidence)
  * detect_hotspots(points) -> list of clusters via DBSCAN on GPS coordinates
"""

from __future__ import annotations

import os
from functools import lru_cache
from typing import Any

import joblib
import numpy as np

BASE_DIR = os.path.dirname(os.path.abspath(__file__))
MODEL_PATH = os.path.join(BASE_DIR, "model.pkl")


@lru_cache(maxsize=1)
def _load_model() -> Any:
    if not os.path.exists(MODEL_PATH):
        raise FileNotFoundError(
            "model.pkl not found. Run `python train_model.py` first."
        )
    return joblib.load(MODEL_PATH)


def classify(text: str) -> tuple[str, float]:
    """Return the predicted crime category and a confidence in [0, 1]."""
    model = _load_model()
    category = str(model.predict([text])[0])

    confidence = 0.0
    if hasattr(model, "predict_proba"):
        proba = model.predict_proba([text])[0]
        confidence = float(np.max(proba))
    return category, confidence


def detect_hotspots(
    points: list[dict[str, float]],
    eps_km: float = 0.15,
    min_samples: int = 3,
) -> list[dict[str, Any]]:
    """Cluster incident coordinates into hotspots using DBSCAN (haversine).

    ``points`` is a list of ``{"lat": .., "lng": ..}`` dicts. Returns one entry
    per cluster with its centroid and the incident count.
    """
    coords = [
        (p["lat"], p["lng"])
        for p in points
        if p.get("lat") is not None and p.get("lng") is not None
    ]
    if len(coords) < min_samples:
        return []

    # Imported here so the module still loads if scikit-learn is missing.
    from sklearn.cluster import DBSCAN

    radians = np.radians(np.array(coords))
    earth_radius_km = 6371.0088
    db = DBSCAN(
        eps=eps_km / earth_radius_km,
        min_samples=min_samples,
        metric="haversine",
    ).fit(radians)

    hotspots: list[dict[str, Any]] = []
    for label in set(db.labels_):
        if label == -1:  # noise
            continue
        members = np.array(coords)[db.labels_ == label]
        hotspots.append(
            {
                "cluster": int(label),
                "lat": float(members[:, 0].mean()),
                "lng": float(members[:, 1].mean()),
                "count": int(len(members)),
            }
        )
    hotspots.sort(key=lambda h: h["count"], reverse=True)
    return hotspots
