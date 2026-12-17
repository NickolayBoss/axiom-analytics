# AXIOM Analytics — Business Case Report

## Executive summary

AXIOM is a synthetic retail analytics portfolio project. It connects a relational PostgreSQL model, deterministic Python data generation, transactional ingestion, SQL analytical marts and three Streamlit dashboards. The objective is to support repeatable commercial decisions, not to claim real-world commercial impact.

**Evidence status:** numerical findings below were obtained from the Day 30 local PostgreSQL acceptance run on 2026-12-17. See the [query output](evidence/day30-query-output.txt) and [acceptance record](DAY30_ACCEPTANCE.md). No measured revenue uplift, cost savings or causal marketing effects are claimed.

## Business questions and decision framework

| Question | Evidence source | Decision hypothesis | Guardrail |
|---|---|---|---|
| Which months have weaker commercial performance? | bi.executive_monthly | Investigate sales, order volume and AOV separately | Net sales are not profit; seasonality is synthetic |
| Where are cancellations and refunds concentrated? | Day 20 loss views | Prioritize investigation of high-exposure categories and refund reasons | Category order counts overlap; cancellation reasons unavailable |
| Which customers merit retention experiments? | bi.customer_snapshot | Test retention offers for at-risk buyers | Fixed RFM thresholds are descriptive, not predicted churn |
| Which campaigns merit further investigation? | bi.marketing_campaign | Review low ROAS and high CAC campaigns | Attribution is not incrementality; no daily spend allocation |
| Which funnel stages lose the most sessions? | analytics.funnel_summary | Investigate friction at the largest absolute and relative losses | Ordered observed events do not establish cause |

## Reproducible evidence queries

Run only after successful Day 24 acceptance. Use a read-only role and a consistent snapshot. All values refer to synthetic 2025 UTC data in CU.

```sql
BEGIN TRANSACTION ISOLATION LEVEL REPEATABLE READ READ ONLY;
SELECT SUM(sales) AS sales, SUM(settlement_refunds) AS refunds,
       SUM(net_sales) AS net_sales, SUM(completed_orders) AS orders,
       ROUND(SUM(sales)/NULLIF(SUM(completed_orders),0),2) AS aov,
       ROUND(100.0*SUM(purchasing_sessions)/NULLIF(SUM(sessions),0),2) AS conversion_pct,
       ROUND(100.0*SUM(cancelled_orders)/NULLIF(SUM(placed_orders),0),2) AS cancellation_pct
FROM bi.executive_monthly;

SELECT report_month, sales, net_sales, completed_orders
FROM bi.executive_monthly ORDER BY report_month;

SELECT segment, COUNT(*) AS customers, SUM(frequency) AS orders,
       SUM(monetary) AS sales
FROM bi.customer_snapshot GROUP BY segment ORDER BY sales DESC, segment;

SELECT channel, SUM(spend) AS spend, SUM(revenue) AS attributed_sales,
       SUM(new_buyers) AS new_buyers,
       ROUND(SUM(revenue)/NULLIF(SUM(spend),0),4) AS roas,
       ROUND(SUM(spend)/NULLIF(SUM(new_buyers),0),2) AS cac
FROM bi.marketing_campaign
WHERE campaign_id IS NOT NULL AND spend IS NOT NULL
GROUP BY channel ORDER BY roas DESC NULLS LAST, channel;

SELECT SUM(revenue) AS unattributed_sales
FROM bi.marketing_campaign WHERE campaign_id IS NULL;

SELECT * FROM analytics.funnel_summary ORDER BY stage_number;
COMMIT;
```

## Evidence register

| Finding | Observed result (synthetic) | Interpretation |
|---|---|---|
| Annual baseline | 37,740,533.90 CU sales; 907,205.26 CU refunds; 36,833,328.64 CU net sales; 31,255 completed orders | AOV 1,207.50 CU; cancellation rate 11.99%. Net sales are not profit. |
| Monthly sales | January 148,132.30 CU, December 11,077,048.67 CU | Growth is shaped by the synthetic generator and customer observation windows; it is not evidence of demand. |
| Customer segment distribution | 4,729 loyal; 685 at risk; 407 non-buyers | At-risk group has 3,228,409.67 CU observed sales; a hypothetical retention experiment could focus here. |
| Channel efficiency | Affiliate ROAS 24.0655x, social 13.0532x | Unattributed sales 34,124,875.42 CU (~90.4% of sales). Low attribution coverage limits conclusions; no budget reallocation is justified. |
| Funnel | 100,000 starts, 78,219 views, 44,914 carts, 21,424 checkouts, 10,000 purchases | Largest absolute loss: view to cart (33,305); largest relative loss: checkout to purchase (53.32%). Investigate both before proposing changes. |
| Query performance | Five local repetitions; see Day 30 benchmark | Candidate index B was faster in this setup; no production SLA or causal improvement claim. |

Data: seed 20261120, synthetic year 2025 UTC; manifest SHA-256 and exact execution environment in [Day 30](DAY30_ACCEPTANCE.md). The complete tabular SQL output is [here](evidence/day30-query-output.txt).

## Proposed action plan

1. Validate the complete data pipeline and reconcile marts before interpreting any KPI.
2. Identify the largest funnel loss and inspect event quality before proposing UX changes.
3. Compare customer segments using buyer frequency, sales and recency; design a randomized retention experiment if real data becomes available.
4. Review campaign efficiency using consistent known-spend denominators. Use controlled experiments before reallocating real budgets.
5. Establish monitoring thresholds only after a validated baseline and business stakeholder agreement.

## Limitations

Synthetic data cannot establish real demand, profitability, causal effects or customer behavior. No cost-of-goods, operating expense or inventory model is available. Refunds by settlement period differ from order-cohort refunds. Recent order cohorts have shorter follow-up. RFM scores are fixed rules, not ML predictions. Whole-campaign spend cannot be reliably allocated to months.

## Release acceptance

- Successful Docker release acceptance workflow (pending until observed).
- Real Streamlit AppTest and KPI reconciliation (passed locally); browser visual review not run.
- Reproducible deployment instructions and dependency specification.
- Evidence register populated from actual runs, or explicit pending status in release notes.

## Portfolio narrative

The demonstrated engineering scope spans requirements, data modeling, synthetic data generation, integrity checks, transactional ETL, SQL analytics and BI presentation. The final release should distinguish published implementation from executed acceptance.

See [delivery log](PROGRESS.md), [metrics](METRICS.md), [roadmap](ROADMAP.md) and [BI mart SQL](../database/analytics/day22_bi_marts.sql).
