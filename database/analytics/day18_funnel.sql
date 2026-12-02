-- Day 18: ordered session funnel. PostgreSQL 15+.
-- Cohort: sessions starting in 2025 UTC; events within session bounds.
-- Earliest qualifying event after each previous stage; strict timestamp order.
BEGIN;
CREATE SCHEMA IF NOT EXISTS analytics;
CREATE OR REPLACE VIEW analytics.session_funnel AS
SELECT s.session_id,s.campaign_id,s.customer_id,
 (s.started_at AT TIME ZONE 'UTC')::date AS cohort_date,
 a.t AS start_at,b.t AS view_at,c.t AS cart_at,d.t AS checkout_at,e.t AS purchase_at
FROM public.sessions s
LEFT JOIN LATERAL (
 SELECT MIN(occurred_at) AS t FROM public.events
 WHERE session_id=s.session_id AND event_type='session_start'
 AND occurred_at BETWEEN s.started_at AND s.ended_at
) a ON true
LEFT JOIN LATERAL (
 SELECT MIN(occurred_at) AS t FROM public.events
 WHERE session_id=s.session_id AND event_type='product_view'
 AND occurred_at>a.t AND occurred_at<=s.ended_at
) b ON true
LEFT JOIN LATERAL (
 SELECT MIN(occurred_at) AS t FROM public.events
 WHERE session_id=s.session_id AND event_type='add_to_cart'
 AND occurred_at>b.t AND occurred_at<=s.ended_at
) c ON true
LEFT JOIN LATERAL (
 SELECT MIN(occurred_at) AS t FROM public.events
 WHERE session_id=s.session_id AND event_type='checkout_start'
 AND occurred_at>c.t AND occurred_at<=s.ended_at
) d ON true
LEFT JOIN LATERAL (
 SELECT MIN(ev.occurred_at) AS t FROM public.events ev
 JOIN public.orders o ON o.order_id=ev.order_id
 WHERE ev.session_id=s.session_id AND ev.event_type='purchase'
 AND ev.occurred_at>d.t AND ev.occurred_at<=s.ended_at
 AND o.status='completed' AND o.customer_id=s.customer_id
 AND o.placed_at BETWEEN s.started_at AND ev.occurred_at
) e ON true
WHERE s.started_at >= TIMESTAMPTZ '2025-01-01 00:00:00+00'
 AND s.started_at < TIMESTAMPTZ '2026-01-01 00:00:00+00';

CREATE OR REPLACE VIEW analytics.funnel_summary AS
WITH counts AS (
 SELECT COUNT(start_at) AS starts,COUNT(view_at) AS views,
 COUNT(cart_at) AS carts,COUNT(checkout_at) AS checkouts,
 COUNT(purchase_at) AS purchases FROM analytics.session_funnel
), stages AS (
 SELECT v.* FROM counts CROSS JOIN LATERAL (VALUES
 (1,'session_start',starts),(2,'product_view',views),
 (3,'add_to_cart',carts),(4,'checkout_start',checkouts),
 (5,'purchase',purchases)) v(stage_number,stage_name,stage_sessions)
), comparisons AS (
 SELECT *,LAG(stage_sessions) OVER(ORDER BY stage_number) AS previous_sessions,
 FIRST_VALUE(stage_sessions) OVER(ORDER BY stage_number) AS start_sessions
 FROM stages
)
SELECT stage_number,stage_name,stage_sessions,
 previous_sessions-stage_sessions AS lost_sessions,
 ROUND(100.0*stage_sessions/NULLIF(previous_sessions,0),2) AS stage_conversion_pct,
 ROUND(100.0*stage_sessions/NULLIF(start_sessions,0),2) AS overall_conversion_pct
FROM comparisons;
COMMIT;

BEGIN TRANSACTION ISOLATION LEVEL REPEATABLE READ READ ONLY;
DO $$
BEGIN
 IF NOT EXISTS(SELECT 1 FROM analytics.session_funnel) THEN
 RAISE EXCEPTION 'Load validated sessions first'; END IF;
 IF EXISTS(SELECT 1 FROM analytics.session_funnel WHERE start_at IS NULL)
 THEN RAISE EXCEPTION 'Missing valid session_start'; END IF;
 IF EXISTS(SELECT session_id FROM analytics.session_funnel GROUP BY 1 HAVING COUNT(*)<>1)
 THEN RAISE EXCEPTION 'Duplicate session'; END IF;
 IF (SELECT COUNT(*) FROM analytics.session_funnel) <>
 (SELECT COUNT(*) FROM public.sessions WHERE started_at >= TIMESTAMPTZ '2025-01-01 00:00:00+00'
 AND started_at < TIMESTAMPTZ '2026-01-01 00:00:00+00')
 THEN RAISE EXCEPTION 'Session coverage mismatch'; END IF;
 IF EXISTS(SELECT 1 FROM analytics.session_funnel WHERE
 (view_at IS NOT NULL AND (start_at IS NULL OR view_at<=start_at))
 OR (cart_at IS NOT NULL AND (view_at IS NULL OR cart_at<=view_at))
 OR (checkout_at IS NOT NULL AND (cart_at IS NULL OR checkout_at<=cart_at))
 OR (purchase_at IS NOT NULL AND (checkout_at IS NULL OR purchase_at<=checkout_at)))
 THEN RAISE EXCEPTION 'Invalid stage progression'; END IF;
 IF EXISTS(SELECT 1 FROM analytics.funnel_summary WHERE lost_sessions<0
 OR stage_conversion_pct NOT BETWEEN 0 AND 100
 OR overall_conversion_pct NOT BETWEEN 0 AND 100)
 THEN RAISE EXCEPTION 'Invalid funnel totals'; END IF;
END $$;
SELECT * FROM analytics.funnel_summary ORDER BY stage_number;
-- Campaign breakdown, including NULL (unattributed).
SELECT campaign_id,COUNT(start_at) AS starts,COUNT(view_at) AS views,
 COUNT(cart_at) AS carts,COUNT(checkout_at) AS checkouts,COUNT(purchase_at) AS purchases,
 ROUND(100.0*COUNT(purchase_at)/NULLIF(COUNT(start_at),0),2) AS conversion_pct
FROM analytics.session_funnel GROUP BY campaign_id ORDER BY campaign_id NULLS LAST;
COMMIT;
