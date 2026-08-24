"""Firebase Cloud Messaging relay for emergency SOS alerts.

The mobile app cannot push to an FCM topic itself (that needs admin
credentials), and the project is on the Spark plan (no Cloud Functions). So the
app calls this service's ``/alert`` endpoint, which fans the alert out to the
``security_alerts`` topic that officers' devices subscribe to.

Credentials come from the ``FIREBASE_SERVICE_ACCOUNT_JSON`` environment variable
(the full service-account JSON, pasted into Render). Never commit the key.
"""

from __future__ import annotations

import json
import os

_initialised = False


def _ensure_app() -> None:
    global _initialised
    if _initialised:
        return
    import firebase_admin
    from firebase_admin import credentials

    raw = os.environ.get("FIREBASE_SERVICE_ACCOUNT_JSON")
    if not raw:
        raise RuntimeError("FIREBASE_SERVICE_ACCOUNT_JSON is not set.")
    data = json.loads(raw)
    if not firebase_admin._apps:
        firebase_admin.initialize_app(credentials.Certificate(data))
    _initialised = True


def is_configured() -> bool:
    return bool(os.environ.get("FIREBASE_SERVICE_ACCOUNT_JSON"))


def send_to_topic(
    topic: str,
    title: str,
    body: str,
    data: dict | None = None,
) -> str:
    """Send a high-priority FCM notification to a topic. Returns the message id."""
    _ensure_app()
    from firebase_admin import messaging

    message = messaging.Message(
        topic=topic,
        notification=messaging.Notification(title=title, body=body),
        data={k: str(v) for k, v in (data or {}).items()},
        android=messaging.AndroidConfig(
            priority="high",
            notification=messaging.AndroidNotification(
                sound="default",
                default_sound=True,
                channel_id="scss_alerts",
            ),
        ),
    )
    return messaging.send(message)
