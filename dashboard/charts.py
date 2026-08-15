"""Plotly chart builders for the dashboard, styled to the SCSS brand."""

from __future__ import annotations

import pandas as pd
import plotly.express as px
import plotly.graph_objects as go

BRAND = "#1B4D3E"
BRAND_LIGHT = "#2E7D5B"
GREEN_SEQ = ["#0F3A2C", "#1B4D3E", "#2E7D5B", "#4CA37E", "#7DC4A5", "#B7E1CE"]

STATUS_COLORS = {
    "received": "#2563EB",
    "underInvestigation": "#D97706",
    "resolved": "#16A34A",
    "dismissed": "#9CA3AF",
}
STATUS_LABELS = {
    "received": "Report Received",
    "underInvestigation": "Under Investigation",
    "resolved": "Resolved",
    "dismissed": "Dismissed",
}


def _style(fig: go.Figure, height: int = 360) -> go.Figure:
    fig.update_layout(
        template="plotly_white",
        height=height,
        margin=dict(l=10, r=10, t=48, b=10),
        font=dict(family="sans-serif", size=13, color="#1A2321"),
        title_font=dict(size=16, color=BRAND),
        paper_bgcolor="rgba(0,0,0,0)",
        plot_bgcolor="rgba(0,0,0,0)",
    )
    return fig


def category_bar(df: pd.DataFrame) -> go.Figure:
    counts = df["category"].value_counts().sort_values()
    fig = px.bar(
        x=counts.values,
        y=counts.index,
        orientation="h",
        labels={"x": "Reports", "y": ""},
        title="Reports by Crime Category",
        color=counts.values,
        color_continuous_scale=["#7DC4A5", BRAND],
    )
    fig.update_layout(coloraxis_showscale=False)
    return _style(fig, 400)


def status_pie(df: pd.DataFrame) -> go.Figure:
    counts = df["status"].value_counts()
    fig = px.pie(
        names=[STATUS_LABELS.get(s, s) for s in counts.index],
        values=counts.values,
        title="Case Status Distribution",
        hole=0.5,
        color=counts.index,
        color_discrete_map={
            STATUS_LABELS.get(k, k): v for k, v in STATUS_COLORS.items()
        },
    )
    fig.update_traces(textposition="inside", textinfo="percent")
    return _style(fig, 400)


def monthly_trend(df: pd.DataFrame) -> go.Figure:
    weekly = (
        df.set_index("createdAt").resample("W").size().rename("reports").reset_index()
    )
    fig = px.area(
        weekly,
        x="createdAt",
        y="reports",
        markers=True,
        title="Weekly Report Volume",
        labels={"createdAt": "Week", "reports": "Reports"},
    )
    fig.update_traces(
        line_color=BRAND, fillcolor="rgba(46,125,91,0.15)", marker_color=BRAND
    )
    return _style(fig, 340)


def category_by_location_heatmap(df: pd.DataFrame) -> go.Figure:
    pivot = df.pivot_table(
        index="locationLabel",
        columns="category",
        values="id",
        aggfunc="count",
        fill_value=0,
    )
    fig = px.imshow(
        pivot,
        aspect="auto",
        color_continuous_scale="Greens",
        title="Crime Type by Location",
        labels=dict(color="Reports"),
    )
    return _style(fig, 420)


def confidence_bar(series: pd.Series) -> go.Figure:
    fig = px.bar(
        x=series.index,
        y=series.values,
        title="Mean AI Confidence by Category",
        labels={"x": "", "y": "Confidence"},
        color=series.values,
        color_continuous_scale=["#7DC4A5", BRAND],
    )
    fig.update_layout(coloraxis_showscale=False, yaxis_range=[0, 1])
    return _style(fig, 340)
