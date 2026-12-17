"""Run real Streamlit scripts against the configured read-only BI role."""
import os
from pathlib import Path
import psycopg
from streamlit.testing.v1 import AppTest

ROOT = Path(__file__).resolve().parents[1]
with psycopg.connect(os.environ["AXIOM_DSN"]) as conn:
    with conn.cursor() as cur:
        cur.execute("SELECT SUM(net_sales), SUM(completed_orders) FROM bi.executive_monthly")
        net, orders = cur.fetchone()
        cur.execute("SELECT COUNT(*) FROM bi.customer_snapshot")
        customers = cur.fetchone()[0]
        cur.execute("SELECT SUM(sessions) FROM bi.marketing_campaign")
        sessions = cur.fetchone()[0]

checks = {
    "executive": {"Net sales": f"{net:,.2f} CU", "Completed orders": f"{orders:,.0f}"},
    "customers": {"Customers": f"{customers:,.0f}"},
    "marketing": {"Sessions": f"{sessions:,.0f}"},
}
for name, expected in checks.items():
    app = AppTest.from_file(str(ROOT / "dashboards" / f"{name}.py"), default_timeout=120).run()
    assert not app.exception and not app.error and not app.warning, (name, app.exception, app.error, app.warning)
    metrics = {m.label: m.value for m in app.metric}
    for label, value in expected.items():
        assert metrics[label] == value, (name, label, metrics[label], value)
    if name == "executive":
        first = app.sidebar.select_slider[0].options[0]
        app.sidebar.select_slider[0].set_value((first, first)).run()
        assert not app.exception and not app.error and len(app.metric) == 7
    else:
        app.sidebar.multiselect[0].set_value([]).run()
        assert not app.exception and not app.error and app.warning
    print(f"PASS {name}: live BI metrics and filter interaction", flush=True)
