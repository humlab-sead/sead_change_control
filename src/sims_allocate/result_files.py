"""Reads and writes the result files of a change request: one CSV file for each entity type, in `deploy/<change>/`.

The deploy script loads these files, so they are the only source of the IDs and UUIDs in the change request.
Existing lines are never changed. New rows are added at the end.
"""

import csv
import io
import os
import uuid
from collections.abc import Iterable, Mapping
from pathlib import Path

from sims_allocate.keys import AllocationError, Identity, Key, Row, key_columns, make_key

STATUSES = ("insert", "existing")


def read(folder: Path, entity_types: Iterable[str]) -> dict[Key, Identity]:
    """Returns the rows in the result files of these entity types. A file that does not exist has no rows."""
    identities: dict[Key, Identity] = {}
    for entity_type in entity_types:
        path = _path(folder, entity_type)
        try:
            text = _read_text(path)
        except (OSError, UnicodeDecodeError) as error:
            raise AllocationError(f"Could not read {path}: {error}") from error
        if text is not None:
            identities.update(_parse(path, entity_type, text))
    return identities


def write(folder: Path, added: Mapping[Key, Identity]) -> None:
    """Adds rows to the result files. No file is changed until the new content of every file is on disk."""
    keys_by_type: dict[str, list[Key]] = {}
    for key in added:
        keys_by_type.setdefault(key.entity_type, []).append(key)

    temporary: dict[Path, Path] = {}  # temporary file -> result file
    try:
        folder.mkdir(exist_ok=True)
        for entity_type, keys in keys_by_type.items():
            path = _path(folder, entity_type)
            text = _read_text(path) or _lines([_header(entity_type)])
            if not text.endswith("\n"):
                text += "\n"
            text += _lines([*key.texts, *added[key]] for key in keys)
            temporary_path = path.with_name(f".{path.name}.tmp")
            with open(temporary_path, "w", encoding="utf-8", newline="") as file:
                temporary[temporary_path] = path
                file.write(text)
                file.flush()
                os.fsync(file.fileno())
        for temporary_path, path in temporary.items():
            os.replace(temporary_path, path)
    except OSError as error:
        for temporary_path in temporary:
            temporary_path.unlink(missing_ok=True)
        raise AllocationError(
            f"Could not write the result files in {folder}: {error}. "
            "Solve this and repeat the same request, with the same rows. SIMS then gives the same IDs and UUIDs"
        ) from error


def _path(folder: Path, entity_type: str) -> Path:
    return folder / f"sims_{entity_type}.csv"


def _header(entity_type: str) -> list[str]:
    return [*key_columns(entity_type), *Identity._fields]


def _lines(rows: Iterable[Iterable[object]]) -> str:
    text = io.StringIO()
    csv.writer(text, lineterminator="\n").writerows(rows)
    return text.getvalue()


def _read_text(path: Path) -> str | None:
    """Returns the content of a file without changing its line endings, or None when it does not exist."""
    try:
        with open(path, encoding="utf-8", newline="") as file:
            return file.read()
    except FileNotFoundError:
        return None


def _parse(path: Path, entity_type: str, text: str) -> dict[Key, Identity]:
    """Returns the rows of one result file. Refuses a file that this package did not write in this form."""
    lines = csv.reader(io.StringIO(text, newline=""))
    header = _header(entity_type)
    if next(lines, None) != header:
        raise AllocationError(f"The first line of {path} must be: {','.join(header)}")
    columns = list(key_columns(entity_type))
    identities: dict[Key, Identity] = {}
    for line in lines:
        try:
            if len(line) != len(header):
                raise ValueError(f"{len(line)} values, expected {len(header)}")
            key = make_key(Row(entity_type, **dict(zip(columns, line))))
            number, identity, status, binding_set = line[len(columns) :]
            if key in identities:
                raise ValueError("the same key is on an earlier line")
            if status not in STATUSES:
                raise ValueError(f"unknown status {status!r}")
            identities[key] = Identity(int(number), str(uuid.UUID(identity)), status, binding_set)
        except (AllocationError, ValueError) as error:
            raise AllocationError(f"{path}, line {lines.line_num}: {error}. Restore the file from Git") from error
    return identities
