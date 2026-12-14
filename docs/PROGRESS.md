# Delivery Log

## Current status

**Phase:** Days 01–29 source published; Day 11–27 and 29 runtime acceptance pending; Day 28 findings pending  
**Project start:** 2026-11-13  
**Target portfolio release:** 2026-12-12  
**Next:** Verify PostgreSQL import and analytical fixtures; Day 30 release acceptance

## Completed / verified

- [x] GitHub repository created and publicly accessible.
- [x] Initial project scope and 30-day delivery plan published.
- [x] Target architecture, initial data model and metric definitions documented.
- [x] Day 02: five simulated stakeholder personas, twelve business questions and four scenarios published.
- [x] Day 03: sixteen functional and ten non-functional requirements, twenty planned acceptance tests, five use cases and ADR-005 published.
- [x] Day 04: four BPMN-inspired Mermaid process diagrams, DFD-0/DFD-1, event taxonomy, failure routing and ADR-006 published.
- [x] Day 05: canonical field-level dictionary for ten entities, updated relational model and ingestion contracts.
- [x] Day 06: cardinality and normalization review, constraint matrix, index candidates and ADR-007.

## Not yet implemented

- [x] PostgreSQL DDL source and migration published (runtime verification pending)
- [x] Day 08 synthetic data specification, edge-case catalog, generator contract and JSON configuration published
- [x] Day 09 generator Python source, unit tests, CI workflow and usage guide published (green CI status shown in user screenshot; job logs not independently reviewed)
- [x] Day 10 orders, order_items and payments generator code, unit tests and CI workflow published (runtime CI result pending)
- [x] Day 11 campaigns, sessions and ordered funnel events published (CI outcome pending)
- [x] Day 12 refunds and Python quality gates published; CI and PostgreSQL import not yet verified
- [x] Python ingestion pipeline source published (runtime acceptance pending)
- [ ] SQL analytical cases
- [x] Python in-memory financial and referential quality checks published (runtime verification pending)
- [ ] PostgreSQL-backed end-to-end data quality checks
- [ ] BI dashboards
- [ ] Reproducible local deployment
- [ ] Final analytical report

## Daily journal

### Day 01 — 2026-11-13
**Goal:** Establish the scope, roadmap and documentation baseline.  
**Artifacts:** README.md, PROJECT_CHARTER.md, ROADMAP.md, ARCHITECTURE.md, DATA_MODEL.md, METRICS.md, quality and contribution standards.  
**Validation:** Published GitHub files were read back and confirmed.  
**Limitations:** No executable database or dashboards yet.

### Day 02 — 2026-11-14
**Goal:** Translate the business problem into stakeholder needs and measurable questions.  
**Artifacts:** [STAKEHOLDER_REQUIREMENTS.md](STAKEHOLDER_REQUIREMENTS.md).  
**Validation:** Five roles, twelve questions, six initial requirements and four scenarios documented.

### Day 03 — 2026-11-15
**Goal:** Formalize testable system requirements and freeze MVP business semantics.  
**Artifacts:** [REQUIREMENTS.md](REQUIREMENTS.md), [ACCEPTANCE_TESTS.md](ACCEPTANCE_TESTS.md), [USE_CASES.md](USE_CASES.md), [ADR-005](ADR/005-mvp-business-rules.md).  
**Validation:** GitHub publication verified; runtime tests not executed.

### Day 04 — 2026-11-16 (completed early 2026-11-15)
**Goal:** Describe order, refund, analytics and attribution processes and source-to-report data flows.  
**Artifacts:** [PROCESSES.md](PROCESSES.md), [DATA_FLOWS.md](DATA_FLOWS.md), [EVENT_TAXONOMY.md](EVENT_TAXONOMY.md), [ADR-006](ADR/006-quality-gated-analytics.md).  
**Validation:** Documentation consistency reviewed and files read back from GitHub. Mermaid source written; rendered diagrams not visually verified. No pipeline execution or database tests performed.  
**Key decisions:** Quality-gated publication, session-based ordered funnel, explicit error codes and attribution limitations.  
**Open questions:** Refund status field missing in original data model; session timeout and late-arriving events; daily spend granularity.  
**Next step:** Resolve field-level contracts in Day 05 data dictionary.

