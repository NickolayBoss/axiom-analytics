# AXIOM Analytics

[![AXIOM Analytics — аналитика интернет-магазина на синтетических данных](docs/presentation/01-cover.png)](docs/presentation/README.md)

**End-to-end SQL analytics and business intelligence portfolio project**

A fictional e-commerce business needs reliable answers about sales, refunds, customer retention and campaign performance. AXIOM turns deterministic synthetic operational records into governed PostgreSQL metrics, three interactive Streamlit dashboards and a reproducible business case.

**Released:** [v1.0](https://github.com/NickolayBoss/axiom-analytics/releases/tag/v1.0), December 17, 2026. Local acceptance and [Docker CI acceptance](https://github.com/NickolayBoss/axiom-analytics/actions/runs/50017381058) passed. See [actual test evidence](docs/DAY30_ACCEPTANCE.md). All data are synthetic, in fictional currency units (CU), with a 2025 UTC reporting period.

## Visual introduction

[Six project cards](docs/presentation/README.md) explain the business questions, data pipeline, dashboards, synthetic results and acceptance checks. [Download the standalone HTML presentation](https://github.com/NickolayBoss/axiom-analytics/raw/refs/heads/main/docs/presentation/AXIOM_Analytics_Cards.html) and open it in a browser to view offline or print to PDF.

## Architecture

```mermaid
flowchart LR
    A[Seeded synthetic generator] --> B[CSV and SHA-256 manifest]
    B --> C[Transactional Python ETL]
    C --> D[(PostgreSQL 16)]
    D --> E[SQL analytical views and BI marts]
    E --> F[Executive dashboard]
    E --> G[Customer dashboard]
    E --> H[Marketing dashboard]
    E --> I[Business case findings]
```

**Stack:** Python 3.12, PostgreSQL 16, SQL (CTEs, windows, lateral joins, EXPLAIN ANALYZE), psycopg, pandas, Streamlit, Docker Compose and GitHub Actions.

## Quick start

Requirements: Docker Engine and Compose v2, Internet access for the initial image pulls and Python dependencies. Use this on a local development machine only.

```bash
git clone https://github.com/NickolayBoss/axiom-analytics.git
cd axiom-analytics
docker compose config
docker compose up -d
docker compose logs -f init
```

Initialization imports all ten tables into a fresh database and creates the BI views. When init exits successfully, open:

| Dashboard | Local URL | Analysis |
|---|---|---|
| Executive | http://localhost:8501 | Sales, net sales, AOV, refunds, order and session activity |
| Customers | http://localhost:8502 | RFM, segments, buyer frequency and filterable customer snapshot |
| Marketing | http://localhost:8503 | Campaign and channel ROAS, CAC, conversions |

Use the sidebar filters and download filtered CSVs. The database is not externally exposed; dashboards use a restricted reader role. Credentials in Compose are local demo values, not production credentials. For stop/resume and the **destructive** fresh-volume rebuild procedure, read [Day 29](docs/PROGRESS.md#day-29--2026-12-14).

## Verified synthetic baseline

Measured on Python 3.12.16 and PostgreSQL 16.2, seed 20261120.

| Metric | Value |
|---|---:|
| Customers | 10,000 |
| Placed records / completed orders | 40,000 / 31,255 |
| Sessions / funnel purchases | 100,000 / 10,000 |
| Sales after discounts | 37,740,533.90 CU |
| Settled refunds | 907,205.26 CU |
| Net sales | 36,833,328.64 CU |
| Average order value | 1,207.50 CU |
| Session purchase conversion | 10.00% |

These numbers reflect assumptions in the generator, not actual market performance.

## Engineering and validation

- Relational model: ten operational tables, foreign keys, checks and captured-payment uniqueness.
- Data engineering: seeded generation, manifest verification, atomic COPY, reject-repeat-load policy and quality gate.
- SQL casebook: revenue, window analytics, cohorts, retention, RFM, ordered funnel, marketing, losses and index experiments.
- BI marts: executive monthly, customer snapshot, campaign and product monthly; cross-mart sales reconciliation.
- Tests: `python -m unittest discover -s tests -v` (39 tests); database fixtures and analytical assertions; live Streamlit smoke tests via `python scripts/smoke_dashboards.py` with reader DSN.
- [Day 30 acceptance](docs/DAY30_ACCEPTANCE.md) records test commands, outcomes, remaining gates and limitations.

## Project map

| Path | Purpose |
|---|---|
| [src/](src/) | Synthetic data generation and ETL |
| [database/](database/) | Schema, analytics and SQL tests |
| [dashboards/](dashboards/) | Streamlit applications |
| [docs/](docs/) | Requirements, architecture, metrics, case study and delivery history |
| [tests/](tests/) | Python unit and regression tests |
| [compose.yaml](compose.yaml) | Local service definitions |

## Documentation

[Architecture](docs/ARCHITECTURE.md) · [Data model](docs/DATA_MODEL.md) · [Metric dictionary](docs/METRICS.md) · [Business case](docs/DAY28_BUSINESS_CASE.md) · [Portfolio case study](docs/PORTFOLIO_CASE_STUDY.md) · [Roadmap](docs/ROADMAP.md) · [Delivery log](docs/PROGRESS.md)

## Limitations

This is a local portfolio MVP, not a production or multi-tenant deployment. Data are fictional; attribution is not causal, RFM is rule-based, no profit or inventory metrics are modeled, and ETL is a fresh-load process rather than an incremental one. Direct Python dependencies are pinned in requirements.txt; container tags and transitive dependencies are not immutable locks.

MIT — [LICENSE](LICENSE).
