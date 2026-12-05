"""Transactional CSV ingestion into an empty migrated PostgreSQL database.
Requires psycopg 3: python -m pip install 'psycopg[binary]>=3.2,<4'.
Connection via AXIOM_DSN or standard libpq environment variables.
"""
import argparse
import csv
import hashlib
import io
import json
import os
from pathlib import Path

from src.generator import FIELDS

TABLES = ("categories", "products", "customers", "orders", "order_items",
          "payments", "campaigns", "sessions", "events", "refunds")


def verify_bundle(directory):
    """Validate manifest, exact headers, row widths, counts and hashes before DB access."""
    directory = Path(directory)
    manifest = json.loads((directory / "manifest.json").read_text(encoding="utf-8"))
    if manifest["validation"]["status"] != "passed":
        raise ValueError("Generator validation did not pass")
    if set(manifest["files"]) != {f"{t}.csv" for t in TABLES}:
        raise ValueError("Unexpected manifest file set")
    bundle = {}
    for table in TABLES:
        name = f"{table}.csv"
        raw = (directory / name).read_bytes()
        meta = manifest["files"][name]
        if hashlib.sha256(raw).hexdigest() != meta["sha256"]:
            raise ValueError(f"Checksum mismatch: {name}")
        reader = csv.reader(io.StringIO(raw.decode("utf-8"), newline=""), strict=True)
        if next(reader, None) != FIELDS[table]:
            raise ValueError(f"Header mismatch: {name}")
        count = 0
        for row in reader:
            if len(row) != len(FIELDS[table]):
                raise ValueError(f"Row width mismatch: {name}")
            count += 1
        if type(meta["rows"]) is not int or count != meta["rows"]:
            raise ValueError(f"Row count mismatch: {name}")
        bundle[table] = (raw, count)
    return bundle


def load(bundle, dsn, quality_sql):
    """All ten tables commit together; any error rolls back the import."""
    import psycopg
    from psycopg import sql

    with psycopg.connect(dsn) as conn:
        with conn.cursor() as cur:
            cur.execute("SET LOCAL search_path TO public, pg_catalog")
            cur.execute("SET LOCAL TIME ZONE 'UTC'")
            cur.execute("SET LOCAL lock_timeout = '10s'")
            for table in TABLES:
                cur.execute(sql.SQL("LOCK TABLE public.{} IN SHARE ROW EXCLUSIVE MODE")
                            .format(sql.Identifier(table)))
            for table in TABLES:
                target = sql.Identifier("public", table)
                cur.execute(sql.SQL("SELECT EXISTS (SELECT 1 FROM {})").format(target))
                if cur.fetchone()[0]:
                    raise ValueError(f"Target must be empty: {table}")
                columns = sql.SQL(", ").join(map(sql.Identifier, FIELDS[table]))
                statement = sql.SQL("COPY {} ({}) FROM STDIN WITH (FORMAT CSV, HEADER TRUE)").format(target, columns)
                raw, expected = bundle[table]
                with cur.copy(statement) as copy:
                    for offset in range(0, len(raw), 65536):
                        copy.write(raw[offset:offset + 65536])
                cur.execute(sql.SQL("SELECT COUNT(*) FROM {}").format(target))
                if cur.fetchone()[0] != expected:
                    raise ValueError(f"Database count mismatch: {table}")
            cur.execute(quality_sql)
            violations = cur.fetchmany(20)
            if violations:
                raise ValueError(f"Quality gate failed (first 20): {violations}")
            cur.execute("""SELECT COUNT(*) FROM public.payments p
                JOIN public.orders o USING(order_id)
                WHERE p.status='captured' AND o.status<>'completed'""")
            if cur.fetchone()[0]:
                raise ValueError("Captured payment for non-completed order")
    return {table: count for table, (_, count) in bundle.items()}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--input", type=Path, default=Path("data/generated"))
    parser.add_argument("--verify-only", action="store_true")
    args = parser.parse_args()
    bundle = verify_bundle(args.input)
    if args.verify_only:
        print(json.dumps({"status": "bundle_verified", "rows": {t: n for t, (_, n) in bundle.items()}}))
        return
    gate = Path(__file__).resolve().parents[1] / "database/tests/002_quality_gate.sql"
    counts = load(bundle, os.environ.get("AXIOM_DSN", ""), gate.read_text(encoding="utf-8"))
    print(json.dumps({"status": "committed", "rows": counts}))


if __name__ == "__main__":
    main()