### Day 05 — 2026-11-17 (completed early 2026-11-16)
**Goal:** Define field-level types, nullability, keys, enums, money rules and cross-table invariants.
**Artifacts:** [DATA_DICTIONARY.md](DATA_DICTIONARY.md), [DATA_MODEL.md](DATA_MODEL.md), [DATA_FLOWS.md](DATA_FLOWS.md).
**Validation:** GitHub files published and read back. Documentation-only checks; PostgreSQL schema not yet implemented.
**Decisions:** Refund lifecycle status added; explicit session end; campaign spend whole-campaign; currency CU.
**Next:** Review ER cardinalities on Day 06, implement DDL on Day 07.

### Day 06 — 2026-11-18 (completed early 2026-11-16)
**Goal:** Review ten-entity relational design, cardinality, normalization, integrity boundaries and indexes.
**Artifacts:** [RELATIONAL_DESIGN_REVIEW.md](RELATIONAL_DESIGN_REVIEW.md), [CONSTRAINT_MATRIX.md](CONSTRAINT_MATRIX.md), [INDEX_STRATEGY.md](INDEX_STRATEGY.md), [ADR-007](ADR/007-relational-integrity-boundaries.md).
**Validation:** Source documents reviewed for consistency and GitHub file publication checked. No PostgreSQL execution or measured index benchmarks.
**Decisions:** FK/CHECK/partial unique index for local integrity; cross-table invariants in quality suite.
**Next:** Day 07 executable DDL, clean build and negative fixture tests.

### Day 07 — 2026-11-18 (implementation published; acceptance gate open)
**Goal:** Build PostgreSQL DDL v1 and executable verification fixtures.
**Artifacts:** [migration](../database/migrations/001_initial_schema.sql), [constraint fixtures](../database/tests/001_constraints.sql), [quality gate SQL](../database/tests/002_quality_gate.sql), [test runner](../database/tests/run_constraints.sh), [setup guide](POSTGRESQL_SETUP.md).
**Verification:** GitHub publication and file read-back; local PostgreSQL execution unavailable (psql/server/Docker absent). Migration and fixtures **not executed**, so clean-schema acceptance criterion remains unverified.
**Decisions:** 10 tables; local CHECK/FK constraints; partial unique captured-payment index; 13 expected negative fixtures; cross-table quality queries separate.
**Open:** Run migration and tests on a PostgreSQL-equipped machine before closing Issue #6.
**Next:** Day 08 synthetic data specification after runtime gate is satisfied.

### Day 08 — 2026-11-20 (completed early 2026-11-19)
**Goal:** Specify a reproducible synthetic e-commerce dataset, distributions, edge cases and generator interface.
**Artifacts:** [SYNTHETIC_DATA_SPEC.md](SYNTHETIC_DATA_SPEC.md), [SYNTHETIC_EDGE_CASES.md](SYNTHETIC_EDGE_CASES.md), [GENERATOR_CONTRACT.md](GENERATOR_CONTRACT.md), [synthetic_data.json](../config/synthetic_data.json).
**Validation:** Documentation and JSON configuration published and read back from GitHub; no generator execution, dataset hashes or PostgreSQL imports have been performed.
**Decisions:** Seed 20261120, 2025 UTC observation window, fictional CU, stable ID ordering, independent RNG streams and separate invalid fixtures.
**Open:** Day 07 migration still awaits PostgreSQL runtime verification.
**Next:** Day 09 customer/catalog generator.

### Day 09 — 2026-11-21 (published early 2026-11-20)
**Goal:** Implement deterministic synthetic customer and catalog generation.
**Artifacts:** [Python generator](../src/generator.py), [unit tests](../tests/test_generator.py), [GitHub Actions workflow](../.github/workflows/day09-generator.yml), [run guide](DAY09_GENERATOR.md).
**Validation:** Local development prototype: 10/10 unit tests passed; 12 categories, 240 products and 10,000 customers generated, manifest hashes repeated. GitHub files read back. GitHub Actions status for the exact published revision not confirmed; PostgreSQL import not performed.
**Decisions:** Standard-library Python; deterministic independent RNG streams; data outputs generated on demand.
**Open:** Verify GitHub CI and Day 07 PostgreSQL migration.
**Next:** Day 10 order/item/payment generator.

