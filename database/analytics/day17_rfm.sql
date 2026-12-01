-- Day 17: RFM segmentation, PostgreSQL 15+.
-- Snapshot: 2026-01-01 UTC, observation year 2025.
-- Monetary = completed sales after discounts, before refunds (CU).
-- Fixed illustrative thresholds, not empirically calibrated churn predictions.
BEGIN;
CREATE SCHEMA IF NOT EXISTS analytics;
CREATE OR REPLACE VIEW analytics.customer_rfm AS
WITH metrics AS (
 SELECT customer_id, DATE '2026-01-01' - MAX(sales_date) AS recency_days,
 COUNT(*) AS frequency, SUM(sales) AS monetary
 FROM analytics.completed_order_sales
 WHERE sales_date >= DATE '2025-01-01' AND sales_date < DATE '2026-01-01'
 GROUP BY customer_id
), scores AS (
 SELECT *,
 CASE WHEN recency_days <= 30 THEN 5 WHEN recency_days <= 60 THEN 4
 WHEN recency_days <= 90 THEN 3 WHEN recency_days <= 180 THEN 2 ELSE 1 END AS r_score,
 CASE WHEN frequency >= 10 THEN 5 WHEN frequency >= 6 THEN 4
 WHEN frequency >= 3 THEN 3 WHEN frequency >= 2 THEN 2 ELSE 1 END AS f_score,
 CASE WHEN monetary >= 10000 THEN 5 WHEN monetary >= 5000 THEN 4
 WHEN monetary >= 2000 THEN 3 WHEN monetary >= 500 THEN 2 ELSE 1 END AS m_score
 FROM metrics
)
SELECT *, 100*r_score+10*f_score+m_score AS rfm_code,
 CASE WHEN r_score >= 4 AND f_score >= 4 AND m_score >= 4 THEN 'champions'
 WHEN r_score <= 2 AND f_score >= 3 THEN 'at_risk'
 WHEN f_score >= 3 AND r_score >= 3 THEN 'loyal'
 WHEN r_score >= 4 AND f_score = 1 THEN 'recent_one_time'
 WHEN r_score <= 2 THEN 'inactive'
 ELSE 'developing' END AS segment
FROM scores;

CREATE OR REPLACE VIEW analytics.rfm_segment_summary AS
SELECT segment, COUNT(*) AS customers, SUM(frequency) AS completed_orders,
 SUM(monetary) AS sales, ROUND(AVG(recency_days),2) AS avg_recency_days,
 ROUND(100.0*COUNT(*)/NULLIF(SUM(COUNT(*)) OVER (),0),2) AS customer_share_pct
FROM analytics.customer_rfm GROUP BY segment;
COMMIT;

BEGIN TRANSACTION ISOLATION LEVEL REPEATABLE READ READ ONLY;
DO $$
DECLARE n bigint; expected_n bigint; actual_orders numeric; expected_orders bigint;
 actual_sales numeric; expected_sales numeric;
BEGIN
 SELECT COUNT(*),COALESCE(SUM(frequency),0),COALESCE(SUM(monetary),0)
 INTO n,actual_orders,actual_sales FROM analytics.customer_rfm;
 SELECT COUNT(DISTINCT customer_id),COUNT(*),COALESCE(SUM(sales),0)
 INTO expected_n,expected_orders,expected_sales FROM analytics.completed_order_sales
 WHERE sales_date >= DATE '2025-01-01' AND sales_date < DATE '2026-01-01';
 IF expected_n=0 THEN RAISE EXCEPTION 'Load validated completed orders first'; END IF;
 IF (n,actual_orders,actual_sales) IS DISTINCT FROM
 (expected_n,expected_orders::numeric,expected_sales) THEN
 RAISE EXCEPTION 'RFM reconciliation failed'; END IF;
 IF EXISTS (SELECT 1 FROM analytics.customer_rfm
 WHERE recency_days NOT BETWEEN 1 AND 365 OR frequency < 1 OR monetary < 0
 OR r_score NOT BETWEEN 1 AND 5 OR f_score NOT BETWEEN 1 AND 5
 OR m_score NOT BETWEEN 1 AND 5 OR segment IS NULL)
 THEN RAISE EXCEPTION 'Invalid RFM metrics or scores'; END IF;
 IF EXISTS (SELECT customer_id FROM analytics.customer_rfm GROUP BY customer_id HAVING COUNT(*)<>1)
 THEN RAISE EXCEPTION 'Duplicate customer'; END IF;
 IF (SELECT SUM(customers) FROM analytics.rfm_segment_summary) <> n
 THEN RAISE EXCEPTION 'Segment coverage failed'; END IF;
END $$;
SELECT * FROM analytics.rfm_segment_summary ORDER BY sales DESC,segment;
-- Customers without completed purchases are outside RFM; report separately.
SELECT COUNT(*) AS non_buyers FROM public.customers c
WHERE NOT EXISTS (SELECT 1 FROM analytics.customer_rfm r WHERE r.customer_id=c.customer_id)
AND c.created_at < TIMESTAMPTZ '2026-01-01 00:00:00+00';
COMMIT;
