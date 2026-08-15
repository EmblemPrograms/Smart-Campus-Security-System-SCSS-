"""Firestore access for the admin dashboard via the firebase-admin SDK.

The dashboard uses a **service account** (admin) credential, so it bypasses the
client security rules and can read/manage every report and user.

Credential resolution order:
  1. Streamlit secret ``[firebase_service_account]`` (a TOML table)
  2. Env var ``FIREBASE_SERVICE_ACCOUNT`` pointing to a JSON key file
  3. ``serviceAccount.json`` next to this file

If none is found, :func:`is_available` returns False and the dashboard falls
back to synthetic data.
"""

from __future__ import annotations

import json
import os
from typing import Any

import pandas as pd

_BASE_DIR = os.path.dirname(os.path.abspath(__file__))
_LOCAL_KEY = os.path.join(_BASE_DIR, "serviceAccount.json")

_db = None
_init_error: str | None = None


def _load_credentials():
    """Return a firebase_admin credentials object, or None if unavailable."""
    from firebase_admin import credentials

    # 1) Streamlit secrets
    try:
        import streamlit as st

        if "firebase_service_account" in st.secrets:
            data = dict(st.secrets["firebase_service_account"])
            return credentials.Certificate(data)
    except Exception:
        pass

    # 2) Env var path
    env_path = os.environ.get("FIREBASE_SERVICE_ACCOUNT")
    if env_path and os.path.exists(env_path):
        return credentials.Certificate(env_path)

    # 3) Local file
    if os.path.exists(_LOCAL_KEY):
        return credentials.Certificate(_LOCAL_KEY)

    return None


def _get_db():
    """Lazily initialise firebase-admin and return a Firestore client."""
    global _db, _init_error
    if _db is not None:
        return _db
    try:
        import firebase_admin
        from firebase_admin import firestore

        if not firebase_admin._apps:
            cred = _load_credentials()
            if cred is None:
                _init_error = "No service account credential found."
                return None
            firebase_admin.initialize_app(cred)
        _db = firestore.client()
        return _db
    except Exception as exc:  # pragma: no cover - environment dependent
        _init_error = str(exc)
        return None


def is_available() -> bool:
    return _get_db() is not None


def init_error() -> str | None:
    return _init_error


# ---------------------------------------------------------------------------
# Reports
# ---------------------------------------------------------------------------
def load_reports() -> pd.DataFrame:
    db = _get_db()
    if db is None:
        return pd.DataFrame()

    rows: list[dict[str, Any]] = []
    for doc in db.collection("crime_reports").stream():
        data = doc.to_dict() or {}
        data["id"] = doc.id
        rows.append(data)

    df = pd.DataFrame(rows)
    if df.empty:
        return df

    # Normalise / coerce columns the UI relies on.
    df["createdAt"] = pd.to_datetime(df.get("createdAt"), errors="coerce", utc=True)
    for col in ("latitude", "longitude", "aiConfidence"):
        if col in df:
            df[col] = pd.to_numeric(df[col], errors="coerce")
    for col, default in (
        ("category", "Other"),
        ("status", "received"),
        ("locationLabel", ""),
        ("reporterName", ""),
        ("description", ""),
        ("isAnonymous", False),
        ("isEmergency", False),
    ):
        if col not in df:
            df[col] = default
    df["isEmergency"] = df["isEmergency"].fillna(False).astype(bool)
    return df.sort_values("createdAt", ascending=False).reset_index(drop=True)


def update_report(report_id: str, fields: dict[str, Any]) -> None:
    db = _get_db()
    if db is None:
        raise RuntimeError("Firestore not available.")
    db.collection("crime_reports").document(report_id).update(fields)


def delete_report(report_id: str) -> None:
    db = _get_db()
    if db is None:
        raise RuntimeError("Firestore not available.")
    db.collection("crime_reports").document(report_id).delete()


# ---------------------------------------------------------------------------
# Users
# ---------------------------------------------------------------------------
def load_users() -> pd.DataFrame:
    db = _get_db()
    if db is None:
        return pd.DataFrame()
    rows: list[dict[str, Any]] = []
    for doc in db.collection("users").stream():
        data = doc.to_dict() or {}
        data["uid"] = doc.id
        rows.append(data)
    return pd.DataFrame(rows)


def get_user(uid: str) -> dict[str, Any] | None:
    """Fetch a single user profile document, or None."""
    db = _get_db()
    if db is None:
        return None
    doc = db.collection("users").document(uid).get()
    return (doc.to_dict() or {}) if doc.exists else None


def update_user_role(uid: str, role: str) -> None:
    db = _get_db()
    if db is None:
        raise RuntimeError("Firestore not available.")
    db.collection("users").document(uid).update({"role": role})


# ---------------------------------------------------------------------------
# Notifications
# ---------------------------------------------------------------------------
BROADCAST_TOPIC = "broadcasts"


class PushError(Exception):
    """Raised when the Firestore doc saved but the FCM push failed."""


def broadcast_notification(title: str, body: str, ntype: str) -> str:
    """Save a notification doc AND push it to every subscribed device via FCM.

    Returns the FCM message id. Raises :class:`PushError` if the notification
    was saved to Firestore but the push failed (so the caller can inform the
    user without losing the record).
    """
    db = _get_db()
    if db is None:
        raise RuntimeError("Firestore not available.")

    db.collection("notifications").add(
        {
            "title": title,
            "body": body,
            "type": ntype,
            "createdAt": pd.Timestamp.now(tz="UTC").isoformat(),
            "read": False,
        }
    )

    try:
        return _push_to_topic(title, body, ntype)
    except Exception as exc:  # noqa: BLE001
        raise PushError(str(exc)) from exc


def _push_to_topic(title: str, body: str, ntype: str) -> str:
    """Send an FCM notification message to the broadcast topic."""
    from firebase_admin import messaging

    message = messaging.Message(
        topic=BROADCAST_TOPIC,
        notification=messaging.Notification(title=title, body=body),
        data={"type": ntype},
        android=messaging.AndroidConfig(
            priority="high",
            notification=messaging.AndroidNotification(
                sound="default",
                default_sound=True,
            ),
        ),
    )
    return messaging.send(message)


def load_notifications(limit: int = 30) -> pd.DataFrame:
    """Recent notifications/announcements, newest first."""
    db = _get_db()
    if db is None:
        return pd.DataFrame()
    rows: list[dict[str, Any]] = []
    for doc in db.collection("notifications").stream():
        data = doc.to_dict() or {}
        data["id"] = doc.id
        rows.append(data)
    df = pd.DataFrame(rows)
    if df.empty:
        return df
    df["createdAt"] = pd.to_datetime(df.get("createdAt"), errors="coerce", utc=True)
    return df.sort_values("createdAt", ascending=False).head(limit).reset_index(drop=True)
