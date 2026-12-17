# Architecture — Implemented MVP

> **Status:** Implemented source and local PostgreSQL/Streamlit acceptance. Docker acceptance is tracked in [Day 30](DAY30_ACCEPTANCE.md).

## System context

```mermaid
flowchart LR
    A[Deterministic synthetic generator] --> B[Raw CSV datasets]
    B --> C[Python validation and loading]
    C --> D[(PostgreSQL operational model)]
    D --> E[SQL analytical marts]
    E --> F[Streamlit dashboards]
    E --> G[Business case reports]
    C --> H[Data quality checks]
    D --> H
```

## Repository layout

```text
axiom-analytics/
├── config/                  # synthetic data parameters
├── database/
│   ├── migrations/          # operational PostgreSQL schema
│   ├── analytics/           # SQL casebook and BI marts
│   └── tests/               # constraints and quality checks
├── dashboards/              # executive, customers, marketing
├── docs/                    # requirements, metrics, evidence
├── scripts/                 # runtime smoke tests
├── src/                     # generator and ETL
├── tests/                   # Python unittest suite
├── compose.yaml
└── .github/workflows/
```

## Architectural decisions

- **Database:** PostgreSQL for relational constraints, SQL analytics and query plans.
- **Generator:** Python with fixed random seed and configuration for dataset size.
- **BI:** Three Streamlit applications using read-only PostgreSQL BI views.
- **Execution:** Docker Compose for PostgreSQL and BI; scripts for generation/loading.
- **Analytics:** Version-controlled SQL, separated into exploration, reusable marts and business cases.
- **Testing:** SQL assertions plus Python tests for generation and pipeline behavior.

## Data layers

1. **Source:** generated records representing fictional business operations.
2. **Validated operational model:** typed relational tables with keys and constraints.
3. **Analytical marts:** standardized views at documented grains.
4. **Consumption:** dashboards, reports and evidence-backed recommendations.

## Data governance

Only fictional synthetic records. Do not commit real personal information, passwords, connection strings or large binary dumps. Use environment variables for local secrets, and publish only safe example configurations.

## Performance plan

Begin with representative small datasets. For optimization experiments, scale data volume, capture query plan, timing and row counts before/after, and avoid attributing improvement to an index without repeatable evidence.
