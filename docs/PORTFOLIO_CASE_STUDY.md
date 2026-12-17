# Portfolio Case Study — AXIOM Analytics

> **Status:** v1.0 published following local and Docker CI acceptance. Numerical synthetic case completed; no real business outcomes are claimed.

## Project overview
**Role:** SQL / Data / Systems Analyst (independent portfolio project)  
**Domain:** Fictional e-commerce marketplace  
**Duration:** November–December 2026 (planned 30-day MVP)  
**Data:** Deterministically generated synthetic data, not real customer information.

## Problem
A fictional retail organization lacks consistent metrics across order, payment, refund and marketing data. Analysts need to establish trustworthy KPI definitions and reproducible reporting.

## Approach
1. Gather and prioritize business questions and acceptance criteria.
2. Design a normalized PostgreSQL schema and document relationships.
3. Generate and validate synthetic operational records.
4. Build advanced SQL analyses and reconcile business KPIs.
5. Automate local data loading and validation with Python.
6. Publish BI dashboards and a decision-focused analytical report.

## Technical stack
PostgreSQL, SQL, Python, Streamlit, Docker Compose, Mermaid, GitHub.

## Evidence

- [Data model](DATA_MODEL.md) and [implemented migration](../database/migrations/001_initial_schema.sql).
- [Day 30 acceptance](DAY30_ACCEPTANCE.md): 39 Python tests, real PostgreSQL import and SQL assertions, five performance experiments, three live Streamlit smoke tests.
- [Business case](DAY28_BUSINESS_CASE.md): measured synthetic findings and reproducible evidence queries.
- [Docker workflow](../.github/workflows/day30-release-acceptance.yml): container acceptance passed before v1.0 publication. Browser screenshots and 100k-order performance SLA remain unverified.

## Resume bullets — verified project scope

- Designed and implemented a ten-table PostgreSQL commerce schema with relational constraints and documented business rules.
- Built deterministic Python generation and transactional ETL for 40,000 orders and 100,000 sessions, validating checksums, row counts, quality rules and rollback behavior.
- Developed SQL revenue, retention, RFM, funnel and marketing analyses and tested four BI marts and three Streamlit dashboards against PostgreSQL.

**Usage note:** This is a synthetic independent portfolio project. Do not claim real commercial impact or production deployment.
