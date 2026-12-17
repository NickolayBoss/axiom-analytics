"""Executive dashboard. Run: streamlit run dashboards/executive.py."""
import os
import pandas as pd
import psycopg
import streamlit as st

st.set_page_config(page_title="AXIOM | Executive", layout="wide")
st.title("AXIOM Analytics | Executive overview")
st.caption("Synthetic data • 2025 UTC • Currency: CU")

@st.cache_data(ttl=60)
def fetch_months(dsn):
    with psycopg.connect(dsn, connect_timeout=5) as conn:
        with conn.cursor() as cur:
            cur.execute("SET TRANSACTION READ ONLY")
            cur.execute("SET LOCAL statement_timeout = '15s'")
            cur.execute("""SELECT report_month, completed_orders, sales,
                settlement_refunds, net_sales, placed_orders, cancelled_orders,
                cohort_refunded_orders, sessions, purchasing_sessions
                FROM bi.executive_monthly ORDER BY report_month""")
            return pd.DataFrame(cur.fetchall(), columns=[c.name for c in cur.description])

if st.sidebar.button("Refresh data"):
    fetch_months.clear()
try:
    data = fetch_months(os.environ.get("AXIOM_DSN", ""))
except psycopg.Error:
    st.error("Database unavailable or BI mart missing. Check connection and run the acceptance workflow.")
    st.stop()
if data.empty:
    st.warning("No data available.")
    st.stop()
data["report_month"] = pd.to_datetime(data["report_month"])
months = data["report_month"].dt.strftime("%Y-%m").tolist()
start, end = st.sidebar.select_slider("Reporting months", options=months, value=(months[0], months[-1]))
frame = data[data["report_month"].dt.strftime("%Y-%m").between(start, end)].copy()
totals = frame.drop(columns="report_month").sum()

def ratio(numerator, denominator, scale=1):
    return float(numerator / denominator) * scale if denominator else None

def display(value, suffix="", digits=2):
    return "N/A" if value is None else f"{value:,.{digits}f}{suffix}"

cards = st.columns(4)
cards[0].metric("Net sales", display(totals.net_sales, " CU"))
cards[1].metric("Completed orders", display(totals.completed_orders, digits=0))
cards[2].metric("Average order value", display(ratio(totals.sales, totals.completed_orders), " CU"))
cards[3].metric("Purchase conversion", display(ratio(totals.purchasing_sessions, totals.sessions, 100), "%"))
cards = st.columns(3)
cards[0].metric("Settled refunds", display(totals.settlement_refunds, " CU"))
cards[1].metric("Cancellation rate", display(ratio(totals.cancelled_orders, totals.placed_orders, 100), "%"))
cards[2].metric("Order refund rate", display(ratio(totals.cohort_refunded_orders, totals.completed_orders, 100), "%"))

chart = frame.set_index("report_month")
st.subheader("Revenue trends")
st.line_chart(chart[["sales", "net_sales", "settlement_refunds"]].astype(float))
left, right = st.columns(2)
with left:
    st.subheader("Order activity")
    st.bar_chart(chart[["completed_orders", "cancelled_orders"]].astype(float))
with right:
    st.subheader("Session activity")
    st.line_chart(chart[["sessions", "purchasing_sessions"]].astype(float))
st.subheader("Monthly detail")
st.dataframe(frame, hide_index=True)
st.download_button("Download filtered CSV", frame.to_csv(index=False), "executive_monthly.csv", "text/csv")
st.caption("AOV uses sales after discounts, before refunds. Net sales subtract settlement-period refunds. Refund rate uses order cohorts and the year-end settlement cutoff; recent cohorts have shorter follow-up. Rates are recomputed from totals, not averaged. Synthetic results are not market evidence.")
