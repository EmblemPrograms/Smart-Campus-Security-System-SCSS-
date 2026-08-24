"""Flask AI microservice for the Smart Campus Security System.

Endpoints:
  GET  /health              -> service status
  POST /classify            -> classify a single report description
  POST /hotspots            -> cluster incident coordinates into hotspots

Run:
    python train_model.py     # once, to create model.pkl
    python app.py             # starts on http://0.0.0.0:5000

The Flutter app reaches this from an Android emulator at http://10.0.2.2:5000.
"""

from __future__ import annotations

import os

from flask import Flask, jsonify, request
from flask_cors import CORS

import fcm
import prediction

app = Flask(__name__)
CORS(app)

SECURITY_TOPIC = "security_alerts"


@app.get("/health")
def health():
    return jsonify({"status": "ok", "service": "scss-ai"})


@app.post("/classify")
def classify():
    payload = request.get_json(silent=True) or {}
    text = (payload.get("description") or "").strip()
    if not text:
        return jsonify({"error": "Field 'description' is required."}), 400

    try:
        category, confidence = prediction.classify(text)
    except FileNotFoundError as exc:
        return jsonify({"error": str(exc)}), 503

    return jsonify(
        {
            "category": category,
            "confidence": round(confidence, 4),
        }
    )


@app.post("/hotspots")
def hotspots():
    payload = request.get_json(silent=True) or {}
    points = payload.get("points") or []
    if not isinstance(points, list):
        return jsonify({"error": "Field 'points' must be a list."}), 400

    clusters = prediction.detect_hotspots(points)
    return jsonify({"hotspots": clusters, "total_points": len(points)})


@app.post("/alert")
def alert():
    """Relay an Emergency SOS to officers via the security_alerts FCM topic.

    Optional shared-secret guard: if ALERT_TOKEN is set in the environment, the
    request must send a matching X-SCSS-Token header.
    """
    required = os.environ.get("ALERT_TOKEN")
    if required and request.headers.get("X-SCSS-Token") != required:
        return jsonify({"error": "Unauthorized."}), 401

    if not fcm.is_configured():
        return jsonify({"error": "FCM not configured on the server."}), 503

    payload = request.get_json(silent=True) or {}
    title = (payload.get("title") or "🚨 Emergency SOS").strip()
    body = (
        payload.get("body")
        or "A student has raised an Emergency SOS on campus."
    ).strip()

    try:
        message_id = fcm.send_to_topic(
            SECURITY_TOPIC,
            title,
            body,
            data={
                "type": "emergency",
                "reportId": payload.get("reportId", ""),
                "location": payload.get("location", ""),
            },
        )
    except Exception as exc:  # noqa: BLE001
        return jsonify({"error": str(exc)}), 502

    return jsonify({"sent": True, "id": message_id})


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000, debug=True)
