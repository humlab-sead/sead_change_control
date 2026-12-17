#!/usr/bin/env python3
"""Shifts the primary keys in the first column of a tab-separated file,
   and foreign keys that point to them. Overwrites the files."""

import argparse
import os
import sys
from collections.abc import Container

# pylint: disable=invalid-name, line-too-long

EMPTY_VALUES: set[str] = {"", r"\n", "none", "null", "nan", "na", "n/a"}  # compared in lower case


def file_column(value: str) -> tuple[str, int]:
    """Splits "filename:n" into the filename and the column number n (first column is 1)."""
    filename, _, column = value.rpartition(":")
    if not filename or not column.isdigit() or int(column) < 2:
        raise argparse.ArgumentTypeError(f"expected filename:n with n greater than 1, got '{value}'")
    return filename, int(column)


def parse_args() -> argparse.Namespace:
    """Reads the filenames and the start key from the command line."""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("pk_file", help="tab-separated file with integer primary keys in the first column")
    parser.add_argument("-s", "--start", type=int, default=1, help="new value of the lowest primary key (default: 1)")
    parser.add_argument(
        "-f",
        "--fk",
        type=file_column,
        action="extend",
        nargs="+",
        default=[],
        metavar="filename:n",
        help="foreign key column n (greater than 1) in filename, shifted by the same amount; accepts several, each a different file",
    )
    args = parser.parse_args()
    paths = [os.path.realpath(name) for name in [args.pk_file] + [name for name, _ in args.fk]]
    if len(paths) != len(set(paths)):
        parser.error("the primary key file and all --fk files must be different")
    return args


def read_primary_keys(filename: str) -> dict[int, str]:
    """Returns the rest of each line, indexed by its primary key, in file order.

    Exits with an error if the file is empty, or a key is not an integer or appears twice.
    """
    rows: dict[int, str] = {}
    with open(filename) as f:
        for number, line in enumerate(f, start=1):
            value, tab, rest = line.partition("\t")
            try:
                key = int(value)
            except ValueError:
                sys.exit(f"{filename}, line {number}: primary key is not an integer: '{value.strip()}'")
            if key in rows:
                sys.exit(f"{filename}, line {number}: duplicate primary key {key}")
            rows[key] = tab + rest
    if not rows:
        sys.exit(f"{filename}: file is empty")
    return rows


def shift_primary_keys(rows: dict[int, str], offset: int) -> list[str]:
    """Returns the lines with offset subtracted from each primary key."""
    return [f"{key - offset}{rest}" for key, rest in rows.items()]


def shift_foreign_keys(filename: str, column: int, primary_keys: Container[int], offset: int) -> list[str]:
    """Returns the file's lines with offset subtracted from the foreign key column. Empty values are kept.

    Exits with an error if a line lacks the column, or a value is not an integer or matches no primary key.
    """
    lines: list[str] = []
    with open(filename) as f:
        for number, line in enumerate(f, start=1):
            values = line.rstrip("\n").split("\t")
            if column > len(values):
                sys.exit(f"{filename}, line {number}: column {column} does not exist")
            value = values[column - 1]
            if value.strip().lower() not in EMPTY_VALUES:
                try:
                    key = int(value)
                except ValueError:
                    sys.exit(f"{filename}, line {number}: foreign key is not an integer: '{value}'")
                if key not in primary_keys:
                    sys.exit(f"{filename}, line {number}: foreign key {key} matches no primary key")
                values[column - 1] = str(key - offset)
            lines.append("\t".join(values) + "\n")
    return lines


def write_lines(filename: str, lines: list[str]) -> None:
    """Writes the lines to the file, replacing its content."""
    with open(filename, "w") as f:
        f.writelines(lines)


def main() -> None:
    args = parse_args()
    rows = read_primary_keys(args.pk_file)
    offset = min(rows) - args.start

    # Check and shift all files before writing any, so a bad value leaves all of them unchanged.
    fk_files = [(filename, shift_foreign_keys(filename, column, rows, offset)) for filename, column in args.fk]

    write_lines(args.pk_file, shift_primary_keys(rows, offset))
    for filename, lines in fk_files:
        write_lines(filename, lines)


if __name__ == "__main__":
    main()
