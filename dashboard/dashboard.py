"""Smart Campus Security System — Security Admin Dashboard (Streamlit).

Run:
    pip install -r requirements.txt
    streamlit run dashboard.py

Connects to the live `scss-fedpolyede` Firestore when a service account is
configured (see documentation/DASHBOARD_SETUP.md). Otherwise it runs on
synthetic data so you can explore the UI immediately.
"""

from __future__ import annotations

import base64
import hashlib
import hmac
import json
import os
import time

import folium
import pandas as pd
import streamlit as st
from folium.plugins import HeatMap, MarkerCluster
from streamlit_folium import st_folium

import analytics
import auth
import charts
import firestore_service
from data_source import CATEGORIES, load_reports

st.set_page_config(
    page_title="SCSS Security Dashboard",
    page_icon="🛡️",
    layout="wide",
)

# Federal Polytechnic Ede — campus centre for the crime map.
CAMPUS_LAT, CAMPUS_LON = 7.7405, 4.4373

STATUS_LABELS = {
    "received": "Report Received",
    "underInvestigation": "Under Investigation",
    "resolved": "Resolved",
    "dismissed": "Dismissed",
}
STATUS_COLORS = {
    "received": "#2563EB",
    "underInvestigation": "#D97706",
    "resolved": "#16A34A",
    "dismissed": "#9CA3AF",
}
STATUS_KEYS = list(STATUS_LABELS.keys())
NOTIF_TYPES = ["securityAlert", "emergency", "announcement"]
NOTIF_LABELS = {
    "securityAlert": "Security Alert",
    "emergency": "Emergency",
    "announcement": "Announcement",
}
# Pages that require report data. Crime Map is intentionally excluded so the
# Federal Polytechnic Ede map always renders, even with zero reports.
REPORT_PAGES = {"Overview", "Reports", "AI Analytics"}

ROLE_LABELS = {
    "staff": "Staff",
    "security": "Security Officer",
    "admin": "Administrator",
}
ALLOWED_ROLES = ("staff", "security", "admin")

_LOGO = os.path.join(
    os.path.dirname(__file__), "..", "mobile_app", "assets", "images", "logo.png"
)

CSS = """
<style>
:root { --brand:#1B4D3E; --brand2:#2E7D5B; }
.block-container { padding-top: 1.4rem; max-width: 1250px; }
#MainMenu, footer { visibility: hidden; }

.hero {
  background: linear-gradient(120deg,#0F3A2C,#2E7D5B);
  color:#fff; padding:22px 26px; border-radius:20px; margin-bottom:20px;
  display:flex; align-items:center; justify-content:space-between;
  flex-wrap:wrap; gap:12px;
  box-shadow:0 8px 24px rgba(15,58,44,.18);
}
.hero h1 { margin:0; font-size:26px; font-weight:800; letter-spacing:.5px; }
.hero p  { margin:3px 0 0; opacity:.85; font-size:14px; }
.pill { padding:6px 14px; border-radius:30px; font-size:12px; font-weight:700; }
.pill-live   { background:#DCFCE7; color:#166534; }
.pill-sample { background:#FEF3C7; color:#92400E; }

.kpi {
  border:1px solid #E6EAE8; border-radius:18px; padding:18px 18px 16px;
  background:#fff; height:100%; transition:transform .12s, box-shadow .12s;
}
.kpi:hover { transform:translateY(-3px); box-shadow:0 10px 22px rgba(0,0,0,.06); }
.kpi .ic { width:44px; height:44px; border-radius:13px; display:flex;
  align-items:center; justify-content:center; font-size:22px; margin-bottom:12px; }
.kpi .val { font-size:30px; font-weight:800; line-height:1; color:#111827; }
.kpi .lab { color:#6B7280; font-size:13px; margin-top:5px; font-weight:600; }

.badge { padding:4px 12px; border-radius:30px; font-size:12px; font-weight:700;
  color:#fff; display:inline-block; }
.card { border:1px solid #E6EAE8; border-radius:18px; padding:18px; background:#fff; }
.note { border-left:4px solid var(--brand2); background:#F3F6F4; padding:12px 16px;
  border-radius:10px; }

/* ---- Mobile / small-screen responsiveness ---- */
@media (max-width: 640px) {
  /* stack every st.columns() row full-width instead of cramming side-by-side */
  div[data-testid="stHorizontalBlock"] { flex-wrap:wrap !important; gap:12px !important; }
  div[data-testid="stHorizontalBlock"] > div[data-testid="stColumn"] {
    flex:1 1 100% !important; width:100% !important; min-width:100% !important;
  }
  .block-container { padding-left:.7rem; padding-right:.7rem; }
  .hero { flex-direction:column; align-items:flex-start; padding:18px 18px; }
  .hero h1 { font-size:21px; }
  .hero p  { font-size:13px; }
  .kpi { padding:14px 14px 12px; }
  .kpi .val { font-size:26px; }
  /* let wide tables/charts scroll instead of overflowing the viewport */
  div[data-testid="stDataFrame"], div[data-testid="stPlotlyChart"] { overflow-x:auto; }
}
</style>
"""