### PostgreSQL Day 07 verification follow-up — 2026-11-20
**Goal:** Remove the need for user-installed PostgreSQL by using a disposable GitHub Actions PostgreSQL 16 service.
**Artifacts:** [PostgreSQL CI workflow](../.github/workflows/postgres-integration.yml), [schema assertions](../database/tests/003_schema_assertions.sql), [quality-gate fixtures](../database/tests/004_quality_gate_assertions.sql), [setup guide](POSTGRESQL_SETUP.md).
**Verification:** GitHub source publication verified. A successful PostgreSQL CI run has **not** been observed yet; Day 07 acceptance issue remains open until that evidence exists.
**Next:** Inspect the Actions run; fix any failures and record the actual result.

### CI status update — 2026-11-20
**Day 09:** User-provided GitHub Actions screenshot shows both Day 09 Python Generator Checks runs successful (15s and 9s). Issue #8 closed. This is evidence of overall workflow success; individual step logs were not inspected.
**Day 07:** Earlier screenshot shows latest PostgreSQL Integration Tests run green (28s), after two red runs. Job logs not independently reviewed; Issue #6 remains open pending acceptance evidence.
**Next:** Day 10 and final Day 07 log review.

### Day 07 acceptance closure — 2026-11-20
**Evidence:** User-provided GitHub Actions screenshot shows latest PostgreSQL schema integration test run successful (green check, 28 seconds) after two failed earlier attempts. The committed workflow includes transactional migration, schema assertions, 13 negative constraint fixtures, cross-table quality fixtures and final rollback check; its overall green status indicates those configured steps completed without failing the workflow.
**Limitation:** Individual job logs and assertions were not independently retrieved. This records workflow-level evidence, not a separate manual database audit.
**Decision:** Close Issue #6 as the requested clean-schema CI gate has a successful workflow result. Follow-up regression and detailed log review remain appropriate.

### Day 10 — 2026-11-22 (published early 2026-11-21)
**Goal:** Generate deterministic orders, order lines and payment attempts.
**Artifacts:** [Order generator](../src/order_generator.py), [integrated CLI](../src/generator.py), [unit tests](../tests/test_orders.py), [CI](../.github/workflows/day09-generator.yml), [runbook](DAY10_TRANSACTIONS.md).
**Verification:** GitHub source published; CI execution result not independently observed yet. No PostgreSQL import claim.
**Decisions:** Decimal-based discounted line totals, exactly one captured payment for completed orders, no captures for other statuses, seeded independent transaction RNG.
**Open:** CI green run and actual six-table PostgreSQL import verification.
**Next:** Day 11 marketing, sessions and events.

### Day 10 CI stabilization — 2026-11-21
**Incident:** GitHub Actions screenshot shows Day 10 CI failures on several consecutive push commits.
**Root cause identified in source:** `parse_config` mistakenly required exact `counts` for `order_items` and `payments`, which are configured only under `targets_approximate`.
**Fix:** Parse only exact-count tables; verify manifest checksums for all six CSVs; change Python CI to a single Python 3.12 job with `workflow_dispatch` only. This avoids an email-producing workflow run on each push.
**Evidence:** Updated files published and read back from GitHub. A passing CI run for the new revision has not yet been observed. Issue #9 remains open pending execution.

### Day 10 acceptance — 2026-11-21
**Evidence:** User-provided GitHub Actions screenshot shows Python synthetic data generator checks #9 (commit `1aebeecc`) succeeded in 23 seconds. This confirms the workflow for that revision, including unit tests, generation, validation and repeatability checks configured at the time of the run.
**CI noise:** Subsequent workflow revision switches to manual-only dispatch and one Python 3.12 job, preventing repeated automatic push runs. That manual-only revision has not itself been run in the screenshot.
**Decision:** Close Issue #9 for the Day 10 generator acceptance gate. Full six-table PostgreSQL import and future CI workflow revisions are not independently verified.

