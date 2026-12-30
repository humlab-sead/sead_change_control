"""The command `sims-allocate`. It reads the arguments and the rows, and calls `allocate`. All rules are in the package."""

import argparse
import csv
import sys

from sims_allocate.allocation import allocate
from sims_allocate.keys import AllocationError, Row

DESCRIPTION = """\
Get the IDs and UUIDs of the tracked rows in a change request, and keep them in deploy/<change>/sims_<entity type>.csv.
Rows that are in these files keep their values. Other rows are looked up in SEAD, and SIMS gives new IDs to the rest.
See "Tracked Tables" in docs/CHANGE-LIFECYCLE.md, and docs/ACCESS.md for the settings."""

EPILOG = """\
Exit codes: 0 every row has its ID and UUID, 1 at least one row does not (the error says why), 2 wrong arguments."""


def main(argv: list[str] | None = None) -> int:
    """Runs the command and returns its exit code. Exits with code 2 when the arguments are wrong."""
    parser = argparse.ArgumentParser(
        prog="sims-allocate",
        description=DESCRIPTION,
        epilog=EPILOG,
        formatter_class=argparse.RawDescriptionHelpFormatter,
        allow_abbrev=False,
    )
    parser.add_argument("change", metavar="<project>:<change>", help="change request that needs the rows")
    parser.add_argument("rows", metavar="<rows.csv>", help="file with a column entity_type and the key columns of the types in it")
    parser.add_argument("--yes", action="store_true", help="let SIMS issue new IDs; without it, the rows that need one are listed")
    parser.add_argument("--rehearsal", metavar="<folder>", help="use this copy of the repository, and a rehearsal copy of SIMS")
    arguments = parser.parse_args(argv)

    try:
        try:
            rows = _read_rows(arguments.rows)
        except OSError as error:
            parser.error(f"cannot read {arguments.rows}: {error.strerror}")
        ids = allocate(arguments.change, rows, approve=arguments.yes, rehearsal=arguments.rehearsal)
    except AllocationError as error:
        print(error, file=sys.stderr)
        return 1
    output = csv.writer(sys.stdout, delimiter="\t", lineterminator="\n")
    for (entity_type, *values), identity in ids.items():
        output.writerow([identity.status, identity.id, identity.uuid, entity_type, *values])
    return 0


def _read_rows(file_name: str) -> list[Row]:
    """Reads the requested rows. An empty cell means that the row has no value for that column."""
    try:
        with open(file_name, encoding="utf-8-sig", newline="") as file:
            lines = csv.DictReader(file)
            if "entity_type" not in (lines.fieldnames or []):
                raise AllocationError(f"{file_name} has no column entity_type")
            rows = []
            for line in lines:
                if None in line:
                    raise AllocationError(f"{file_name}, line {lines.line_num}: more values than columns")
                entity_type = line.pop("entity_type") or ""
                rows.append(Row(entity_type, **{column: value for column, value in line.items() if value}))
            return rows
    except (UnicodeDecodeError, csv.Error) as error:
        raise AllocationError(f"{file_name} is not a CSV file in UTF-8: {error}") from error