# ---------------------------------------------------------------------------
@st.cache_data(ttl=60)
def _get_data() -> tuple[pd.DataFrame, str]:
    return load_reports()


def _refresh():
    _get_data.clear()


def _reporter(row: pd.Series) -> str:
    if bool(row.get("isAnonymous")):
        return "Anonymous"
    return str(row.get("reporterName") or row.get("reporterId") or "—")


def _badge(status: str) -> str:
    color = STATUS_COLORS.get(status, "#6B7280")
    label = STATUS_LABELS.get(status, status)
    return f'<span class="badge" style="background:{color}">{label}</span>'


def _hero(live: bool, role: str | None = None) -> None:
    pill = (
        '<span class="pill pill-live">● Live Firestore</span>'
        if live
        else '<span class="pill pill-sample">● Sample data</span>'
    )
    role_pill = (
        f'<span class="pill" style="background:#ffffff33;color:#fff;margin-right:8px">'
        f'{ROLE_LABELS.get(role, role)}</span>'
        if role
        else ""
    )
    title = {
        "admin": "Admin Command Center",
        "security": "Security Operations",
        "staff": "Campus Safety Dashboard",
    }.get(role, "Campus Security Dashboard")
    st.markdown(
        f"""
        <div class="hero">
          <div>
            <h1>🛡️ {title}</h1>
            <p>Security Unit — Federal Polytechnic Ede</p>
          </div>
          <div>{role_pill}{pill}</div>
        </div>
        """,
        unsafe_allow_html=True,
    )


def _emergency_banner(df: pd.DataFrame) -> None:
    """Prominent alert for unresolved Emergency SOS reports, shown on every
    page so officers can respond immediately."""
    if df.empty or "isEmergency" not in df.columns:
        return
    active = df[
        (df["isEmergency"]) & (df["status"].isin(["received", "underInvestigation"]))
    ]
    if active.empty:
        return
    rows = ""
    for _, r in active.head(5).iterrows():
        when = r.get("createdAt")
        when_txt = when.strftime("%d %b, %H:%M") if pd.notna(when) else ""
        rows += (
            f"<div style='margin-top:4px;font-size:13px'>📍 "
            f"{r.get('locationLabel') or '—'} &nbsp;·&nbsp; {when_txt}</div>"
        )
    st.markdown(
        f"""<div style="background:#FEE2E2;border:1px solid #DC2626;
          border-radius:14px;padding:14px 18px;margin-bottom:16px">
          <span style="font-weight:800;color:#B91C1C;font-size:16px">
            🚨 {len(active)} ACTIVE EMERGENCY SOS</span>
          {rows}
        </div>""",
        unsafe_allow_html=True,
    )


def _kpi_row(items: list[tuple[str, object, str, str]]) -> None:
    cols = st.columns(len(items))
    for col, (label, value, icon, color) in zip(cols, items):
        col.markdown(
            f"""
            <div class="kpi">
              <div class="ic" style="background:{color}1A;color:{color}">{icon}</div>
              <div class="val">{value}</div>
              <div class="lab">{label}</div>
            </div>
            """,
            unsafe_allow_html=True,
        )


# ---------------------------------------------------------------------------
# Login (Firebase Auth — sign in with the mobile-app account)
# ---------------------------------------------------------------------------
# ---------------------------------------------------------------------------
# Session persistence: keep the user signed in for 10 minutes across page
# reloads by storing a short, HMAC-signed token in the URL query string.
# ---------------------------------------------------------------------------
SESSION_TTL = 600  # seconds (10 minutes)


