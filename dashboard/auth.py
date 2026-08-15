"""Email/password sign-in for the dashboard using Firebase Auth.

`firebase-admin` (the service account) can read users but cannot verify a
password. To let staff/security officers sign in with their **mobile-app
account**, we call the Firebase Identity Toolkit REST API with the project's
Web API key, then look up the user's role in Firestore.
"""

from __future__ import annotations

import json
import os

import requests

_BASE = os.path.dirname(os.path.abspath(__file__))
_GOOGLE_SERVICES = os.path.join(
    _BASE, "..", "mobile_app", "android", "app", "google-services.json"
)

_SIGN_IN_URL = (
    "https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key={key}"
)
_RESET_URL = (
    "https://identitytoolkit.googleapis.com/v1/accounts:sendOobCode?key={key}"
)


def web_api_key() -> str | None:
    """Resolve the Firebase Web API key from secrets/env, else from the app's
    google-services.json."""
    try:
        import streamlit as st

        if "firebase_web_api_key" in st.secrets:
            return str(st.secrets["firebase_web_api_key"])
    except Exception:
        pass
    if os.environ.get("FIREBASE_WEB_API_KEY"):
        return os.environ["FIREBASE_WEB_API_KEY"]
    try:
        with open(_GOOGLE_SERVICES, encoding="utf-8") as fh:
            data = json.load(fh)
        return data["client"][0]["api_key"][0]["current_key"]
    except Exception:
        return None


_FRIENDLY = {
    "EMAIL_NOT_FOUND": "No account found for that email.",
    "INVALID_PASSWORD": "Incorrect password.",
    "INVALID_LOGIN_CREDENTIALS": "Incorrect email or password.",
    "INVALID_EMAIL": "Enter a valid email address.",
    "USER_DISABLED": "This account has been disabled.",
    "MISSING_PASSWORD": "Enter your password.",
}


class AuthError(Exception):
    pass


def sign_in(email: str, password: str) -> str:
    """Verify credentials and return the user's Firebase uid.

    Raises AuthError with a friendly message on failure.
    """
    key = web_api_key()
    if not key:
        raise AuthError("Firebase Web API key not configured.")
    try:
        resp = requests.post(
            _SIGN_IN_URL.format(key=key),
            json={"email": email.strip(), "password": password,
                  "returnSecureToken": True},
            timeout=15,
        )
    except requests.RequestException:
        raise AuthError("Network error. Check your connection.")

    if resp.status_code == 200:
        return resp.json()["localId"]

    code = "LOGIN_FAILED"
    try:
        code = resp.json().get("error", {}).get("message", code)
    except Exception:
        pass
    # Codes can look like "INVALID_PASSWORD : ..." — match the prefix.
    for key_code, msg in _FRIENDLY.items():
        if code.startswith(key_code):
            raise AuthError(msg)
    raise AuthError("Sign in failed. Please try again.")


def send_password_reset(email: str) -> None:
    """Send a Firebase password-reset email. Raises AuthError on failure."""
    email = (email or "").strip()
    if not email:
        raise AuthError("Enter your account email.")
    key = web_api_key()
    if not key:
        raise AuthError("Firebase Web API key not configured.")
    try:
        resp = requests.post(
            _RESET_URL.format(key=key),
            json={"requestType": "PASSWORD_RESET", "email": email},
            timeout=15,
        )
    except requests.RequestException:
        raise AuthError("Network error. Check your connection.")

    if resp.status_code == 200:
        return
    code = "RESET_FAILED"
    try:
        code = resp.json().get("error", {}).get("message", code)
    except Exception:
        pass
    if code.startswith("EMAIL_NOT_FOUND"):
        raise AuthError("No account found for that email.")
    if code.startswith("INVALID_EMAIL"):
        raise AuthError("Enter a valid email address.")
    raise AuthError("Could not send reset email. Please try again.")