### Day 11 — 2026-11-22 (published ahead of roadmap date)
**Goal:** Generate deterministic campaigns, sessions and ordered funnel events with optional purchase linkage.
**Artifacts:** [marketing generator](../src/marketing_generator.py), [integrated CLI](../src/generator.py), [marketing tests](../tests/test_marketing.py), [runbook](DAY11_MARKETING.md), [manual CI workflow](../.github/workflows/day09-generator.yml).
**Verification:** GitHub source publication and read-back. The current code has not yet been observed passing GitHub Actions; local git clone was blocked by unavailable external DNS. Issue #10 stays open until verified.
**Decisions:** 24 fictional campaigns, 100k sessions, independent seeded streams, strict funnel ordering, purchase/customer match, explicit whole-campaign spend and unattributed sessions.
**Open:** CI green evidence, refunds, PostgreSQL import, end-to-end SQL quality gate.
**Next:** Day 12 data quality and remaining refunds table.

## Daily journal template

### Day NN — YYYY-MM-DD
**Goal:**  
**Artifacts changed:**  
**Validation performed:**  
**Key decisions:**  
**Open questions:**  
**Next step:**  

Do not check off an item until the corresponding artifact exists and has been verified.

### Day 12 — 2026-11-23
**Goal:** Complete ten-entity synthetic data generation with refunds and quality checks.
**Artifacts:** [refund/quality source](../src/refund_quality.py), [generator CLI](../src/generator.py), [tests](../tests/test_refunds.py), [guide](DAY12_QUALITY.md), [manual-only CI](../.github/workflows/day09-generator.yml).
**Verification:** Source and documentation published on GitHub. No successful CI run for this revision observed. External Git clone unavailable in current environment (DNS failure). PostgreSQL import and SQL quality-gate results not confirmed.
**Publication policy:** Few meaningful commits; manual-only CI prevents per-commit email noise. Do not manufacture contribution activity.
**Open:** Day 11 CI, Day 12 CI, real ten-table PostgreSQL import, SQL quality gate.
**Next:** Day 13 SQL fundamentals after quality acceptance.

### Day 13 — 2026-11-25
**Artifacts:** [SQL fundamentals casebook](../database/analytics/day13_fundamentals.sql).
**Scope:** Ten business queries covering filtering, joins, grouping, HAVING, anti-joins, category sales, monthly AOV, payment attempts and settled refunds. Completed-order totals are aggregated before calculating AOV. UTC reporting; refund settlement month is separate from order month.
**Run:** `psql -X -v ON_ERROR_STOP=1 -f database/analytics/day13_fundamentals.sql` against a populated PostgreSQL database. The read-only transaction checks sales/capture reconciliation and rejects empty completed-order datasets and missing order items.
**Verification:** Source publication only; PostgreSQL execution and fixture results pending. No numerical findings claimed. Day 11–12 CI acceptance remains pending. No workflow changes or automatic generator runs requested.
**Next:** Day 14 revenue and order KPI mart.

### Day 14 — 2026-11-27
**Artifact:** [Revenue KPI mart](../database/analytics/day14_revenue_mart.sql).
**Design:** Three reusable views at completed-order, daily and monthly grain. UTC order placement date for sales; UTC settlement date for refunds. Refund-only dates retained; no zero-activity calendar spine. AOV is weighted by order count and null without orders. Currency CU, synthetic data only.
**Run:** After migration 001 and loading validated synthetic data, execute `psql -X -v ON_ERROR_STOP=1 -f database/analytics/day14_revenue_mart.sql`. Requires permission to create analytics schema/views. DDL commits before read-only acceptance checks; failed acceptance does not remove views.
**Acceptance:** Compare completed order counts, captured amounts and settled refunds to monthly totals; verify daily identities and per-order capture reconciliation. Source published; runtime results not verified. No actual KPI values claimed. Day 11–13 runtime gates remain pending.
**Next:** Day 15 window functions and CTE casebook.