def _session_secret() -> bytes:
    secret = None
    try:
        secret = st.secrets.get("dashboard_password")  # stable per deployment
    except Exception:
        secret = None
    secret = secret or auth.web_api_key() or "scss-session-secret"
    return str(secret).encode("utf-8")


def _make_session_token(user: dict) -> str:
    payload = {
        "uid": user["uid"],
        "role": user["role"],
        "name": user.get("name", ""),
        "exp": int(time.time()) + SESSION_TTL,
    }
    raw = base64.urlsafe_b64encode(json.dumps(payload).encode()).decode()
    sig = hmac.new(_session_secret(), raw.encode(), hashlib.sha256).hexdigest()[:24]
    return f"{raw}.{sig}"


def _read_session_token(tok: str) -> dict | None:
    try:
        raw, sig = tok.split(".", 1)
        expected = hmac.new(_session_secret(), raw.encode(), hashlib.sha256).hexdigest()[:24]
        if not hmac.compare_digest(sig, expected):
            return None
        payload = json.loads(base64.urlsafe_b64decode(raw.encode()).decode())
        if int(payload.get("exp", 0)) < int(time.time()):
            return None  # expired
        return {"uid": payload["uid"], "role": payload["role"],
                "name": payload.get("name", "")}
    except Exception:
        return None


def _clear_session_token() -> None:
    try:
        if "s" in st.query_params:
            del st.query_params["s"]
    except Exception:
        pass


def _login() -> dict | None:
    if st.session_state.get("user"):
        return st.session_state["user"]

    # Restore a still-valid session from the signed token in the URL so a page
    # refresh within 10 minutes does not force the user to sign in again.
    tok = st.query_params.get("s")
    if tok:
        restored = _read_session_token(tok)
        if restored:
            st.session_state["user"] = restored
            return restored
        _clear_session_token()  # expired or tampered

    _, mid, _ = st.columns([1, 1.4, 1])
    with mid:
        st.write("")
        st.write("")
        if os.path.exists(_LOGO):
            lc = st.columns([1, 1, 1])
            lc[1].image(_LOGO, width=90)
        st.markdown(
            "<h3 style='text-align:center'>SCSS Security Dashboard</h3>"
            "<p style='text-align:center;color:#6B7280'>"
            "Sign in with your SCSS account</p>",
            unsafe_allow_html=True,
        )
        with st.form("login"):
            email = st.text_input("Email", placeholder="you@fedpolyede.edu.ng")
            pw = st.text_input("Password", type="password", placeholder="Password")
            ok = st.form_submit_button("Sign in", use_container_width=True,
                                       type="primary")
        if ok:
            try:
                uid = auth.sign_in(email, pw)
            except auth.AuthError as exc:
                st.error(str(exc))
                return None
            profile = firestore_service.get_user(uid) or {}
            role = profile.get("role", "student")
            if role not in ALLOWED_ROLES:
                st.error("This dashboard is for staff and security personnel only. "
                         "Students use the mobile app.")
                return None
            st.session_state["user"] = {
                "uid": uid,
                "role": role,
                "name": profile.get("fullName") or email,
            }
            # persist the session for 10 minutes across page reloads
            st.query_params["s"] = _make_session_token(st.session_state["user"])
            st.rerun()

        with st.expander("🔑 Forgot password?"):
            reset_email = st.text_input(
                "Account email", key="reset_email",
                placeholder="you@fedpolyede.edu.ng",
            )
            if st.button("Send reset link", use_container_width=True):
                try:
                    auth.send_password_reset(reset_email)
                    st.success("Password reset email sent. Check your inbox "
                               "(and spam) for the link.")
                except auth.AuthError as exc:
                    st.error(str(exc))

        st.caption("Access is limited to staff, security and admin accounts.")
    return None


