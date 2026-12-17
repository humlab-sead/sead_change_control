#!/usr/bin/env python3
"""Finds deploy files that give a tracked table's ID column a default.

Usage: find_default_id_declarations.py --manifest FILE

Reads every `*/deploy/**/*.sql` file under the repository root, except files in an `archive` folder, and
ignores SQL comments. Reports:

  (a) a `create table [if not exists] [public.]<manifest table>` whose primary key column line has `serial`,
      `bigserial`, `default` or `generated`.
  (b) a call of `set_as_serial(` for a manifest table.
  (c) an `alter table <manifest table>` that sets a default or adds a generated column value.

Exits 1 if anything is reported, 0 if not. Only reads files.
"""

from __future__ import annotations

import argparse
import re
import subprocess
import sys
from pathlib import Path

CREATE_TABLE = re.compile(
    r"""create\s+table\s+(?:if\s+not\s+exists\s+)?(?:"?public"?\s*\.\s*)?"?(?P<table>[A-Za-z_][A-Za-z0-9_]*)"?\s*\(""",
    re.IGNORECASE | re.VERBOSE,
)
SET_AS_SERIAL = re.compile(r"""set_as_serial\s*\(\s*'(?:public\.)?(?P<table>[A-Za-z_][A-Za-z0-9_]*)'""", re.IGNORECASE)
ALTER_TABLE = re.compile(
    r"""alter\s+table\s+(?:only\s+)?(?:"?public"?\s*\.\s*)?"?(?P<table>[A-Za-z_][A-Za-z0-9_]*)"?
        (?P<body>[^;]*?)(?P<action>set\s+default|add\s+generated|set\s+generated)""",
    re.IGNORECASE | re.DOTALL | re.VERBOSE,
)
DEFAULT_WORDS = re.compile(r"serial|default|generated", re.IGNORECASE)


def read_manifest(path: Path) -> dict[str, str]:
    """Returns a map from table name to primary key column. Lines starting with # are skipped."""
    tables: dict[str, str] = {}
    for line in path.read_text(encoding="utf-8").splitlines():
        if not line.strip() or line.startswith("#"):
            continue
        fields = line.split("\t")
        tables[fields[0].strip().lower()] = fields[1].strip().lower()
    return tables


def blank_comments(text: str) -> str:
    """Replaces SQL comments with spaces. Line breaks stay, so line numbers do not change."""

    def blank(match: re.Match[str]) -> str:
        return re.sub(r"[^\n]", " ", match.group(0))

    text = re.sub(r"/\*.*?\*/", blank, text, flags=re.DOTALL)
    return re.sub(r"--[^\n]*", blank, text)


def closing_parenthesis(text: str, open_paren: int) -> int:
    """Returns the position of the parenthesis that closes the one at `open_paren`, or the end of the text."""
    depth = 0
    for position in range(open_paren, len(text)):
        if text[position] == "(":
            depth += 1
        elif text[position] == ")":
            depth -= 1
            if depth == 0:
                return position
    return len(text)


def scan_file(path: Path, root: Path, tables: dict[str, str]) -> list[str]:
    """Returns the findings for one file. Paths in the findings are relative to `root`."""
    shown = path.relative_to(root)
    text = blank_comments(path.read_text(encoding="utf-8", errors="replace"))

    def line_of(offset: int) -> int:
        return text.count("\n", 0, offset) + 1

    findings: list[str] = []

    for match in CREATE_TABLE.finditer(text):
        table = match.group("table").lower()
        if table not in tables:
            continue
        open_paren = match.end() - 1
        body = text[open_paren + 1 : closing_parenthesis(text, open_paren)]
        first_line = line_of(open_paren)
        for offset, line in enumerate(body.split("\n")):
            if re.match(rf'\s*"?{re.escape(tables[table])}"?\s', line) and DEFAULT_WORDS.search(line):
                findings.append(f"{shown}:{first_line + offset}: (a) {table}.{tables[table]}: {line.strip()}")

    for match in SET_AS_SERIAL.finditer(text):
        if match.group("table").lower() in tables:
            findings.append(f"{shown}:{line_of(match.start())}: (b) set_as_serial on {match.group('table').lower()}")

    for match in ALTER_TABLE.finditer(text):
        if match.group("table").lower() in tables:
            action = " ".join(match.group("action").lower().split())
            findings.append(f"{shown}:{line_of(match.start())}: (c) alter table {match.group('table').lower()} {action}")

    return findings


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("--manifest", required=True, type=Path, help="tracked_tables_manifest.tsv")
    arguments = parser.parse_args()

    root = Path(subprocess.check_output(["git", "-C", str(Path(__file__).resolve().parent), "rev-parse", "--show-toplevel"], text=True).strip())
    tables = read_manifest(arguments.manifest)

    files = sorted(
        path for path in root.glob("*/deploy/**/*.sql") if path.is_file() and "archive" not in path.relative_to(root).parts
    )
    findings: list[str] = []
    for path in files:
        findings.extend(scan_file(path, root, tables))

    for finding in findings:
        print(finding)
    files_with_findings = {finding.split(":", 1)[0] for finding in findings}
    print(f"{len(findings)} finding(s) in {len(files_with_findings)} file(s); {len(files)} files and {len(tables)} tables checked")
    return 1 if findings else 0


if __name__ == "__main__":
    sys.exit(main())
