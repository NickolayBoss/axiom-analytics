-- Day 20: cancellation and refund analytics (PostgreSQL 15+).
-- Order placement cohort: 2025 UTC; settled refunds before 2026-01-01.
-- Final recorded order status, not cancellation event date (unavailable).
BEGIN;
CREATE SCHEMA IF NOT EXISTS analytics;
CREATE OR REPLACE VIEW analytics.order_loss_detail AS
WITH lines AS (
 SELECT order_id,SUM(quantity*unit_price-discount_amount) AS order_value
 FROM public.order_items GROUP BY order_id
), settled AS (
 SELECT p.order_id,SUM(r.amount) AS refund_value,COUNT(*) AS refund_events
 FROM public.refunds r JOIN public.payments p USING(payment_id)
 WHERE r.status='settled' AND p.status='captured'
 AND r.refunded_at < TIMESTAMPTZ '2026-01-01 00:00:00+00'
 GROUP BY p.order_id
)
SELECT o.order_id,o.status,(o.placed_at AT TIME ZONE 'UTC')::date AS order_date,
 l.order_value,COALESCE(s.refund_value,0) AS refund_value,
 COALESCE(s.refund_events,0) AS refund_events
FROM public.orders o LEFT JOIN lines l USING(order_id)
LEFT JOIN settled s USING(order_id)
WHERE o.placed_at >= TIMESTAMPTZ '2025-01-01 00:00:00+00'
AND o.placed_at < TIMESTAMPTZ '2026-01-01 00:00:00+00';

CREATE OR REPLACE VIEW analytics.monthly_order_losses AS
SELECT date_trunc('month',order_date::timestamp)::date AS order_month,
 COUNT(*) AS orders,COUNT(*) FILTER(WHERE status='cancelled') AS cancelled_orders,
 COUNT(*) FILTER(WHERE status='expired') AS expired_orders,
 COUNT(*) FILTER(WHERE status='completed') AS completed_orders,
 COUNT(*) FILTER(WHERE status='completed' AND refund_events>0) AS refunded_orders,
 ROUND(100.0*COUNT(*) FILTER(WHERE status='cancelled')/NULLIF(COUNT(*),0),2) AS cancellation_pct,
 ROUND(100.0*COUNT(*) FILTER(WHERE status='completed' AND refund_events>0)/
 NULLIF(COUNT(*) FILTER(WHERE status='completed'),0),2) AS refund_order_pct,
 COALESCE(SUM(order_value) FILTER(WHERE status='cancelled'),0) AS cancelled_order_value,
 COALESCE(SUM(order_value) FILTER(WHERE status='completed'),0) AS completed_sales,
 SUM(refund_value) AS settled_refunds,
 ROUND(100.0*SUM(refund_value)/NULLIF(SUM(order_value) FILTER(WHERE status='completed'),0),2) AS refund_amount_pct,
 COALESCE(SUM(order_value) FILTER(WHERE status='completed'),0)-SUM(refund_value) AS cohort_net_sales
FROM analytics.order_loss_detail GROUP BY 1;

-- Refund reasons: request records, not distinct orders; status as recorded.
CREATE OR REPLACE VIEW analytics.refund_reason_summary AS
SELECT r.reason,r.status,COUNT(*) AS requests,COUNT(DISTINCT p.order_id) AS affected_orders,
 SUM(r.amount) AS requested_value,
 COALESCE(SUM(r.amount) FILTER(WHERE r.status='settled'
 AND r.refunded_at<TIMESTAMPTZ '2026-01-01 00:00:00+00'),0) AS settled_value
FROM public.refunds r JOIN public.payments p USING(payment_id)
JOIN analytics.order_loss_detail o USING(order_id)
WHERE o.status='completed' AND p.status='captured'
AND r.requested_at<TIMESTAMPTZ '2026-01-01 00:00:00+00'
GROUP BY r.reason,r.status;