### Day 15 — 2026-11-27
**Artifact:** [Advanced SQL window casebook](../database/analytics/day15_windows.sql).
**Scope:** Six analytical cases: customer rankings, top product revenue ranks by category, calendar-day cumulative sales and seven-day moving average, month-over-month growth, customer purchase sequences and monthly revenue share. Uses CTEs, RANK, DENSE_RANK, ROW_NUMBER, LAG, LEAD and explicit window frames.
**Decisions:** UTC calendar; internal missing dates/months filled with zero within observed bounds only; first six moving-average days return NULL; zero prior-month sales yields undefined growth (NULL); equal sales share ranks; stable row numbering uses customer/order IDs. Top three ranks may contain more than three products. Monetary values CU, synthetic data only.
**Run:** After successful Day 14 acceptance, execute `psql -X -v ON_ERROR_STOP=1 -f database/analytics/day15_windows.sql`. Read-only repeatable-read transaction. Inline deterministic fixtures check ties, missing calendar dates, lag/lead boundaries, cumulative sales and full-window average. Data checks reject empty completed sales and reconcile daily sales to order sales.
**Verification:** Source reviewed against Day 14 view definitions and published. Local PostgreSQL executable unavailable; fixtures and full dataset queries not executed. Day 11–15 runtime acceptance remains pending. No CI dispatch or fabricated numerical findings.
**Next:** Day 16 customer retention and cohort analysis.

### Day 16 — 2026-11-30
**Artifact:** [Customer retention SQL](../database/analytics/day16_retention.sql).
**Scope:** Monthly first-observed-purchase cohorts, distinct monthly active buyers, zero-activity cells, cohort age and retention percentages; 30-day repeat purchase with mature denominators and deterministic order ranking.
**Decisions:** Fixed synthetic 2025 UTC observation period, exclusive 2026-01-01 cutoff; exact 30-day repeat included, immature first purchases excluded. First observed purchase is not necessarily lifetime first purchase. Assumes complete observation through year end.
**Run:** `psql -X -v ON_ERROR_STOP=1 -f database/analytics/day16_retention.sql` after validated data import. Includes boundary fixture and nonempty dataset assertion.
**Verification:** Source publication; SQL runtime and fixture execution not confirmed. No CI dispatch or empirical retention values claimed.
**Next:** Day 17 RFM segmentation.

### Day 17 — 2026-12-01
**Artifact:** [RFM segmentation SQL](../database/analytics/day17_rfm.sql).
**Scope:** Customer-level recency, frequency, monetary metrics; fixed 1–5 scores; six mutually exclusive segments; segment summary and separate non-buyer count.
**Decisions:** Snapshot 2026-01-01 UTC, 2025 completed purchases only, monetary sales after discounts before refunds in CU. Fixed illustrative thresholds and rule priority; at-risk label is descriptive, not a validated churn prediction. Non-buyers excluded from RFM.
**Run:** After Day 14 views and validated data import, execute `psql -X -v ON_ERROR_STOP=1 -f database/analytics/day17_rfm.sql`. Reconciles buyer counts, orders and sales; checks score bounds, uniqueness and segment coverage. DDL commits before acceptance checks.
**Verification:** Source published; PostgreSQL execution and actual segment distribution not confirmed. No CI dispatch.
**Next:** Day 18 funnel analysis.

### Day 18 — 2026-12-02
**Artifact:** [Ordered session funnel](../database/analytics/day18_funnel.sql).
**Scope:** Session-level and aggregate views, five ordered stages, previous-stage and overall conversion, lost sessions, campaign breakdown including unattributed sessions.
**Decisions:** 2025 UTC session-start cohort; events may cross the reporting boundary but must remain inside session bounds. Earliest qualifying timestamp strictly after preceding stage; ties do not progress. Purchase requires completed order, matching known customer and placement within session before or at purchase event. Anonymous sessions may reach non-purchase stages. Stage membership is session-level, not product-level. Missing start is a quality exception. Zero denominator returns NULL.
**Run:** After migration and validated data import, execute `psql -X -v ON_ERROR_STOP=1 -f database/analytics/day18_funnel.sql`. Checks nonempty cohort, valid starts, uniqueness, coverage, ordered progression and conversion bounds. DDL commits before acceptance.
**Verification:** Source reviewed against event taxonomy and schema; publication verified by read-back. PostgreSQL execution and edge-case fixture results not confirmed. No CI dispatch or numerical findings claimed.
**Next:** Day 19 marketing efficiency.

