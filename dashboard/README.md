# SCSS Admin Dashboard (Streamlit)

Interactive monitoring dashboard for the Security Unit: KPIs, charts, crime map,
hotspot heatmap, and a filterable reports table.

> **Python version:** use **3.11 or 3.12** for the pinned stack.

## Run

```bash
python -m venv .venv
# Windows:  .venv\Scripts\activate
# macOS/Linux: source .venv/bin/activate
pip install -r requirements.txt
streamlit run dashboard.py
```

Opens at `http://localhost:8501`. Ships with **synthetic data** so it runs with
zero configuration.

## What's included
- **KPI cards** — total, today, pending, investigating, resolved
- **Charts** ([charts.py](charts.py)) — category bar, status pie, weekly trend
  line, crime-type-by-location heatmap
- **Crime map** — incident points via `st.map`
- **Hotspots** ([analytics.py](analytics.py)) — top locations by report count
- **Naive forecast** — linear-trend estimate of next week's report volume
- **Filters** — by category and status (sidebar)

## Connecting live Firestore data
Implement `load_reports_from_firestore()` in
[data_source.py](data_source.py) using `firebase-admin` and point
`load_reports()` at it. Column names already match the Firestore
`crime_reports` schema.

## Deploy
Streamlit Community Cloud: push to GitHub and point it at `dashboard/dashboard.py`.