# ---------------------------------------------------------------------------
def main() -> None:
    st.markdown(CSS, unsafe_allow_html=True)

    # Real login when Firestore is configured; demo admin in sample mode.
    if firestore_service.is_available():
        user = _login()
        if not user:
            return
    else:
        user = {"uid": "demo", "role": "admin", "name": "Demo Admin"}

    role = user["role"]
    is_admin = role == "admin"
    can_manage = role in ("security", "admin")

    df, source = _get_data()
    live = source == "firestore"

    # Staff: read-only. Security: manage reports + alerts (no user admin, no
    # delete). Admin: everything, including user management and deletion.
    if role == "staff":
        pages = ["Overview", "Crime Map", "Announcements"]
    elif role == "security":
        pages = ["Overview", "Reports", "Crime Map", "AI Analytics", "Announcements"]
    else:  # admin
        pages = ["Overview", "Reports", "Crime Map", "AI Analytics",
                 "Users", "Announcements"]

    with st.sidebar:
        if os.path.exists(_LOGO):
            st.image(_LOGO, width=64)
        st.title("SCSS")
        st.caption("Federal Polytechnic Ede")
        st.markdown(
            f"<div class='card' style='padding:10px 12px'>"
            f"<b>{user['name']}</b><br>"
            f"<span style='color:#2E7D5B;font-size:12px;font-weight:600'>"
            f"{ROLE_LABELS.get(role, role)}</span></div>",
            unsafe_allow_html=True,
        )
        st.write("")
        page = st.radio("Navigate", pages, label_visibility="collapsed")
        st.divider()
        if st.button("🔄 Refresh data", use_container_width=True):
            _refresh()
            st.rerun()
        if st.session_state.get("user") and st.button(
            "🔒 Sign out", use_container_width=True
        ):
            st.session_state.pop("user", None)
            _clear_session_token()
            st.rerun()
        st.divider()
        if live:
            st.success("Live Firestore data")
        else:
            st.warning("Sample data")

    _hero(live, role)
    _emergency_banner(df)

    if role == "staff":
        st.info("👋 Staff view — read-only. You can see campus safety stats, the "
                "crime map and announcements.")

    if page in REPORT_PAGES and df.empty:
        st.markdown(
            '<div class="note">📭 <b>No reports yet.</b> Submit one from the mobile '
            "app, then click <b>Refresh data</b>.</div>",
            unsafe_allow_html=True,
        )
        return

    if page == "Overview":
        _overview(df)
    elif page == "Reports":
        _reports(df, live, is_admin)
    elif page == "Crime Map":
        _crime_map(df)
    elif page == "AI Analytics":
        _ai_analytics(df)
    elif page == "Users" and is_admin:
        _users(live)
    elif page == "Announcements":
        _announcements(live, can_manage)


# ---------------------------------------------------------------------------
def _overview(df: pd.DataFrame) -> None:
    k = analytics.kpis(df)
    _kpi_row(
        [
            ("Total Reports", k["total"], "📋", "#1B4D3E"),
            ("Today", k["today"], "📅", "#2563EB"),
            ("Pending", k["pending"], "⏳", "#D97706"),
            ("Investigating", k["investigating"], "🔎", "#7C3AED"),
            ("Resolved", k["resolved"], "✅", "#16A34A"),
        ]
    )
    st.write("")
    left, right = st.columns(2)
    with left:
        st.plotly_chart(charts.category_bar(df), use_container_width=True)
    with right:
        st.plotly_chart(charts.status_pie(df), use_container_width=True)

    timed = df.dropna(subset=["createdAt"])
    if not timed.empty:
        st.plotly_chart(charts.monthly_trend(timed), use_container_width=True)

    st.subheader("🔥 Top Crime Hotspots")
    st.dataframe(analytics.hotspots(df), use_container_width=True, hide_index=True)


