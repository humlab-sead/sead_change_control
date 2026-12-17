#!/usr/bin/env python3
"""Finds deploy files that insert into tracked tables without fixed IDs.

Usage: find_unfixed_inserts.py --manifest FILE

Reads every `*/deploy/**/*.{sql,sql.gz,sh,py,psql}` file under the repository root and ignores SQL comments.
Reports:

  (a) an `insert into` or `copy` on a manifest table whose column list does not contain the primary key column.
      A statement with no column list is a full-row copy and passes.
  (b) a line with `nextval`, `row_number(` or `max(<name>_id)` in a file that inserts into a manifest table.

Exits 1 if anything is reported, 0 if not. Only reads files.
"""

from __future__ import annotations

import argparse
import gzip
import re
import subprocess
import sys
from pathlib import Path

SUFFIXES = (".sql", ".sql.gz", ".sh", ".py", ".psql")

# insert into [public.]table [(columns)]   and   [\]copy table [(columns)] from
STATEMENT = re.compile(
    r"""(?P<kind>insert\s+into|\\?copy)\s+
        (?:"?public"?\s*\.\s*)?"?(?P<table>[A-Za-z_][A-Za-z0-9_]*)"?
        (?P<rest>\s*\()?""",
    re.IGNORECASE | re.VERBOSE,
)
ID_COMPUTATION = re.compile(r"\bnextval\b|\brow_number\s*\(|\bmax\s*\(\s*\w*_id\s*\)", re.IGNORECASE)


def read_manifest(path: Path) -> dict[str, str]:
    """Returns a map from table name to primary key column. Lines starting with # are skipped."""
    tables: dict[str, str] = {}
    for line in path.read_text(encoding="utf-8").splitlines():
        if not line.strip() or line.startswith("#"):
            continue
        fields = line.split("\t")
        tables[fields[0].strip().lower()] = fields[1].strip().lower()
    return tables


def blank_comments(text: str, suffix: str) -> str:
    """Replaces SQL comments with spaces. Line breaks stay, so line numbers do not change."""

    def blank(match: re.Match[str]) -> str:
        return re.sub(r"[^\n]", " ", match.group(0))

    text = re.sub(r"/\*.*?\*/", blank, text, flags=re.DOTALL)
    text = re.sub(r"--[^\n]*", blank, text)
    if suffix in (".sh", ".py"):
        text = re.sub(r"(?m)^[ \t]*#[^\n]*", blank, text)
    return text


def column_list(text: str, open_paren: int) -> list[str]:
    """Returns the column names in the parentheses that open at `open_paren`."""
    depth = 0
    for position in range(open_paren, len(text)):
        if text[position] == "(":
            depth += 1
        elif text[position] == ")":
            depth -= 1
            if depth == 0:
                inner = text[open_paren + 1 : position]
                return [name.strip().strip('"').lower() for name in inner.split(",")]
    return []


def read_file(path: Path) -> str:
    if path.name.endswith(".gz"):
        with gzip.open(path, "rt", encoding="utf-8", errors="replace") as handle:
            return handle.read()
    return path.read_text(encoding="utf-8", errors="replace")


def scan_file(path: Path, root: Path, tables: dict[str, str]) -> list[str]:
    """Returns the findings for one file. Paths in the findings are relative to `root`."""
    shown = path.relative_to(root)
    suffix = ".sql" if path.name.endswith(".sql.gz") else path.suffix
    text = blank_comments(read_file(path), suffix)
    line_starts = [0] + [match.end() for match in re.finditer(r"\n", text)]

    def line_of(offset: int) -> int:
        low, high = 0, len(line_starts)
        while high - low > 1:
            middle = (low + high) // 2
            if line_starts[middle] <= offset:
                low = middle
            else:
                high = middle
        return low + 1

    findings: list[str] = []
    inserts_into_manifest = False
    for match in STATEMENT.finditer(text):
        table = match.group("table").lower()
        if table not in tables:
            continue
        inserts_into_manifest = True
        if match.group("rest") is None:
            continue
        columns = column_list(text, match.end() - 1)
        if tables[table] not in columns:
            kind = "copy" if "copy" in match.group("kind").lower() else "insert"
            findings.append(f"{shown}:{line_of(match.start())}: (a) {kind} into {table} without {tables[table]}")

    if inserts_into_manifest:
        for number, line in enumerate(text.splitlines(), start=1):
            hit = ID_COMPUTATION.search(line)
            if hit:
                findings.append(f"{shown}:{number}: (b) {hit.group(0).strip()} in a file that inserts into a manifest table")
    return findings


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("--manifest", required=True, type=Path, help="tracked_tables_manifest.tsv")
    arguments = parser.parse_args()

    root = Path(subprocess.check_output(["git", "-C", str(Path(__file__).resolve().parent), "rev-parse", "--show-toplevel"], text=True).strip())
    tables = read_manifest(arguments.manifest)

    findings: list[str] = []
    files = sorted(path for path in root.glob("*/deploy/**/*") if path.is_file() and path.name.endswith(SUFFIXES))
    for path in files:
        findings.extend(scan_file(path, root, tables))

    for finding in findings:
        print(finding)
    files_with_findings = {finding.split(":", 1)[0] for finding in findings}
    print(f"{len(findings)} finding(s) in {len(files_with_findings)} file(s); {len(files)} files and {len(tables)} tables checked")
    return 1 if findings else 0


if __name__ == "__main__":
    sys.exit(main())