### Day 19 — 2026-12-02
**Artifact:** [Marketing efficiency SQL](../database/analytics/day19_marketing.sql).
**Scope:** Order-level attribution, campaign-level sessions, conversion, orders, revenue, first observed buyers, ROAS and CAC. Includes unattributed orders and campaigns without traffic.
**Decisions:** 2025 UTC order/session cohort; latest qualifying ordered-funnel purchase event wins per order, ties resolved by event ID. First observed completed purchase defines new buyer. Revenue after discounts before refunds; whole-campaign spend, no daily allocation. Assumes campaign spend corresponds to observation coverage. Missing spend and undefined denominators return NULL. Descriptive attribution, not incremental causal impact.
**Run:** After Day 14 and Day 18 views and validated data import, execute `psql -X -v ON_ERROR_STOP=1 -f database/analytics/day19_marketing.sql`. Checks order uniqueness, coverage, revenue, buyer reconciliation and KPI bounds. DDL commits before acceptance.
**Verification:** Source published; PostgreSQL execution and actual KPI values not verified. No CI dispatch.
**Next:** Day 20 cancellations and refunds.

### Day 20 — 2026-12-03
**Artifact:** [Cancellation and refund analytics](../database/analytics/day20_losses.sql).
**Scope:** Four views: order-level financial state, monthly order-cohort cancellation/refund metrics, refund reasons by status, category exposure. Reconciles settled refunds and cancelled category values; checks uniqueness, rate bounds and order financial state.
**Decisions:** 2025 UTC placement cohort with settlement cutoff 2026-01-01 exclusive; recorded order status, not cancellation event date. Cancellation denominator all orders; refund order denominator completed orders; amount denominator completed sales after discounts. Cancelled order value is unrealized sales potential, not accounting loss. Category exposure counts distinct orders per category and is not additive; item-level refund allocation unavailable. Cancellation reasons unavailable in schema. Recent cohorts have shorter refund follow-up; no lifetime comparison claimed. Currency CU.
**Run:** After migration and validated data import, execute `psql -X -v ON_ERROR_STOP=1 -f database/analytics/day20_losses.sql`. DDL commits before read-only acceptance checks.
**Verification:** Source reviewed against migration and metric dictionary; PostgreSQL execution and actual KPI results not confirmed. No CI dispatch.
**Next:** Day 21 EXPLAIN ANALYZE and query performance.

### Day 21 — 2026-12-04
**Artifact:** [Query performance experiment](../database/analytics/day21_performance.sql).
**Scope:** Three paired baseline/candidate EXPLAIN (ANALYZE, BUFFERS, SETTINGS, FORMAT JSON) cases: selective completed orders, purchase-event aggregation and customer revenue. Two experimental partial indexes; candidate storage sizes and existing index inventory.
**Run:** On a disposable populated PostgreSQL database, execute `psql -X -v ON_ERROR_STOP=1 -f database/analytics/day21_performance.sql`. Repeat at least five times under comparable load; compare median execution times, buffers, row estimates and index size. Record write overhead separately before adoption.
**Decisions:** Transaction rollback preserves the original schema; no permanent index adoption. Index builds can warm caches, so paired timings alone do not prove causal improvement. Sequential scans may be appropriate. No forced planner settings.
**Verification:** Source published; benchmark execution, actual plans and speedups not verified. No CI dispatch. Day 06 index strategy remains a candidate design pending measurements.
**Next:** Day 22 reusable analytical marts.