# ---------------------------------------------------------------------------
def _reports(df: pd.DataFrame, live: bool, can_delete: bool = False) -> None:
    st.subheader("🗂️ Reports Management")
    with st.expander("Filters", expanded=False):
        fcol1, fcol2 = st.columns(2)
        cats = fcol1.multiselect("Category", CATEGORIES, default=CATEGORIES)
        statuses = fcol2.multiselect(
            "Status", STATUS_KEYS, default=STATUS_KEYS,
            format_func=lambda s: STATUS_LABELS.get(s, s),
        )
    view = df[df["category"].isin(cats) & df["status"].isin(statuses)].copy()
    if view.empty:
        st.info("No reports match the current filters.")
        return

    table = pd.DataFrame(
        {
            "Report ID": view["id"].str.slice(0, 8),
            "Reporter": view.apply(_reporter, axis=1),
            "Crime Type": view["category"],
            "Location": view["locationLabel"].replace("", "—"),
            "Time": view["createdAt"],
            "Status": view["status"].map(lambda s: STATUS_LABELS.get(s, s)),
        }
    )
    st.caption("Click a row to manage that report.")
    event = st.dataframe(
        table,
        use_container_width=True,
        hide_index=True,
        on_select="rerun",
        selection_mode="single-row",
        column_config={
            "Time": st.column_config.DatetimeColumn("Time", format="DD MMM YYYY, HH:mm"),
        },
        key="reports_tbl",
    )
    rows = event.selection.rows if event and event.selection else []
    if not rows:
        st.info("⬆️ Select a report row above to view details and take action.")
        return

    row = view.iloc[rows[0]]
    st.divider()
    dcol, acol = st.columns([3, 2])
    with dcol:
        st.markdown(
            f"### {row['category']} &nbsp; {_badge(row['status'])}",
            unsafe_allow_html=True,
        )
        st.caption(f"👤 {_reporter(row)}  ·  🕑 {row['createdAt']}  ·  📍 "
                   f"{row.get('locationLabel') or '—'}")
        st.write(row.get("description") or "_No description provided._")
        if row.get("aiPredictedCategory"):
            conf = row.get("aiConfidence")
            conf_txt = f" · {conf * 100:.0f}% confidence" if pd.notna(conf) else ""
            st.markdown(f"🧠 **AI:** {row['aiPredictedCategory']}{conf_txt}")
        photos = row.get("photoUrls") or []
        if isinstance(photos, list) and photos:
            st.image(photos, width=150)
        if pd.notna(row.get("latitude")) and pd.notna(row.get("longitude")):
            st.map(
                pd.DataFrame({"lat": [row["latitude"]], "lon": [row["longitude"]]}),
                zoom=15,
            )

    with acol:
        st.markdown("#### Actions")
        new_status = st.selectbox(
            "Status", STATUS_KEYS,
            index=STATUS_KEYS.index(row["status"]) if row["status"] in STATUS_KEYS else 0,
            format_func=lambda s: STATUS_LABELS.get(s, s),
        )
        officer = st.text_input("Assigned officer", value=row.get("assignedOfficer") or "")
        comment = st.text_area("Officer comment", value=row.get("officerComment") or "")
        if not live:
            st.info("Connect Firestore to enable saving.")
        if st.button("💾 Save changes", use_container_width=True, type="primary",
                     disabled=not live):
            try:
                firestore_service.update_report(
                    row["id"],
                    {"status": new_status, "assignedOfficer": officer or None,
                     "officerComment": comment or None},
                )
                _refresh()
                st.success("Report updated.")
                st.rerun()
            except Exception as exc:
                st.error(f"Update failed: {exc}")

        if can_delete:
            if st.button("🗑️ Delete report", use_container_width=True,
                         disabled=not live):
                try:
                    firestore_service.delete_report(row["id"])
                    _refresh()
                    st.success("Report deleted.")
                    st.rerun()
                except Exception as exc:
                    st.error(f"Delete failed: {exc}")
        else:
            st.caption("🔒 Only administrators can delete reports.")


