#!/usr/bin/env python3
"""Checks the Bugs trace ledger before a full Bugs import.

Compares the `TSite` rows in `bugs_import.bugs_trace` with the approved site IDs
in site_id_map.tsv. Reads the database only; it never writes.

Exit status:
    0  the ledger has the approved site links
    1  the ledger is not approved; do not start the import
    2  the check could not be performed (database or crosswalk unreadable)

The importer does not run this check itself. It is a step in the import
procedure, see docs/OPERATIONS.md.
"""

import argparse
import csv
import io
import os
import subprocess
import sys
from decimal import Decimal
from pathlib import Path
from typing import NamedTuple, Optional

MAP_PATH = Path(__file__).resolve().parents[1] / "docs/proposals/done/REALIGN_BUGS_SITE_IDS/data/site_id_map.tsv"
APPROVED_SITE_COUNT = 1410
SITE_TABLE = "tbl_sites"
MAX_KEYS_SHOWN = 10

NO_SITE_LINKS = "the ledger has no TSite links to tbl_sites"
MISSING_LINK = "approved keys without a tbl_sites link"
CONFLICTING_ID = "approved keys linked to another site ID"
SITE_ROW_NOT_FIRST = "approved keys whose first TSite row by change_date is not only the tbl_sites link"

LEDGER_QUERY = """
select bugs_identifier, sead_table, sead_reference_id, extract(epoch from change_date) as changed
from bugs_import.bugs_trace
where bugs_table = 'TSite'
"""


class CheckError(Exception):
    """The check could not be performed."""


class LedgerRow(NamedTuple):
    identifier: str
    sead_table: str
    site_id: int
    changed: Optional[Decimal]  # seconds since 1970; None when change_date is empty


def read_approved_mapping(path: Path) -> dict[str, int]:
    """Reads the crosswalk keys that have a target site ID."""
    try:
        with open(path, encoding="utf-8", newline="") as handle:
            mapping = {row["bugs_identifier"]: int(row["new_id"]) for row in csv.DictReader(handle, delimiter="\t") if row["new_id"]}
    except (OSError, KeyError, ValueError) as error:
        raise CheckError(f"could not read the crosswalk {path}: {error}") from error

    if len(mapping) != APPROVED_SITE_COUNT:
        raise CheckError(f"the crosswalk {path} has {len(mapping)} approved keys, expected {APPROVED_SITE_COUNT}")
    return mapping


def read_ledger_rows(args: argparse.Namespace) -> list[LedgerRow]:
    """Reads the TSite ledger rows with psql in a read-only session."""
    command = ["psql", "-X", "-w", "--csv", "--set", "ON_ERROR_STOP=1", "--dbname", args.dbname, "--command", LEDGER_QUERY]
    for option, value in (("--host", args.host), ("--port", args.port), ("--username", args.username)):
        if value:
            command += [option, value]

    environment = dict(os.environ)
    environment["PGOPTIONS"] = f"{environment.get('PGOPTIONS', '')} -c default_transaction_read_only=on".strip()

    try:
        result = subprocess.run(command, env=environment, capture_output=True, text=True, check=False)
    except OSError as error:
        raise CheckError(f"could not run psql: {error}") from error
    if result.returncode != 0:
        raise CheckError(f"could not read the ledger: {result.stderr.strip()}")

    return [
        LedgerRow(
            row["bugs_identifier"],
            row["sead_table"],
            int(row["sead_reference_id"]),
            Decimal(row["changed"]) if row["changed"] else None,
        )
        for row in csv.DictReader(io.StringIO(result.stdout))
    ]


def find_failures(approved: dict[str, int], rows: list[LedgerRow]) -> dict[str, list[str]]:
    """Returns the affected keys for each type of failure; empty when the ledger is approved."""
    if not any(row.sead_table == SITE_TABLE for row in rows):
        return {NO_SITE_LINKS: []}

    rows_by_key: dict[str, list[LedgerRow]] = {}
    for row in rows:
        rows_by_key.setdefault(row.identifier, []).append(row)

    failures: dict[str, list[str]] = {}
    for key, site_id in sorted(approved.items()):
        key_rows = rows_by_key.get(key, [])
        links = [row for row in key_rows if row.sead_table == SITE_TABLE]
        if not links:
            failures.setdefault(MISSING_LINK, []).append(key)
            continue
        if any(row.site_id != site_id for row in links):
            failures.setdefault(CONFLICTING_ID, []).append(key)

        # The importer uses the first row by change_date, whatever table it points to
        # (sead_bugs_import#67). PostgreSQL sorts empty dates last.
        dates = [row.changed for row in key_rows if row.changed is not None]
        first_date = min(dates) if dates else None
        if any(row.sead_table != SITE_TABLE for row in key_rows if row.changed == first_date):
            failures.setdefault(SITE_ROW_NOT_FIRST, []).append(key)
    return failures


def parse_arguments(argv: Optional[list[str]]) -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="Check the Bugs trace ledger before a full Bugs import (read-only).")
    parser.add_argument("--dbname", required=True, help="import database to check")
    parser.add_argument("--host", help="database host (default: psql's default)")
    parser.add_argument("--port", help="database port (default: psql's default)")
    parser.add_argument("--username", help="database user; the password comes from ~/.pgpass")
    return parser.parse_args(argv)


def main(argv: Optional[list[str]] = None, map_path: Path = MAP_PATH, read_ledger=read_ledger_rows) -> int:
    args = parse_arguments(argv)
    try:
        approved = read_approved_mapping(map_path)
        failures = find_failures(approved, read_ledger(args))
    except CheckError as error:
        print(f"CANNOT CHECK: {error}", file=sys.stderr)
        return 2

    if not failures:
        print(f"OK: {args.dbname} has the {len(approved)} approved site links.")
        return 0

    print(f"NOT APPROVED: do not start a Bugs import on {args.dbname}.", file=sys.stderr)
    for failure, keys in failures.items():
        if not keys:
            print(f"- {failure}", file=sys.stderr)
            continue
        shown = ", ".join(keys[:MAX_KEYS_SHOWN]) + (", ..." if len(keys) > MAX_KEYS_SHOWN else "")
        print(f"- {failure}: {len(keys)} ({shown})", file=sys.stderr)
    return 1


if __name__ == "__main__":
    sys.exit(main())