### Day 22 — 2026-12-05
**Artifact:** [BI presentation layer](../database/analytics/day22_bi_marts.sql).
**Contracts:** `bi.executive_monthly`: one row per calendar month, 12 rows including empty months; transaction-period sales/refunds, order-cohort cancellations/refunds, session-start conversions. `bi.customer_snapshot`: one row per customer at 2026-01-01, includes non-buyers with zero frequency/monetary and NULL scores. `bi.marketing_campaign`: one row per campaign plus nullable unattributed bucket, whole-campaign spend. `bi.product_monthly`: one row per product and observed sales month, additive units and line revenue; distinct order counts are non-additive across products.
**BI rules:** UTC 2025, CU, synthetic data only. Recompute AOV, conversion, cancellation, refund rate, ROAS and CAC from summed numerators/denominators; do not average percentages. Do not join facts of different grains directly. Settlement-period refunds and order-cohort refunds are separate metrics. Ordinary views are live queries, not cached materialized views.
**Run:** After migration, validated data import and successful Day 14, 17, 18, 19, 20 scripts, execute `psql -X -v ON_ERROR_STOP=1 -f database/analytics/day22_bi_marts.sql`. View creation and acceptance share one transaction; failed checks prevent commit. Checks cross-mart sales totals, completed order counts, customer coverage, session counts, uniqueness and financial identities.
**Verification:** Source reviewed against upstream view contracts; publication verified by read-back. PostgreSQL execution and BI connection not confirmed; no actual KPI values claimed. No CI dispatch.
**Next:** Day 23 Python ETL.

### Day 23 — 2026-12-05
**Artifact:** [Python ETL](../src/etl.py).
**Scope:** Manifest checksum, exact CSV header, row width and count verification; dependency-ordered COPY of ten tables; database count reconciliation and SQL quality gate. Single transaction, rollback on failure, locks against concurrent writes, rejects nonempty targets rather than deleting data.
**Run:** Install `python -m pip install 'psycopg[binary]>=3.2,<4'`, apply migration 001 to a new database, generate CSVs with `python -m src.generator --output data/generated`, verify using `python -m src.etl --verify-only`, then configure AXIOM_DSN or libpq environment variables and run `python -m src.etl`. Do not commit credentials. Run analytical scripts only after successful import.
**Decisions:** Empty-target full load, not incremental/upsert ETL. CSV bytes retained in memory to prevent changes between verification and COPY; intended for current synthetic dataset scale. Manifest integrity is not authenticity. Existing SQL gate plus non-completed capture check, not exhaustive validation.
**Verification:** Source published; live PostgreSQL COPY, rollback and integration tests not executed. No CI dispatch.
**Next:** Day 24 automated tests and integration acceptance.

### Day 24 — 2026-12-06
**Artifacts:** [ETL unit tests](../tests/test_etl.py), [manual integration workflow](../.github/workflows/day24-integration.yml).
**Scope:** Seven offline bundle tests; PostgreSQL 16 disposable service; full generator, migration, transactional ETL, repeat-load rejection and analytical acceptance scripts for Days 13–20 and 22.
**Run:** Dispatch Day 24 end-to-end acceptance manually from GitHub Actions. Local offline tests: `python -m unittest discover -s tests -p test_etl.py -v`.
**Decisions:** Manual-only CI to avoid notification spam; performance benchmark Day 21 excluded from correctness gate. Offline fixtures test CSV structure, not domain validity. Explicit rollback-on-quality-failure integration fixture remains outstanding.
**Verification:** Source published; workflow and tests not executed. No green acceptance claim or CI dispatch.
**Next:** Day 25 executive dashboard, subject to runtime acceptance.

