# Day 30 — Final acceptance and v1.0 release

**Execution date:** 2026-12-17. **Base revision audited:** `c621aa90ce1a062fad6d1fac0d785119e9a48463`. Results below are from the Day 30 corrected source, not the original revision.

## Acceptance record

| Scope | Observed outcome |
|---|---|
| Baseline Python suite | FAIL: 37 tests, 6 errors and 1 failure, all stemming from invalid session bounds |
| Corrected Python suite | PASS: 39 tests in 47.643 s, including two new boundary regressions |
| PostgreSQL migration, schema assertions, constraint fixtures | PASS: 10 tables, 11 FKs, captured-payment index, 13 expected constraint violations; valid fixture and over-refund checks |
| Data generation and manifest | PASS: all ten CSVs generated, validated, hashed and loaded |
| Transactional ETL | PASS: COPY row counts match manifest; quality gate passed; repeat load rejected; forced quality-gate failure rolled back all ten tables on a fresh test database |
| SQL analytics | PASS: Days 13, 14, 15, 16, 17, 18, 19, 20, 22 executed via psql with ON_ERROR_STOP; all embedded assertions passed |
| Day 21 performance | PASS: five rollback-safe EXPLAIN ANALYZE experiments executed; measurement summary below |
| Compose initialization SQL | PASS: exact psycopg multi-statement execution used by Compose verified for Days 14, 17, 18, 19, 20 and 22 |
| Streamlit | PASS: executive, customers, marketing AppTest against live PostgreSQL using read-only BI role; displayed KPI values reconciled to SQL, filter interactions verified |
| Docker Compose deployment | PASS on [GitHub Actions](https://github.com/NickolayBoss/axiom-analytics/actions/runs/50017381058): config, container start, HTTP health, Streamlit AppTest, Python suite and analytical SQL. Local environment had no Docker daemon. |
| Browser visual review/screenshots | NOT RUN; AppTest executes Streamlit code and widgets, not a visual browser screenshot |
| Release v1.0 | PASS: [v1.0 published](https://github.com/NickolayBoss/axiom-analytics/releases/tag/v1.0) after acceptance, target f6ab2c4300c149f4d37b35c9bbe7c71f2b00ee78 |

## Defects corrected

- Exclude linked orders less than six minutes before observation end, preventing session timestamps extending beyond the supported window.
- Require linked-session campaigns to be active both at session start and purchase date, preserving the original attribution contract.
- Rename the reserved PostgreSQL window identifier `trailing` in Day 15.
- Include query and DSN in Streamlit cache keys; identical customer and marketing fetch functions otherwise returned each other's cached DataFrame.
- Run ANALYZE after initial load so PostgreSQL has real row statistics before analytical checks.
- Pin tested direct Python dependencies and provide a CI gate that exercises Docker Compose, HTTP health, real dashboards and analytical SQL before publishing a release.

## Reproduction and data provenance

Environment: Linux, Python 3.12.16, PostgreSQL 16.2 (local ephemeral server), psycopg 3.3.10, pandas 2.2.3, Streamlit 1.68.0. Seed 20261120, UTC, synthetic 2025. PostgreSQL was started on loopback with isolated test data, not a production database.

Manifest SHA-256: `8df858c745021815a5955d5a60671fb05adc2c10fe05195e8dbd3664150cc8df`.

| Table | Loaded rows |
|---|---:|
| categories | 12 |
| products | 240 |
| customers | 10,000 |
| orders | 40,000 |
| order_items | 76,234 |
| payments | 43,677 |
| campaigns | 24 |
| sessions | 100,000 |
| events | 254,557 |
| refunds | 1,456 |

Reproduce generation and offline tests from repo root:

```bash
python -m pip install -r requirements.txt
python -m unittest discover -s tests -v
python -m src.generator --output /tmp/axiom-generated
python -m src.etl --input /tmp/axiom-generated --verify-only
```

For PostgreSQL verification, use a **fresh disposable database** selected through AXIOM_DSN and the libpq PG* variables. Apply migration 001, run `database/tests/run_constraints.sh` and SQL fixtures 003 and 004 before import. Then run `python -m src.etl --input /tmp/axiom-generated`, `ANALYZE`, analytical scripts 13–20 and 22 in order using `psql -X -v ON_ERROR_STOP=1 -f`. Day 21 can be run separately on a disposable loaded database. Use the BI reader DSN to run `python scripts/smoke_dashboards.py`.

## Day 21 performance evidence

Median execution time across five runs on the 40,000-order synthetic fixture (milliseconds, EXPLAIN ANALYZE):

| Query | Existing indexes | Candidate indexes |
|---|---:|---:|
| A: selective order date range | 0.486 | 0.308 |
| B: purchase event lookup | 23.334 | 5.865 |
| C: revenue aggregation | 64.800 | 67.958 |

These are local observations, not a production guarantee. The benchmark was not isolated from cache effects or system load; no causal speedup is claimed. Candidate indexes were rolled back. The planned 100,000-order performance SLA (AT-19) was not tested.

## Release gate and operational limits

The [Day 30 CI workflow](../.github/workflows/day30-release-acceptance.yml) runs once on its initial push and may be dispatched manually. It uses a fresh runner, validates Compose, starts the services, checks true HTTP health, runs Streamlit AppTest, the Python suite and analytical SQL. Only after the acceptance job succeeds does the release job publish v1.0 for that exact commit on main. Existing releases are never replaced. The older [PostgreSQL schema workflow](https://github.com/NickolayBoss/axiom-analytics/actions/runs/50017381141) also passed. Both workflows were automatically triggered by one implementation commit; no manual CI dispatches. A documentation-only follow-up records the observed results without changing the tested source. The release tag remains on the tested implementation commit.

Docker tests passed on GitHub Actions; browser screenshots, external deployment, production security hardening, immutable dependency locking and AT-19 remain outside the verified scope. No claim is made that every individual historical AT-01–20 fixture has been independently executed. The project is a synthetic local portfolio MVP, not commercial software.
