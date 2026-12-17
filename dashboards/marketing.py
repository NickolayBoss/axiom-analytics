"""Day 27: campaign and channel dashboard."""
import os
import pandas as pd
import psycopg
import streamlit as st

@st.cache_data(ttl=60)
def fetch(query, dsn):
    with psycopg.connect(dsn, connect_timeout=5) as conn:
        with conn.cursor() as cur:
            cur.execute("SET TRANSACTION READ ONLY")
            cur.execute("SET LOCAL statement_timeout = '15s'")
            cur.execute(query)
            return pd.DataFrame(cur.fetchall(), columns=[c.name for c in cur.description])

def ratio(n, d, scale=1):
    return float(n / d) * scale if pd.notna(d) and d != 0 and pd.notna(n) else None

def fmt(v, suffix="", digits=2):
    return "N/A" if v is None or pd.isna(v) else f"{v:,.{digits}f}{suffix}"

def filtered(data, fields):
    for field in fields:
        options = sorted(data[field].dropna().unique().tolist())
        selected = st.sidebar.multiselect(field.replace("_", " ").title(), options, default=options)
        data = data[data[field].isin(selected)]
    return data

def load():
    if st.sidebar.button("Refresh data"):
        fetch.clear()
    try:
        data = fetch(QUERY, os.environ.get("AXIOM_DSN", ""))
    except psycopg.Error:
        st.error("Database unavailable or BI mart missing. Check Day 24 acceptance.")
        st.stop()
    if data.empty:
        st.warning("No data available.")
        st.stop()
    return data

QUERY = """SELECT campaign_id, campaign_name, channel, spend, sessions,
purchasing_sessions, orders, revenue, new_buyers
FROM bi.marketing_campaign ORDER BY campaign_id NULLS LAST"""

st.set_page_config(page_title="AXIOM | Marketing", layout="wide")
st.title("AXIOM Analytics | Marketing")
st.caption("Synthetic 2025 UTC data • Whole-campaign spend • CU")
data = load()
data["channel"] = data.channel.fillna("Unattributed")
data["campaign_label"] = [
    "Unattributed" if pd.isna(i) else f"{name} [{int(i)}]"
    for i, name in zip(data.campaign_id, data.campaign_name)
]
data = filtered(data, ["channel", "campaign_label"])
if data.empty:
    st.warning("No campaigns match the filters.")
    st.stop()

def efficiency(frame):
    known = frame[frame.campaign_id.notna() & frame.spend.notna()]
    spend = known.spend.sum() if len(known) else None
    return spend, ratio(known.revenue.sum(), spend), ratio(spend, known.new_buyers.sum())

spend, roas, cac = efficiency(data)
cards = st.columns(3)
cards[0].metric("Revenue (all selected)", fmt(data.revenue.sum(), " CU"))
cards[1].metric("Sessions", fmt(data.sessions.sum(), digits=0))
cards[2].metric("Session conversion", fmt(ratio(data.purchasing_sessions.sum(), data.sessions.sum(), 100), "%"))
cards = st.columns(3)
cards[0].metric("Known campaign spend", fmt(spend, " CU"))
cards[1].metric("ROAS (known spend)", fmt(roas, "x"))
cards[2].metric("CAC (known spend)", fmt(cac, " CU"))
rows = []
for channel, group in data.groupby("channel"):
    cost, r, c = efficiency(group)
    rows.append(dict(channel=channel, revenue=group.revenue.sum(), spend=cost,
                     sessions=group.sessions.sum(), conversion_pct=ratio(group.purchasing_sessions.sum(), group.sessions.sum(), 100),
                     roas=r, cac=c))
summary = pd.DataFrame(rows).set_index("channel")
st.subheader("Revenue and known spend by channel")
st.bar_chart(summary[["revenue", "spend"]].astype(float))
st.subheader("Channel conversion (%)")
st.bar_chart(summary["conversion_pct"].astype(float))
st.subheader("Channel efficiency")
st.dataframe(summary)
data["conversion_pct"] = [ratio(p, s, 100) for p, s in zip(data.purchasing_sessions, data.sessions)]
data["roas"] = [ratio(r, s) for r, s in zip(data.revenue, data.spend)]
data["cac"] = [ratio(s, n) for s, n in zip(data.spend, data.new_buyers)]
st.dataframe(data, hide_index=True)
st.download_button("Download filtered CSV", data.to_csv(index=False), "campaigns.csv", "text/csv")
st.caption("ROAS and CAC use only campaigns with known spend; unattributed revenue is excluded from both. Zero denominators are undefined. Rates use summed numerators and denominators, not averages. Attribution is descriptive, not causal.")
