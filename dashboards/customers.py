"""Day 26: customer snapshot dashboard."""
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

QUERY = """SELECT customer_id, region, acquisition_source, snapshot_date,
recency_days, frequency, monetary, r_score, f_score, m_score, rfm_code, segment
FROM bi.customer_snapshot ORDER BY customer_id"""

st.set_page_config(page_title="AXIOM | Customers", layout="wide")
st.title("AXIOM Analytics | Customers")
st.caption("Synthetic 2025 UTC data • Snapshot 2026-01-01 • CU")
data = filtered(load(), ["region", "acquisition_source", "segment"])
if data.empty:
    st.warning("No customers match the filters.")
    st.stop()
buyers = data[data.frequency > 0]
n, b = len(data), len(buyers)
sales, orders = data.monetary.sum(), data.frequency.sum()
cards = st.columns(3)
cards[0].metric("Customers", fmt(n, digits=0))
cards[1].metric("Buyers", fmt(b, digits=0))
cards[2].metric("Buyer share", fmt(ratio(b, n, 100), "%"))
cards = st.columns(3)
cards[0].metric("Sales", fmt(sales, " CU"))
cards[1].metric("Orders per buyer", fmt(ratio(orders, b)))
cards[2].metric("Average order value", fmt(ratio(sales, orders), " CU"))
st.subheader("RFM segment size")
st.bar_chart(data.groupby("segment").size().rename("customers"))
st.subheader("Sales by segment")
st.bar_chart(data.groupby("segment").monetary.sum().astype(float))
st.subheader("Purchase frequency among buyers")
if b:
    st.bar_chart(buyers.groupby("frequency").size().rename("buyers"))
else:
    st.info("No buyers in selection.")
st.dataframe(data, hide_index=True)
st.download_button("Download filtered CSV", data.to_csv(index=False), "customers.csv", "text/csv")
st.caption("Non-buyers remain in customer counts but not buyer frequency denominators. Sales are after discounts and before refunds; RFM is a fixed snapshot, not lifetime value.")
