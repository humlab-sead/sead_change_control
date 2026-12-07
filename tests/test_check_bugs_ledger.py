"""Tests for bin/check_bugs_ledger.py. No database is needed."""

import contextlib
import importlib.util
import io
import tempfile
import unittest
from decimal import Decimal
from pathlib import Path

SCRIPT = Path(__file__).resolve().parents[1] / "bin" / "check_bugs_ledger.py"
spec = importlib.util.spec_from_file_location("check_bugs_ledger", SCRIPT)
guard = importlib.util.module_from_spec(spec)
spec.loader.exec_module(guard)


def link(key, site_id, changed=1):
    return guard.LedgerRow(key, "tbl_sites", site_id, Decimal(changed))


def location(key, changed=2):
    return guard.LedgerRow(key, "tbl_site_locations", 99, Decimal(changed))


def approved_mapping(count=guard.APPROVED_SITE_COUNT):
    return {f"SITE{number:06d}": number for number in range(1, count + 1)}


def approved_ledger(mapping):
    rows = []
    for key, site_id in mapping.items():
        rows += [link(key, site_id), location(key)]
    return rows


class CheckBugsLedgerTest(unittest.TestCase):
    def run_guard(self, rows, mapping=None, map_count=guard.APPROVED_SITE_COUNT):
        """Runs main() with a generated crosswalk file and the given ledger rows."""
        mapping = approved_mapping(map_count) if mapping is None else mapping
        with tempfile.TemporaryDirectory() as folder:
            map_path = Path(folder) / "site_id_map.tsv"
            lines = ["bugs_identifier\tid_2019\tid_2020\tid_2023\tnew_id\tprovenance"]
            lines += [f"{key}\t{value}\t\t{value}\t{value}\t2019" for key, value in mapping.items()]
            lines.append("SITE999999\t5000\t\t\t\t2019-only")
            map_path.write_text("\n".join(lines) + "\n", encoding="utf-8")
            out, err = io.StringIO(), io.StringIO()
            with contextlib.redirect_stdout(out), contextlib.redirect_stderr(err):
                status = guard.main(["--dbname", "unused"], map_path=map_path, read_ledger=lambda args: rows)
        return status, out.getvalue() + err.getvalue()

    def assert_failure(self, rows, failure_type):
        status, output = self.run_guard(rows)
        self.assertEqual(status, 1, output)
        self.assertIn(failure_type, output)

    def test_approved_ledger_passes(self):
        status, output = self.run_guard(approved_ledger(approved_mapping()))
        self.assertEqual(status, 0, output)

    def test_new_key_outside_the_crosswalk_passes(self):
        rows = approved_ledger(approved_mapping()) + [link("SITE500000", 7000), location("SITE500000", 0)]
        status, output = self.run_guard(rows)
        self.assertEqual(status, 0, output)

    def test_empty_ledger_fails(self):
        self.assert_failure([], guard.NO_SITE_LINKS)

    def test_missing_link_fails(self):
        mapping = approved_mapping()
        rows = [row for row in approved_ledger(mapping) if not (row.identifier == "SITE000001" and row.sead_table == "tbl_sites")]
        self.assert_failure(rows, guard.MISSING_LINK)

    def test_conflicting_id_fails(self):
        mapping = approved_mapping()
        mapping["SITE000001"] = 8000
        self.assert_failure(approved_ledger(mapping), guard.CONFLICTING_ID)

    def test_second_conflicting_link_fails(self):
        rows = approved_ledger(approved_mapping()) + [link("SITE000001", 8000, 3)]
        self.assert_failure(rows, guard.CONFLICTING_ID)

    def test_earlier_location_row_fails(self):
        rows = approved_ledger(approved_mapping()) + [location("SITE000001", 0)]
        self.assert_failure(rows, guard.SITE_ROW_NOT_FIRST)

    def test_tie_with_location_row_fails(self):
        rows = approved_ledger(approved_mapping()) + [location("SITE000001", 1)]
        self.assert_failure(rows, guard.SITE_ROW_NOT_FIRST)

    def test_site_row_without_date_sorts_last_and_fails(self):
        rows = approved_ledger(approved_mapping())
        rows[0] = guard.LedgerRow("SITE000001", "tbl_sites", 1, None)
        self.assert_failure(rows, guard.SITE_ROW_NOT_FIRST)

    def test_crosswalk_with_wrong_row_count_cannot_be_checked(self):
        status, output = self.run_guard([], map_count=3)
        self.assertEqual(status, 2, output)
        self.assertIn("expected 1410", output)

    def test_unreadable_database_cannot_be_checked(self):
        def fail(args):
            raise guard.CheckError("could not read the ledger")

        with contextlib.redirect_stderr(io.StringIO()) as err:
            status = guard.main(["--dbname", "unused"], read_ledger=fail)
        self.assertEqual(status, 2)
        self.assertIn("could not read the ledger", err.getvalue())


if __name__ == "__main__":
    unittest.main()
