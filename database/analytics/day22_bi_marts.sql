-- Day 22: BI presentation layer, PostgreSQL 15+.
-- Dependencies: Day 14, 17, 18, 19, 20. Synthetic 2025 UTC, CU.
-- Grain: one row per calendar month; transaction-period net sales,
-- order-cohort cancellations/refunds and session-start conversions are distinct.
BEGIN;
CREATE SCHEMA IF NOT EXISTS bi;
CREATE OR REPLACE VIEW bi.executive_monthly AS
WITH months AS (
 SELECT g::date AS report_month FROM generate_series(
 DATE '2025-01-01'::timestamp,DATE '2025-12-01'::timestamp,interval '1 month') g
), traffic AS (
 SELECT date_trunc('month',cohort_date::timestamp)::date AS report_month,
 COUNT(start_at) AS sessions,COUNT(purchase_at) AS purchasing_sessions
 FROM analytics.session_funnel GROUP BY 1
)
SELECT m.report_month,COALESCE(r.completed_orders,0) AS completed_orders,
 COALESCE(r.gmv,0) AS gmv,COALESCE(r.discounts,0) AS discounts,
 COALESCE(r.sales,0) AS sales,COALESCE(r.refund_value,0) AS settlement_refunds,
 COALESCE(r.net_sales,0) AS net_sales,r.aov,
 COALESCE(l.orders,0) AS placed_orders,COALESCE(l.cancelled_orders,0) AS cancelled_orders,
 COALESCE(l.refunded_orders,0) AS cohort_refunded_orders,
 COALESCE(l.settled_refunds,0) AS cohort_refunds,l.cancellation_pct,l.refund_order_pct,
 COALESCE(t.sessions,0) AS sessions,COALESCE(t.purchasing_sessions,0) AS purchasing_sessions,
 ROUND(100.0*t.purchasing_sessions/NULLIF(t.sessions,0),2) AS conversion_pct
FROM months m LEFT JOIN analytics.monthly_revenue r USING(report_month)
LEFT JOIN analytics.monthly_order_losses l ON l.order_month=m.report_month
LEFT JOIN traffic t USING(report_month);

-- Grain: one customer existing at snapshot, including non-buyers.
CREATE OR REPLACE VIEW bi.customer_snapshot AS
SELECT c.customer_id,c.region,c.acquisition_source,DATE '2026-01-01' AS snapshot_date,
 r.recency_days,COALESCE(r.frequency,0) AS frequency,COALESCE(r.monetary,0) AS monetary,
 r.r_score,r.f_score,r.m_score,r.rfm_code,COALESCE(r.segment,'non_buyer') AS segment
FROM public.customers c LEFT JOIN analytics.customer_rfm r USING(customer_id)
WHERE c.created_at<TIMESTAMPTZ '2026-01-01 00:00:00+00';

-- Grain: one campaign (plus NULL unattributed bucket if present).
-- Whole-campaign spend, never allocate by month; rates are non-additive.
CREATE OR REPLACE VIEW bi.marketing_campaign AS
SELECT campaign_id,campaign_name,channel,spend,sessions,purchasing_sessions,
 orders,revenue,new_buyers,conversion_pct,roas,cac
FROM analytics.campaign_efficiency;

-- Grain: one product per observed sales month; additive line amounts.
CREATE OR REPLACE VIEW bi.product_monthly AS
SELECT date_trunc('month',o.placed_at AT TIME ZONE 'UTC')::date AS report_month,
 p.product_id,p.product_name,c.category_id,c.category_name,
 SUM(i.quantity) AS units,COUNT(DISTINCT o.order_id) AS product_orders,
 SUM(i.quantity*i.unit_price) AS gmv,SUM(i.discount_amount) AS discounts,
 SUM(i.quantity*i.unit_price-i.discount_amount) AS sales
FROM public.orders o JOIN public.order_items i USING(order_id)
JOIN public.products p USING(product_id) JOIN public.categories c USING(category_id)
WHERE o.status='completed' AND o.placed_at>=TIMESTAMPTZ '2025-01-01 00:00:00+00'
 AND o.placed_at<TIMESTAMPTZ '2026-01-01 00:00:00+00'
GROUP BY 1,2,3,4,5;

-- Acceptance is atomic with view creation; failure rolls back on psql exit.
DO $$
DECLARE expected_sales numeric; expected_orders bigint;
BEGIN
 SELECT COALESCE(SUM(sales),0),COUNT(*) INTO expected_sales,expected_orders
 FROM analytics.completed_order_sales WHERE sales_date>=DATE '2025-01-01'
 AND sales_date<DATE '2026-01-01';
 IF expected_orders=0 THEN RAISE EXCEPTION 'Load validated synthetic data first'; END IF;
 IF (SELECT COUNT(*) FROM bi.executive_monthly)<>12
 OR (SELECT SUM(completed_orders) FROM bi.executive_monthly)<>expected_orders
 OR (SELECT SUM(sales) FROM bi.executive_monthly) IS DISTINCT FROM expected_sales
 OR (SELECT SUM(monetary) FROM bi.customer_snapshot) IS DISTINCT FROM expected_sales
 OR (SELECT SUM(revenue) FROM bi.marketing_campaign) IS DISTINCT FROM expected_sales
 OR (SELECT SUM(sales) FROM bi.product_monthly) IS DISTINCT FROM expected_sales
 THEN RAISE EXCEPTION 'Cross-mart sales reconciliation failed'; END IF;
 IF EXISTS(SELECT 1 FROM bi.executive_monthly WHERE net_sales<>sales-settlement_refunds
 OR sales<>gmv-discounts OR purchasing_sessions>sessions
 OR (completed_orders=0 AND aov IS NOT NULL))
 THEN RAISE EXCEPTION 'Executive KPI identity failed'; END IF;
 IF (SELECT SUM(sessions) FROM bi.executive_monthly) IS DISTINCT FROM
 (SELECT COUNT(start_at)::numeric FROM analytics.session_funnel)
 OR (SELECT SUM(purchasing_sessions) FROM bi.marketing_campaign) IS DISTINCT FROM
 (SELECT COUNT(purchase_at)::numeric FROM analytics.session_funnel)
 THEN RAISE EXCEPTION 'Session reconciliation failed'; END IF;
 IF (SELECT COUNT(*) FROM bi.customer_snapshot) <>
 (SELECT COUNT(*) FROM public.customers WHERE created_at<TIMESTAMPTZ '2026-01-01 00:00:00+00')
 OR EXISTS(SELECT customer_id FROM bi.customer_snapshot GROUP BY 1 HAVING COUNT(*)<>1)
 OR EXISTS(SELECT campaign_id FROM bi.marketing_campaign GROUP BY 1 HAVING COUNT(*)<>1)
 OR EXISTS(SELECT report_month,product_id FROM bi.product_monthly GROUP BY 1,2 HAVING COUNT(*)<>1)
 THEN RAISE EXCEPTION 'BI grain or coverage failed'; END IF;
END $$;
COMMIT;
-- BI consumers must recompute ratios from summed numerators/denominators.
-- Product order counts are not additive across products. Do not join facts
-- of different grains directly; aggregate to a common grain first.
