"""Lightweight analytics helpers: KPIs, hotspot aggregation, simple trend
prediction. Kept dependency-light (pandas/numpy only) so it runs anywhere.
"""

from __future__ import annotations

import numpy as np
import pandas as pd


def kpis(df: pd.DataFrame) -> dict[str, int]:
    today = pd.Timestamp.now(tz="UTC").normalize()
    todays = df[df["createdAt"] >= today]
    return {
        "total": len(df),
        "today": len(todays),
        "pending": int((df["status"] == "received").sum()),
        "investigating": int((df["status"] == "underInvestigation").sum()),
        "resolved": int((df["status"] == "resolved").sum()),
    }


def hotspots(df: pd.DataFrame, top: int = 5) -> pd.DataFrame:
    """Aggregate reports per named location as a simple hotspot table."""
    grouped = (
        df.groupby("locationLabel")
        .agg(
            reports=("id", "count"),
            lat=("latitude", "mean"),
            lng=("longitude", "mean"),
        )
        .sort_values("reports", ascending=False)
        .reset_index()
    )
    return grouped.head(top)


def most_common_crimes(df: pd.DataFrame, top: int = 3) -> list[tuple[str, int]]:
    counts = df["category"].value_counts().head(top)
    return list(zip(counts.index.tolist(), counts.values.tolist()))


def predict_next_week(df: pd.DataFrame) -> float:
    """Naive linear-trend forecast of next week's report count.

    Fits a first-degree polynomial to the weekly counts and extrapolates one
    step. Intended as an illustrative baseline, not a production forecaster.
    """
    weekly = df.set_index("createdAt").resample("W").size()
    if len(weekly) < 2:
        return float(weekly.mean() if len(weekly) else 0.0)
    y = weekly.values.astype(float)
    x = np.arange(len(y))
    slope, intercept = np.polyfit(x, y, 1)
    return max(0.0, float(slope * len(y) + intercept))
