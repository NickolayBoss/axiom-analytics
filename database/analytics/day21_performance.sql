-- Day 21: controlled query-plan experiment, PostgreSQL 15+.
-- Run only on a disposable populated database, not production.
-- psql -X -v ON_ERROR_STOP=1 -f database/analytics/day21_performance.sql
-- Compare actual execution time, buffers, estimated/actual rows and loops.
-- DDL and statistics changes are rolled back; cache warming is not reversible.
BEGIN;
SET LOCAL statement_timeout = '120s';
SET LOCAL lock_timeout = '5s';
DO $$
BEGIN
 IF NOT EXISTS (SELECT 1 FROM public.orders WHERE status='completed')
 OR NOT EXISTS (SELECT 1 FROM public.events)
 THEN RAISE EXCEPTION 'Load validated synthetic data first'; END IF;
END $$;
ANALYZE public.orders;
ANALYZE public.events;
ANALYZE public.order_items;
SELECT version();
SELECT relname,n_live_tup FROM pg_stat_user_tables
WHERE schemaname='public' ORDER BY relname;
SELECT indexname,indexdef FROM pg_indexes WHERE schemaname='public' ORDER BY indexname;

-- Baseline: existing migration indexes.
\echo Baseline A: completed orders in selective date range
EXPLAIN (ANALYZE, BUFFERS, SETTINGS, FORMAT JSON)
SELECT order_id,customer_id,placed_at FROM public.orders
WHERE status='completed' AND placed_at >= TIMESTAMPTZ '2025-06-01 00:00:00+00'
AND placed_at < TIMESTAMPTZ '2025-06-08 00:00:00+00';
\echo Baseline B: ordered event lookup
EXPLAIN (ANALYZE, BUFFERS, SETTINGS, FORMAT JSON)
SELECT session_id,MIN(occurred_at) FROM public.events
WHERE event_type='purchase' GROUP BY session_id;
\echo Baseline C: revenue aggregation
EXPLAIN (ANALYZE, BUFFERS, SETTINGS, FORMAT JSON)
SELECT o.customer_id,SUM(i.quantity*i.unit_price-i.discount_amount)
FROM public.orders o JOIN public.order_items i USING(order_id)
WHERE o.status='completed' GROUP BY o.customer_id;

-- Experimental indexes only; preserve existing integrity constraints.
CREATE INDEX day21_candidate_completed_date ON public.orders(placed_at)
 INCLUDE(order_id,customer_id) WHERE status='completed';
CREATE INDEX day21_candidate_purchase_session ON public.events(session_id,occurred_at)
 WHERE event_type='purchase';
SELECT indexrelid::regclass AS candidate,pg_relation_size(indexrelid) AS bytes
FROM pg_index WHERE indexrelid IN
 ('public.day21_candidate_completed_date'::regclass,'public.day21_candidate_purchase_session'::regclass);

\echo Candidate A
EXPLAIN (ANALYZE, BUFFERS, SETTINGS, FORMAT JSON)
SELECT order_id,customer_id,placed_at FROM public.orders
WHERE status='completed' AND placed_at >= TIMESTAMPTZ '2025-06-01 00:00:00+00'
AND placed_at < TIMESTAMPTZ '2025-06-08 00:00:00+00';
\echo Candidate B
EXPLAIN (ANALYZE, BUFFERS, SETTINGS, FORMAT JSON)
SELECT session_id,MIN(occurred_at) FROM public.events
WHERE event_type='purchase' GROUP BY session_id;
\echo Candidate C
EXPLAIN (ANALYZE, BUFFERS, SETTINGS, FORMAT JSON)
SELECT o.customer_id,SUM(i.quantity*i.unit_price-i.discount_amount)
FROM public.orders o JOIN public.order_items i USING(order_id)
WHERE o.status='completed' GROUP BY o.customer_id;
ROLLBACK;
-- Repeat the complete experiment at least five times under comparable load.
-- Compare medians and buffer reads; index build warms cache, so timings alone
-- do not establish causal speedup. Record storage/write overhead before adoption.
-- A sequential scan can be optimal for broad aggregations.