# ---------------------------------------------------------------------------
def _popup_html(row: pd.Series) -> str:
    status = str(row.get("status", "received"))
    color = STATUS_COLORS.get(status, "#6B7280")
    when = row.get("createdAt")
    when_txt = when.strftime("%d %b %Y, %H:%M") if pd.notna(when) else "—"
    parts = [
        f"<div style='font-family:sans-serif;width:220px'>",
        f"<div style='font-weight:700;font-size:14px;color:#1B4D3E'>"
        f"{row.get('category', 'Report')}</div>",
        f"<span style='background:{color};color:#fff;padding:2px 8px;"
        f"border-radius:12px;font-size:11px'>{STATUS_LABELS.get(status, status)}</span>",
        f"<div style='margin-top:6px;font-size:12px'>📍 "
        f"{row.get('locationLabel') or '—'}</div>",
        f"<div style='font-size:12px;color:#555'>👤 {_reporter(row)} · 🕑 {when_txt}</div>",
    ]
    desc = str(row.get("description") or "").strip()
    if desc:
        parts.append(f"<div style='margin-top:5px;font-size:12px'>"
                     f"{desc[:120]}{'…' if len(desc) > 120 else ''}</div>")
    if row.get("aiPredictedCategory"):
        conf = row.get("aiConfidence")
        ct = f" · {conf * 100:.0f}%" if pd.notna(conf) else ""
        parts.append(f"<div style='margin-top:4px;font-size:11px;color:#7C3AED'>"
                     f"🧠 AI: {row['aiPredictedCategory']}{ct}</div>")
    photos = row.get("photoUrls") or []
    if isinstance(photos, list) and photos:
        parts.append(f"<img src='{photos[0]}' style='margin-top:6px;width:100%;"
                     f"border-radius:6px'/>")
    parts.append("</div>")
    return "".join(parts)


def _crime_map(df: pd.DataFrame) -> None:
    st.subheader("🗺️ Crime Map — Federal Polytechnic Ede")

    if not df.empty and {"latitude", "longitude"}.issubset(df.columns):
        geo = df.dropna(subset=["latitude", "longitude"]).copy()
    else:
        geo = pd.DataFrame()

    fmap = folium.Map(
        location=[CAMPUS_LAT, CAMPUS_LON], zoom_start=16, tiles=None,
        control_scale=True,
    )
    # Switchable base layers: street, light, and satellite.
    folium.TileLayer("OpenStreetMap", name="Street").add_to(fmap)
    folium.TileLayer("CartoDB positron", name="Light").add_to(fmap)
    folium.TileLayer(
        tiles="https://server.arcgisonline.com/ArcGIS/rest/services/"
        "World_Imagery/MapServer/tile/{z}/{y}/{x}",
        attr="Tiles © Esri", name="Satellite",
    ).add_to(fmap)

    folium.Marker(
        [CAMPUS_LAT, CAMPUS_LON],
        tooltip="Federal Polytechnic Ede",
        icon=folium.Icon(color="green", icon="graduation-cap", prefix="fa"),
    ).add_to(fmap)

    if not geo.empty:
        cluster = MarkerCluster(name="Incidents").add_to(fmap)
        for _, r in geo.iterrows():
            folium.Marker(
                [r["latitude"], r["longitude"]],
                tooltip=f"{r.get('category', 'Report')} — {r.get('locationLabel') or ''}",
                popup=folium.Popup(_popup_html(r), max_width=250),
                icon=folium.Icon(color="red", icon="triangle-exclamation", prefix="fa"),
            ).add_to(cluster)

        heat = folium.FeatureGroup(name="Heatmap", show=False).add_to(fmap)
        HeatMap(geo[["latitude", "longitude"]].values.tolist(), radius=22).add_to(heat)

    folium.LayerControl(collapsed=False).add_to(fmap)
    st_folium(fmap, use_container_width=True, height=540, returned_objects=[])

    if geo.empty:
        st.caption("Showing Federal Polytechnic Ede. Reported crime locations will "
                   "appear as pins — switch to Satellite via the layer control (top-right).")
    else:
        st.caption(f"📍 {len(geo)} reported location(s). Click a pin for full details; "
                   "toggle Street / Satellite / Heatmap top-right.")

    if not df.empty and "locationLabel" in df.columns:
        st.subheader("🔥 Hotspots")
        st.dataframe(analytics.hotspots(df), use_container_width=True, hide_index=True)


# ---------------------------------------------------------------------------
def _ai_analytics(df: pd.DataFrame) -> None:
    st.subheader("🧠 AI Analytics")
    common = analytics.most_common_crimes(df, top=3)
    forecast = analytics.predict_next_week(df.dropna(subset=["createdAt"]))
    items = [(n, c, "⚠️", "#D97706") for n, c in common]
    items.append(("Forecast next week", f"{forecast:.0f}", "🔮", "#7C3AED"))
    _kpi_row(items)

    st.write("")
    st.plotly_chart(charts.category_bar(df), use_container_width=True)
    st.plotly_chart(charts.category_by_location_heatmap(df), use_container_width=True)

    if "aiConfidence" in df and df["aiConfidence"].notna().any():
        means = df.dropna(subset=["aiConfidence"]).groupby("category")["aiConfidence"].mean()
        st.plotly_chart(charts.confidence_bar(means), use_container_width=True)


