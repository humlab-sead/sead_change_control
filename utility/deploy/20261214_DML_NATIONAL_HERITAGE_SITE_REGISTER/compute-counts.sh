#!/usr/bin/env bash

set -euo pipefail

file="${1:?Usage: $0 <csv-file> [encoding]}"
encoding="${2:-latin-1}"

python3 - "$file" "$encoding" <<'PY'
import csv
import sys

filename, encoding = sys.argv[1:3]

excluded = {
    "fid",
    "uuid",
    "lamningsnummer",
    "raa_nummer",
    "url",
}

csv.field_size_limit(sys.maxsize)

with open(filename, encoding=encoding, newline="") as f:
    reader = csv.DictReader(f)

    columns = [c for c in reader.fieldnames if c not in excluded]
    unique = {c: set() for c in columns}
    empty = dict.fromkeys(columns, 0)
    total = 0

    for row in reader:
        total += 1
        for c in columns:
            value = (row[c] or "").strip()
            if value:
                unique[c].add(value)
            else:
                empty[c] += 1

    print(f"Total rows: {total:,}\n")
    print(f"{'Column':<40} {'Unique':>12} {'Empty':>12}")
    print("-" * 66)

    for c in sorted(columns, key=lambda c: len(unique[c])):
        print(f"{c:<40} {len(unique[c]):>12,} {empty[c]:>12,}")
PY