-- Category exposure, not item-level refund attribution: refunds have no item FK.
-- A multi-category order counts once in each relevant category; counts not additive.
CREATE OR REPLACE VIEW analytics.category_loss_exposure AS
WITH category_orders AS (
 SELECT i.order_id,p.category_id,SUM(i.quantity*i.unit_price-i.discount_amount) AS category_value
 FROM public.order_items i JOIN public.products p USING(product_id) GROUP BY 1,2
)
SELECT c.category_id,c.category_name,COUNT(o.order_id) AS orders,
 COUNT(*) FILTER(WHERE o.status='cancelled') AS cancelled_orders,
 COUNT(*) FILTER(WHERE o.status='completed') AS completed_orders,
 COUNT(*) FILTER(WHERE o.status='completed' AND o.refund_events>0) AS refund_exposed_orders,
 ROUND(100.0*COUNT(*) FILTER(WHERE o.status='cancelled')/NULLIF(COUNT(o.order_id),0),2) AS cancellation_pct,
 ROUND(100.0*COUNT(*) FILTER(WHERE o.status='completed' AND o.refund_events>0)/
 NULLIF(COUNT(*) FILTER(WHERE o.status='completed'),0),2) AS refund_exposure_pct,
 COALESCE(SUM(i.category_value) FILTER(WHERE o.status='cancelled'),0) AS cancelled_category_value
FROM public.categories c LEFT JOIN category_orders i USING(category_id)
LEFT JOIN analytics.order_loss_detail o USING(order_id)
GROUP BY c.category_id,c.category_name;
COMMIT;

BEGIN TRANSACTION ISOLATION LEVEL REPEATABLE READ READ ONLY;
DO $$
DECLARE expected_refunds numeric;
BEGIN
 IF NOT EXISTS(SELECT 1 FROM analytics.order_loss_detail WHERE status='completed')
 THEN RAISE EXCEPTION 'Load validated orders first'; END IF;
 IF EXISTS(SELECT 1 FROM analytics.order_loss_detail WHERE order_value IS NULL
 OR refund_value>order_value OR (status<>'completed' AND refund_events>0))
 THEN RAISE EXCEPTION 'Invalid order financial state'; END IF;
 IF EXISTS(SELECT order_id FROM analytics.order_loss_detail GROUP BY 1 HAVING COUNT(*)<>1)
 THEN RAISE EXCEPTION 'Duplicate order'; END IF;
 SELECT COALESCE(SUM(r.amount),0) INTO expected_refunds
 FROM public.refunds r JOIN public.payments p USING(payment_id)
 JOIN public.orders o USING(order_id)
 WHERE r.status='settled' AND o.placed_at>=TIMESTAMPTZ '2025-01-01 00:00:00+00'
 AND o.placed_at<TIMESTAMPTZ '2026-01-01 00:00:00+00'
 AND r.refunded_at<TIMESTAMPTZ '2026-01-01 00:00:00+00';
 IF (SELECT SUM(settled_refunds) FROM analytics.monthly_order_losses) IS DISTINCT FROM expected_refunds
 OR (SELECT COALESCE(SUM(settled_value),0) FROM analytics.refund_reason_summary) IS DISTINCT FROM expected_refunds
 THEN RAISE EXCEPTION 'Refund reconciliation failed'; END IF;
 IF EXISTS(SELECT 1 FROM analytics.monthly_order_losses WHERE cancellation_pct NOT BETWEEN 0 AND 100
 OR refund_order_pct NOT BETWEEN 0 AND 100 OR refund_amount_pct NOT BETWEEN 0 AND 100)
 THEN RAISE EXCEPTION 'Invalid rate'; END IF;
 IF (SELECT SUM(cancelled_category_value) FROM analytics.category_loss_exposure)
 IS DISTINCT FROM (SELECT SUM(cancelled_order_value) FROM analytics.monthly_order_losses)
 THEN RAISE EXCEPTION 'Category cancellation value reconciliation failed'; END IF;
END $$;
SELECT * FROM analytics.monthly_order_losses ORDER BY order_month;
SELECT * FROM analytics.refund_reason_summary ORDER BY reason,status;
SELECT * FROM analytics.category_loss_exposure ORDER BY refund_exposure_pct DESC NULLS LAST,category_id;
COMMIT;