# ---------------------------------------------------------------------------
def _users(live: bool) -> None:
    st.subheader("👥 User Management")
    if not live:
        st.info("Connect Firestore to manage users.")
        return
    users = firestore_service.load_users()
    if users.empty:
        st.info("No users found yet.")
        return

    roles = users["role"] if "role" in users else pd.Series(dtype=str)
    _kpi_row(
        [
            ("Total Users", len(users), "👥", "#1B4D3E"),
            ("Students", int((roles == "student").sum()), "🎓", "#2563EB"),
            ("Staff", int((roles == "staff").sum()), "🧑‍🏫", "#D97706"),
            ("Security", int(roles.isin(["security", "admin"]).sum()), "🛡️", "#16A34A"),
        ]
    )
    st.write("")
    show_cols = [c for c in ["fullName", "email", "role", "phone", "uid"] if c in users]
    st.dataframe(users[show_cols], use_container_width=True, hide_index=True)

    st.markdown("#### Change a user's role")
    c1, c2, c3 = st.columns([2, 2, 1])
    uid = c1.selectbox(
        "User", users["uid"].tolist(),
        format_func=lambda u: (users.loc[users["uid"] == u, "fullName"].values[0]
                               if "fullName" in users else u),
    )
    role = c2.selectbox("Role", ["student", "staff", "security", "admin"])
    c3.write("")
    c3.write("")
    if c3.button("Update", use_container_width=True, type="primary"):
        try:
            firestore_service.update_user_role(uid, role)
            st.success("Role updated.")
        except Exception as exc:
            st.error(f"Failed: {exc}")


# ---------------------------------------------------------------------------
def _announcements(live: bool, can_post: bool = True) -> None:
    st.subheader("📣 Announcements & Alerts")
    if can_post:
        st.caption("Post an announcement, security alert or emergency to all app users.")
    else:
        st.caption("Campus announcements and safety alerts from the Security Unit.")

    if can_post:
        if not live:
            st.info("Connect Firestore to post announcements.")
        with st.container(border=True):
            with st.form("broadcast", clear_on_submit=True):
                ntype = st.selectbox(
                    "Type", NOTIF_TYPES, format_func=lambda t: NOTIF_LABELS.get(t, t)
                )
                title = st.text_input("Title", placeholder="e.g. Increased night patrols")
                body = st.text_area("Message", placeholder="Write the announcement…")
                submitted = st.form_submit_button("📣 Post announcement", type="primary",
                                                  disabled=not live)
            if submitted:
                if not title or not body:
                    st.warning("Title and message are required.")
                else:
                    try:
                        firestore_service.broadcast_notification(title, body, ntype)
                        st.success("📣 Announcement posted and pushed to all "
                                   "subscribed phones.")
                        st.rerun()
                    except firestore_service.PushError as exc:
                        st.warning("Saved to the app, but the phone push failed: "
                                   f"{exc}")
                    except Exception as exc:
                        st.error(f"Failed: {exc}")

    st.markdown("#### Recent broadcasts")
    notes = firestore_service.load_notifications()
    if notes.empty:
        st.caption("No announcements posted yet.")
        return
    for _, n in notes.iterrows():
        color = {
            "emergency": "#D32F2F",
            "securityAlert": "#D97706",
            "announcement": "#1B4D3E",
        }.get(n.get("type"), "#6B7280")
        when = n.get("createdAt")
        when_txt = when.strftime("%d %b %Y, %H:%M") if pd.notna(when) else ""
        st.markdown(
            f"""<div class="card" style="margin-bottom:10px">
              <span class="badge" style="background:{color}">
                {NOTIF_LABELS.get(n.get('type'), n.get('type'))}</span>
              <b style="margin-left:8px">{n.get('title','')}</b>
              <span style="color:#9CA3AF;float:right;font-size:12px">{when_txt}</span>
              <div style="margin-top:6px;color:#374151">{n.get('body','')}</div>
            </div>""",
            unsafe_allow_html=True,
        )


if __name__ == "__main__":
    main()
