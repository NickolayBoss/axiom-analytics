# AXIOM Analytics — Business Case Report

## Executive summary

AXIOM is a synthetic retail analytics portfolio project. It connects a relational PostgreSQL model, deterministic Python data generation, transactional ingestion, SQL analytical marts and three Streamlit dashboards. The objective is to support repeatable commercial decisions, not to claim real-world commercial impact.

**Evidence status:** implementation source is published through Day 27. End-to-end acceptance and numerical findings remain pending. No measured revenue uplift, cost savings or causal marketing effects are claimed.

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

| Finding | Status | Required evidence |
|---|---|---|
| Annual commercial baseline | Pending | Executive query output and reconciliation |
| Customer segment distribution | Pending | Snapshot query output and coverage check |
| Channel efficiency | Pending | Campaign query output, spend coverage and attribution checks |
| Funnel bottleneck | Pending | Ordered funnel stage counts |
| Query performance | Pending | Repeated Day 21 measurements |

Record the commit SHA, generator manifest hash, PostgreSQL version, execution date and query outputs alongside each verified finding. Do not substitute example numbers for actual results.

## Proposed action plan

1. Validate the complete data pipeline and reconcile marts before interpreting any KPI.
2. Identify the largest funnel loss and inspect event quality before proposing UX changes.
3. Compare customer segments using buyer frequency, sales and recency; design a randomized retention experiment if real data becomes available.
4. Review campaign efficiency using consistent known-spend denominators. Use controlled experiments before reallocating real budgets.
5. Establish monitoring thresholds only after a validated baseline and business stakeholder agreement.

## Limitations

Synthetic data cannot establish real demand, profitability, causal effects or customer behavior. No cost-of-goods, operating expense or inventory model is available. Refunds by settlement period differ from order-cohort refunds. Recent order cohorts have shorter follow-up. RFM scores are fixed rules, not ML predictions. Whole-campaign spend cannot be reliably allocated to months.

## Release acceptance

- Successful manual end-to-end integration workflow.
- Verified dashboard rendering and KPI reconciliation.
- Reproducible deployment instructions and dependency specification.
- Evidence register populated from actual runs, or explicit pending status in release notes.

## Portfolio narrative

The demonstrated engineering scope spans requirements, data modeling, synthetic data generation, integrity checks, transactional ETL, SQL analytics and BI presentation. The final release should distinguish published implementation from executed acceptance.

See [delivery log](PROGRESS.md), [metrics](METRICS.md), [roadmap](ROADMAP.md) and [BI mart SQL](../database/analytics/day22_bi_marts.sql).
