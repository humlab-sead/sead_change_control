"""Rows and their identities, the list of supported entity types with their key columns, and source keys."""

import csv
import json
from decimal import Decimal, InvalidOperation
from pathlib import Path
from typing import Any, NamedTuple

KEY_LIST_FILE = Path(__file__).with_name("key_list.csv")
VALUE_TYPES = ("string", "number")


class AllocationError(Exception):
    """Not every requested row has an ID and a UUID. The message names the cause."""


class Row:
    """The entity type and key values of one row, for example `Row("unit", unit_name="pH")`."""

    def __init__(self, entity_type: str, /, **values: Any) -> None:
        self.entity_type = entity_type
        self.values = values


class Identity(NamedTuple):
    """The ID and UUID of one row."""

    id: int
    uuid: str
    status: str  # "insert" for a row that the change request inserts, "existing" for a row that is already in SEAD
    binding_set_uuid: str = ""  # empty for existing rows


class Key(NamedTuple):
    """The checked key of one row. Equal keys mean the same row."""

    entity_type: str
    texts: tuple[str, ...]  # one text for each key column, in key order

    def __str__(self) -> str:
        values = ", ".join(f"{column}={json.dumps(text, ensure_ascii=False)}" for column, text in zip(KEY_LIST[self.entity_type], self.texts))
        return f"{self.entity_type} {values}"


def load_key_list(path: Path) -> dict[str, dict[str, str]]:
    """Reads the key columns of each entity type, in key order, with their value types."""
    key_list: dict[str, dict[str, str]] = {}
    with open(path, encoding="utf-8", newline="") as file:
        for line in csv.DictReader(file):
            if line["value_type"] not in VALUE_TYPES:
                raise AllocationError(f"{path}: {line['entity_type']}.{line['column']} has the unknown value type {line['value_type']!r}")
            key_list.setdefault(line["entity_type"], {})[line["column"]] = line["value_type"]
    return key_list


KEY_LIST = load_key_list(KEY_LIST_FILE)


def key_columns(entity_type: str) -> dict[str, str]:
    """Returns the key columns of an entity type and their value types, in key order."""
    if entity_type not in KEY_LIST:
        raise AllocationError(f"Entity type {entity_type!r} is not in the key list ({', '.join(sorted(KEY_LIST))})")
    return KEY_LIST[entity_type]


def make_key(row: Row) -> Key:
    """Checks the values of a row and returns its key."""
    columns = key_columns(row.entity_type)
    for column in row.values:
        if column not in columns:
            raise AllocationError(f"{row.entity_type}: {column!r} is not a key column ({', '.join(columns)})")
    return Key(row.entity_type, tuple(_text(row, column, value_type) for column, value_type in columns.items()))


def source_key(key: Key) -> str:
    """Returns the key as SIMS stores it. Shape Shifter writes the same format (src/business_keys.py)."""
    parts = [[column, value_type, text] for (column, value_type), text in zip(KEY_LIST[key.entity_type].items(), key.texts)]
    return json.dumps([1, parts], separators=(",", ":"), ensure_ascii=False)


def _text(row: Row, column: str, value_type: str) -> str:
    """Returns one key value as text. A number becomes decimal text without an exponent."""
    name = f"{row.entity_type}.{column}"
    value = row.values.get(column)
    # NaN is how pandas marks a missing value. It is the only value that differs from itself.
    if value is None or (isinstance(value, float) and value != value) or (isinstance(value, str) and not value.strip()):
        raise AllocationError(f"{name} has no value")
    if value_type == "string":
        if not isinstance(value, str):
            raise AllocationError(f"{name} must be text, not {value!r}")
        return value
    try:
        number = Decimal(str(value))
    except InvalidOperation:
        number = Decimal("NaN")
    if not number.is_finite():
        raise AllocationError(f"{name} must be a number, not {value!r}")
    return format(number.normalize(), "f")
