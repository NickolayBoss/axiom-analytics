-- Day 19 | Marketing efficiency | PostgreSQL 15+
-- Requires Day 14 and Day 18 views and validated synthetic 2025 data.
-- Whole-campaign spend; no daily allocation. Descriptive attribution, not causality.
BEGIN;
CREATE OR REPLACE VIEW analytics.attributed_orders AS
WITH candidates AS (
 SELECT o.order_id,o.customer_id,f.session_id,f.campaign_id,e.occurred_at,
 ROW_NUMBER() OVER(PARTITION BY o.order_id ORDER BY e.occurred_at DESC,e.event_id DESC) AS rn
 FROM analytics.session_funnel f
 JOIN public.sessions s USING(session_id)
 JOIN public.events e ON e.session_id=f.session_id AND e.event_type='purchase'
 JOIN public.orders o ON o.order_id=e.order_id AND o.status='completed'
 JOIN analytics.completed_order_sales a ON a.order_id=o.order_id
 WHERE f.purchase_at IS NOT NULL AND e.occurred_at>f.checkout_at
 AND e.occurred_at<=s.ended_at AND o.customer_id=f.customer_id
 AND o.placed_at BETWEEN s.started_at AND e.occurred_at
 AND a.sales_date>=DATE '2025-01-01' AND a.sales_date<DATE '2026-01-01'
)
SELECT a.order_id,a.customer_id,c.session_id,c.campaign_id,a.sales,
 ROW_NUMBER() OVER(PARTITION BY a.customer_id ORDER BY o.placed_at,a.order_id)=1 AS first_observed_purchase
FROM analytics.completed_order_sales a JOIN public.orders o USING(order_id)
LEFT JOIN candidates c ON c.order_id=a.order_id AND c.rn=1
WHERE a.sales_date>=DATE '2025-01-01' AND a.sales_date<DATE '2026-01-01';

CREATE OR REPLACE VIEW analytics.campaign_efficiency AS
WITH traffic AS (
 SELECT campaign_id,COUNT(start_at) AS sessions,COUNT(purchase_at) AS purchasing_sessions
 FROM analytics.session_funnel GROUP BY campaign_id
), sales AS (
 SELECT campaign_id,COUNT(*) AS orders,SUM(sales) AS revenue,
 COUNT(*) FILTER(WHERE first_observed_purchase) AS new_buyers
 FROM analytics.attributed_orders GROUP BY campaign_id
), keys AS (
 SELECT campaign_id FROM public.campaigns
 UNION SELECT campaign_id FROM traffic UNION SELECT campaign_id FROM sales
)
SELECT k.campaign_id,COALESCE(c.campaign_name,'Unattributed') AS campaign_name,
 c.channel,c.spend,COALESCE(t.sessions,0) AS sessions,
 COALESCE(t.purchasing_sessions,0) AS purchasing_sessions,
 COALESCE(a.orders,0) AS orders,COALESCE(a.revenue,0) AS revenue,
 COALESCE(a.new_buyers,0) AS new_buyers,
 ROUND(100.0*t.purchasing_sessions/NULLIF(t.sessions,0),2) AS conversion_pct,
 ROUND(COALESCE(a.revenue,0)/NULLIF(c.spend,0),4) AS roas,
 ROUND(c.spend/NULLIF(a.new_buyers,0),2) AS cac
FROM keys k LEFT JOIN public.campaigns c ON c.campaign_id=k.campaign_id
LEFT JOIN traffic t ON t.campaign_id IS NOT DISTINCT FROM k.campaign_id
LEFT JOIN sales a ON a.campaign_id IS NOT DISTINCT FROM k.campaign_id;
COMMIT;

BEGIN TRANSACTION ISOLATION LEVEL REPEATABLE READ READ ONLY;
DO $$
BEGIN
 IF NOT EXISTS(SELECT 1 FROM analytics.attributed_orders) THEN
 RAISE EXCEPTION 'Load validated orders first'; END IF;
 IF EXISTS(SELECT order_id FROM analytics.attributed_orders GROUP BY 1 HAVING COUNT(*)<>1)
 THEN RAISE EXCEPTION 'Duplicate attributed order'; END IF;
 IF (SELECT COUNT(*) FROM analytics.attributed_orders) <>
 (SELECT COUNT(*) FROM analytics.completed_order_sales WHERE sales_date>=DATE '2025-01-01' AND sales_date<DATE '2026-01-01')
 THEN RAISE EXCEPTION 'Order coverage failed'; END IF;
 IF (SELECT SUM(revenue) FROM analytics.campaign_efficiency) IS DISTINCT FROM
 (SELECT SUM(sales) FROM analytics.attributed_orders)
 THEN RAISE EXCEPTION 'Revenue reconciliation failed'; END IF;
 IF (SELECT SUM(new_buyers) FROM analytics.campaign_efficiency) <>
 (SELECT COUNT(DISTINCT customer_id) FROM analytics.attributed_orders)
 THEN RAISE EXCEPTION 'Buyer reconciliation failed'; END IF;
 IF EXISTS(SELECT 1 FROM analytics.campaign_efficiency WHERE purchasing_sessions>sessions
 OR (spend IS NULL AND (roas IS NOT NULL OR cac IS NOT NULL))
 OR (spend=0 AND roas IS NOT NULL) OR (new_buyers=0 AND cac IS NOT NULL))
 THEN RAISE EXCEPTION 'Invalid marketing KPI'; END IF;
END $$;
SELECT * FROM analytics.campaign_efficiency ORDER BY roas DESC NULLS LAST,campaign_id;
COMMIT;
