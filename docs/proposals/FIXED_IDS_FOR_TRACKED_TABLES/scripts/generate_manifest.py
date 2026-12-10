"""Writes the manifest of tracked SEAD tables from a Shape Shifter checkout.

Reads the SEAD standard target model and the schema reference (`docs/sead/columns.csv`)
from the given Shape Shifter checkout. Keeps entities whose effective `identity_tracking`
is `tracked` or `reconciled`. Writes one tab-separated row per table with its primary key
column and the columns to leave out of the compare export.

Entities with no table in `columns.csv` are dropped and printed on stderr.
Fails when an entity's `public_id` is not the table's only primary key column, or when the
model or `columns.csv` has uncommitted changes in the checkout.

Run with the Shape Shifter virtual environment, for example:

    /data/roger/source/sead_shape_shifter/.venv/bin/python generate_manifest.py \
        --shape-shifter /data/roger/source/sead_shape_shifter --output ../data/tracked_tables_manifest.tsv
"""

import argparse
import csv
import subprocess
import sys
from pathlib import Path

MODEL_PATH = "resources/target_models/sead_standard_model.yml"
COLUMNS_PATH = "docs/sead/columns.csv"
KEPT_TRACKING = ("tracked", "reconciled")


def git_output(checkout: Path, *args: str) -> str:
    """Returns the stripped stdout of a git command run in the checkout."""
    return subprocess.run(["git", "-C", str(checkout), *args], check=True, capture_output=True, text=True).stdout.strip()


def read_columns(columns_file: Path) -> dict[str, list[dict[str, str]]]:
    """Returns the `public` schema rows of columns.csv grouped by table name, in ordinal order."""
    tables: dict[str, list[dict[str, str]]] = {}
    with columns_file.open(newline="", encoding="utf-8") as handle:
        for row in csv.DictReader(handle):
            if row["table_schema"] == "public":
                tables.setdefault(row["table_name"], []).append(row)
    for rows in tables.values():
        rows.sort(key=lambda row: int(row["ordinal_position"]))
    return tables


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--shape-shifter", required=True, type=Path, help="Path to a Shape Shifter checkout")
    parser.add_argument("--output", required=True, type=Path, help="Manifest file to write")
    args = parser.parse_args()

    checkout: Path = args.shape_shifter.resolve()
    dirty = git_output(checkout, "status", "--porcelain", "--", MODEL_PATH, COLUMNS_PATH)
    if dirty:
        print(f"error: uncommitted changes in the Shape Shifter checkout:\n{dirty}", file=sys.stderr)
        return 1
    commit = git_output(checkout, "rev-parse", "HEAD")

    sys.path.insert(0, str(checkout))
    import yaml  # pylint: disable=import-outside-toplevel

    from src.target_model.effective_identity import resolve_effective_identity  # pylint: disable=import-outside-toplevel
    from src.target_model.models import TargetModel  # pylint: disable=import-outside-toplevel

    with (checkout / MODEL_PATH).open(encoding="utf-8") as handle:
        model = TargetModel.model_validate(yaml.safe_load(handle))
    tables = read_columns(checkout / COLUMNS_PATH)

    rows: list[tuple[str, str, str]] = []
    dropped: list[str] = []
    errors: list[str] = []
    for name, spec in model.entities.items():
        if resolve_effective_identity(spec).identity_tracking not in KEPT_TRACKING:
            continue
        table = spec.target_table or name
        if table not in tables:
            dropped.append(name)
            continue
        pk_columns = [row["column_name"] for row in tables[table] if row["is_pk"] == "YES"]
        if pk_columns != [spec.public_id]:
            errors.append(f"{name}: public_id {spec.public_id!r} is not the only primary key of {table} (found {pk_columns})")
            continue
        excluded = [row["column_name"] for row in tables[table] if row["data_type"] == "uuid"]
        excluded.append("date_updated")
        rows.append((table, spec.public_id, ",".join(excluded)))

    if errors:
        print("error: primary key mismatch:\n" + "\n".join(errors), file=sys.stderr)
        return 1

    rows.sort()
    with args.output.open("w", encoding="utf-8", newline="") as handle:
        handle.write(f"# shape_shifter_commit={commit}\n")
        handle.write("# table_name\tpk_column\texcluded_columns\n")
        for row in rows:
            handle.write("\t".join(row) + "\n")

    print(f"wrote {len(rows)} tables to {args.output}", file=sys.stderr)
    print(f"dropped (no table in {COLUMNS_PATH}): {', '.join(sorted(dropped)) or 'none'}", file=sys.stderr)
    return 0


if __name__ == "__main__":
    sys.exit(main())
