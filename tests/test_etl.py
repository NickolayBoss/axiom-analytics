"""Offline ETL contract tests; no database or psycopg required."""
import csv
import hashlib
import json
from pathlib import Path
import tempfile
import unittest

from src.etl import TABLES, verify_bundle
from src.generator import FIELDS


class BundleTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        self.manifest = {"validation": {"status": "passed"}, "files": {}}
        for table in TABLES:
            name = table + ".csv"
            with (self.root / name).open("w", newline="", encoding="utf-8") as handle:
                writer = csv.writer(handle)
                writer.writerow(FIELDS[table])
                writer.writerow(["1"] * len(FIELDS[table]))
            self.refresh(name)
        self.save()

    def refresh(self, name):
        self.manifest["files"][name] = {
            "rows": 1,
            "sha256": hashlib.sha256((self.root / name).read_bytes()).hexdigest(),
        }

    def save(self):
        (self.root / "manifest.json").write_text(json.dumps(self.manifest), encoding="utf-8")

    def test_valid_bundle(self):
        bundle = verify_bundle(self.root)
        self.assertEqual(tuple(bundle), TABLES)
        self.assertTrue(all(count == 1 for _, count in bundle.values()))

    def test_checksum(self):
        (self.root / "orders.csv").write_bytes(b"corrupted")
        with self.assertRaisesRegex(ValueError, "Checksum"):
            verify_bundle(self.root)

    def test_header(self):
        name = "orders.csv"
        (self.root / name).write_text("wrong\n1\n", encoding="utf-8")
        self.refresh(name)
        self.save()
        with self.assertRaisesRegex(ValueError, "Header"):
            verify_bundle(self.root)

    def test_width(self):
        name = "orders.csv"
        (self.root / name).write_text(",".join(FIELDS["orders"]) + "\n1\n", encoding="utf-8")
        self.refresh(name)
        self.save()
        with self.assertRaisesRegex(ValueError, "Row width"):
            verify_bundle(self.root)

    def test_count(self):
        self.manifest["files"]["orders.csv"]["rows"] = 2
        self.save()
        with self.assertRaisesRegex(ValueError, "Row count"):
            verify_bundle(self.root)

    def test_missing_manifest_entry(self):
        del self.manifest["files"]["orders.csv"]
        self.save()
        with self.assertRaisesRegex(ValueError, "file set"):
            verify_bundle(self.root)

    def test_failed_validation(self):
        self.manifest["validation"]["status"] = "failed"
        self.save()
        with self.assertRaisesRegex(ValueError, "validation"):
            verify_bundle(self.root)


if __name__ == "__main__":
    unittest.main()
