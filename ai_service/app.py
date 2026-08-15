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

from flask import Flask, jsonify, request
from flask_cors import CORS

import prediction

app = Flask(__name__)
CORS(app)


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


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000, debug=True)