### Day 25 — 2026-12-07
**Artifact:** [Executive Streamlit dashboard](../dashboards/executive.py).
**Scope:** Seven KPI cards, month-range filter, three charts, monthly detail and filtered CSV export. Reads only bi.executive_monthly; recomputes rates from summed numerators and denominators.
**Run:** After successful Day 24 acceptance, install `python -m pip install 'streamlit>=1.40,<2' 'pandas>=2.2,<3' 'psycopg[binary]>=3.2,<4'`, configure AXIOM_DSN with a read-only database role, then run `streamlit run dashboards/executive.py` from repository root.
**Decisions:** Streamlit chosen for Python-native BI; 60-second cache for a single configured database, explicit refresh, read-only transaction, no fabricated demo values. Local dashboard, not a public multi-tenant deployment. Dependency ranges are not a lockfile.
**Verification:** Source published; live database connection, UI rendering and KPI acceptance not executed. No CI dispatch.
**Next:** Day 26 customer analytics dashboard.

### Day 26 — 2026-12-11
**Artifact:** [Customer dashboard](../dashboards/customers.py).
**Scope:** Region, acquisition source and RFM segment filters; six KPIs; segment size, segment sales and buyer frequency charts; filtered CSV. One row per customer at 2026-01-01. Non-buyers included in customer counts; buyer-only frequency denominator; sales before refunds.
**Run:** Use Day 25 dependencies and read-only AXIOM_DSN after Day 24 acceptance; `streamlit run dashboards/customers.py`.
**Verification:** Source reviewed against Day 22 contract; live UI and database acceptance pending.

### Day 27 — 2026-12-11
**Artifact:** [Marketing dashboard](../dashboards/marketing.py).
**Scope:** Channel and campaign filters, six KPIs, channel revenue/spend and conversion charts, channel efficiency table, campaign detail and filtered CSV. Whole-campaign spend; no monthly allocation. Unattributed bucket retained for traffic/revenue, excluded from ROAS/CAC; known-spend subset used for both numerator and denominator. Zero or missing denominators display N/A. Ratios recomputed from totals.
**Run:** Same dependencies and connection as Day 25; `streamlit run dashboards/marketing.py`.
**Decisions:** Separate local Streamlit entry points, 60-second cache, read-only transactions; no invented metrics or causal claims. No CI dispatch. Live database and UI tests pending.
**Next:** Day 28 business case report; actual findings require successful runtime acceptance.

### Day 28 — 2026-12-13
**Artifact:** [Business case report](DAY28_BUSINESS_CASE.md).
**Scope:** Five business questions, reproducible read-only evidence queries, evidence register, proposed action plan, limitations and release acceptance criteria.
**Decisions:** Recommendations are hypotheses, not verified findings. No fabricated KPI values or causal claims. Original target release date has passed; release remains pending.
**Verification:** Report source published; numerical queries and runtime acceptance not executed. No CI dispatch.
**Next:** Day 29 Docker and deployment runbook.

### Day 29 — 2026-12-14
**Artifact:** [Docker Compose](../compose.yaml).
**Local runbook:** From repository root with Docker Compose v2, run `docker compose config` then `docker compose up -d`. Inspect `docker compose logs -f init` and `docker compose ps -a`. Initialization generates synthetic CSVs, loads an empty PostgreSQL 16 database, creates analytical marts and grants a dedicated dashboard reader access to BI views. After init exits successfully, open http://localhost:8501 (executive), http://localhost:8502 (customers), http://localhost:8503 (marketing). Stop with `docker compose stop`; resume existing containers with `docker compose start db executive customers marketing` after successful initialization. Fresh rebuild requires `docker compose down -v` (DESTRUCTIVE: deletes this project's database volume; synthetic disposable data only), then `docker compose up -d`. Do not rerun init against a populated database. If initialization fails, inspect logs and fix the cause before resetting the disposable volume.
**Decisions:** Local-only demo, loopback-bound dashboard ports, no exposed database port, demo credentials not suitable for production. Source bind-mounted read-only; dependencies installed at container startup, requiring internet. Version ranges and image tags are not immutable locks. Initialization is deliberately fresh-load only, not a migration or upgrade mechanism. Day 24 acceptance remains separate.
**Verification:** Compose source published; Docker startup, dependency installation, SQL execution and dashboard rendering not tested. No CI dispatch. Original target release date has passed.
**Next:** Day 30 final acceptance and release; do not claim production readiness without runtime evidence.
