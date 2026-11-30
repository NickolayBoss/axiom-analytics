-- Day 16: retention, PostgreSQL 15+. Synthetic observation year 2025 UTC.
-- Requires quality-checked orders and complete observation through 2025-12-31.
-- First purchase means first observed completed order, not lifetime acquisition.
BEGIN TRANSACTION ISOLATION LEVEL REPEATABLE READ READ ONLY;
SET LOCAL TIME ZONE 'UTC';

-- Monthly purchase cohorts: include zero-activity cells, omit future months.
WITH purchases AS (
 SELECT customer_id, date_trunc('month', placed_at)::date AS purchase_month
 FROM public.orders
 WHERE status='completed' AND placed_at >= '2025-01-01' AND placed_at < '2026-01-01'
 GROUP BY 1,2
), first_purchase AS (
 SELECT customer_id, MIN(purchase_month) AS cohort_month FROM purchases GROUP BY 1
), sizes AS (
 SELECT cohort_month, COUNT(*) AS cohort_size FROM first_purchase GROUP BY 1
), activity AS (
 SELECT f.cohort_month,p.purchase_month,COUNT(*) AS active_customers
 FROM first_purchase f JOIN purchases p USING(customer_id) GROUP BY 1,2
), spine AS (
 SELECT s.*,g.month::date AS activity_month
 FROM sizes s CROSS JOIN LATERAL generate_series(s.cohort_month::timestamp,
 '2025-12-01'::timestamp,interval '1 month') AS g(month)
)
SELECT s.cohort_month,s.activity_month,
 (EXTRACT(YEAR FROM age(s.activity_month,s.cohort_month))*12+
 EXTRACT(MONTH FROM age(s.activity_month,s.cohort_month)))::int AS month_number,
 s.cohort_size,COALESCE(a.active_customers,0) AS active_customers,
 ROUND(100.0*COALESCE(a.active_customers,0)/NULLIF(s.cohort_size,0),2) AS retention_pct
FROM spine s LEFT JOIN activity a ON a.cohort_month=s.cohort_month
 AND a.purchase_month=s.activity_month ORDER BY 1,3;

-- Repeat within 30 elapsed days, including same-day distinct orders.
-- Exclude immature first purchases; observation cutoff is exclusive.
WITH ranked AS (
 SELECT customer_id,placed_at,ROW_NUMBER() OVER
 (PARTITION BY customer_id ORDER BY placed_at,order_id) AS rn
 FROM public.orders WHERE status='completed'
 AND placed_at >= '2025-01-01' AND placed_at < '2026-01-01'
), pairs AS (
 SELECT customer_id,MIN(placed_at) FILTER(WHERE rn=1) AS first_at,
 MIN(placed_at) FILTER(WHERE rn=2) AS second_at FROM ranked GROUP BY 1
), mature AS (
 SELECT * FROM pairs WHERE first_at+interval '30 days' < '2026-01-01'::timestamptz
)
SELECT date_trunc('month',first_at)::date AS cohort_month,COUNT(*) AS eligible_customers,
 COUNT(*) FILTER(WHERE second_at <= first_at+interval '30 days') AS repeat_customers,
 ROUND(100.0*COUNT(*) FILTER(WHERE second_at <= first_at+interval '30 days')
 /NULLIF(COUNT(*),0),2) AS repeat_30d_pct
FROM mature GROUP BY 1 ORDER BY 1;

-- Boundary fixture: exact 30 days included, 31 excluded, immature excluded.
DO $$
DECLARE eligible integer; repeated integer;
BEGIN
 WITH fixture(first_at,second_at) AS (VALUES
 ('2025-01-01'::timestamptz,'2025-01-31'::timestamptz),
 ('2025-01-01'::timestamptz,'2025-02-01'::timestamptz),
 ('2025-01-01'::timestamptz,NULL::timestamptz),
 ('2025-12-20'::timestamptz,'2025-12-21'::timestamptz))
 SELECT COUNT(*),COUNT(*) FILTER(WHERE second_at<=first_at+interval '30 days')
 INTO eligible,repeated FROM fixture
 WHERE first_at+interval '30 days'<'2026-01-01'::timestamptz;
 IF eligible<>3 OR repeated<>1 THEN RAISE EXCEPTION 'Repeat boundary fixture failed'; END IF;
 IF NOT EXISTS(SELECT 1 FROM public.orders WHERE status='completed'
 AND placed_at >= '2025-01-01' AND placed_at < '2026-01-01')
 THEN RAISE EXCEPTION 'Load validated observation-year orders first'; END IF;
END $$;
COMMIT;
