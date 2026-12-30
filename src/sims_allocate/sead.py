"""Looks up rows in the SEAD database with psql. Only reads.

The connection comes from PGHOST, PGPORT, PGUSER and PGDATABASE, and the password from ~/.pgpass.
"""

import csv
import io
import json
import os
import subprocess
import sys
from collections.abc import Iterable
from typing import NamedTuple

from sims_allocate.keys import KEY_LIST, AllocationError, Identity, Key

DATABASE = "sead_staging"
COLUMN_TYPES = {"string": "text", "number": "numeric"}

TABLE_QUERY = """\
select t.entity_type, t.table_name, a.attname as id_column, t.uuid_column_name as uuid_column
from public.tbl_tracked_entity_types t
join pg_index i on i.indrelid = format('public.%I', t.table_name)::regclass and i.indisprimary
join pg_attribute a on a.attrelid = i.indrelid and a.attnum = i.indkey[0]
where t.entity_type in ({entity_types});
"""


class Table(NamedTuple):
    name: str
    id_column: str
    uuid_column: str


def lookup(wanted: Iterable[Key], *, rehearsal: bool) -> dict[Key, Identity]:
    """Returns the ID and UUID of each wanted row that is in SEAD. Rows that are not there are left out."""
    environment = _environment(rehearsal)
    keys_by_type: dict[str, list[Key]] = {}
    for key in wanted:
        keys_by_type.setdefault(key.entity_type, []).append(key)

    tables = _read_tables(keys_by_type, environment)
    found: dict[Key, Identity] = {}
    for entity_type, keys in keys_by_type.items():
        found.update(_find_rows(entity_type, tables[entity_type], keys, environment))
    return found


def _environment(rehearsal: bool) -> dict[str, str]:
    """Returns the environment for psql, and prints the connection on standard error."""
    environment = dict(os.environ)
    # Either of these would make psql connect to another database than the one that is printed.
    environment.pop("PGSERVICE", None)
    environment.pop("PGHOSTADDR", None)
    database = environment.get("PGDATABASE") or DATABASE
    if database != DATABASE and not rehearsal:
        raise AllocationError(f"The lookup must use the database {DATABASE}, but PGDATABASE is {database}. Only a rehearsal may use another one")
    environment["PGDATABASE"] = database
    environment["PGCLIENTENCODING"] = "UTF8"
    environment["PGOPTIONS"] = f"{environment.get('PGOPTIONS', '')} -c default_transaction_read_only=on".strip()

    host, port, user = (environment.get(name) or "psql default" for name in ("PGHOST", "PGPORT", "PGUSER"))
    print(f"Looking for rows in SEAD: host {host}, port {port}, database {database}, user {user}", file=sys.stderr)
    return environment


def _read_tables(entity_types: Iterable[str], environment: dict[str, str]) -> dict[str, Table]:
    """Returns the table, ID column and UUID column of each entity type."""
    query = TABLE_QUERY.format(entity_types=", ".join(_literal(entity_type) for entity_type in entity_types))
    tables = {line["entity_type"]: Table(line["table_name"], line["id_column"], line["uuid_column"]) for line in _run(query, environment)}
    missing = [entity_type for entity_type in entity_types if entity_type not in tables]
    if missing:
        raise AllocationError(f"tbl_tracked_entity_types has no table with a primary key for: {', '.join(missing)}")
    return tables


def _find_rows(entity_type: str, table: Table, keys: list[Key], environment: dict[str, str]) -> dict[Key, Identity]:
    """Returns the ID and UUID of the rows of one entity type that are in SEAD."""
    columns = KEY_LIST[entity_type]
    rows = json.dumps([{"n": n, **dict(zip(columns, key.texts))} for n, key in enumerate(keys)], ensure_ascii=False)
    column_list = ", ".join(f"{_name(column)} {COLUMN_TYPES[value_type]}" for column, value_type in columns.items())
    condition = " and ".join(f"t.{_name(column)} = r.{_name(column)}" for column in columns)
    query = (
        f"select r.n, t.{_name(table.id_column)} as id, t.{_name(table.uuid_column)} as uuid\n"
        f"from json_to_recordset({_literal(rows)}) as r(n int, {column_list})\n"
        f"join public.{_name(table.name)} t on {condition};\n"
    )

    matches: dict[Key, list[dict[str, str]]] = {}
    for line in _run(query, environment):
        matches.setdefault(keys[int(line["n"])], []).append(line)
    found = {}
    for key, lines in matches.items():
        if len(lines) > 1:
            raise AllocationError(f"SEAD has several rows for {key}: IDs {', '.join(line['id'] for line in lines)}")
        if not lines[0]["uuid"]:
            raise AllocationError(f"The row in SEAD for {key} (ID {lines[0]['id']}) has no UUID")
        found[key] = Identity(int(lines[0]["id"]), lines[0]["uuid"], "existing")
    return found


def _run(query: str, environment: dict[str, str]) -> list[dict[str, str]]:
    """Runs one query in a read-only session and returns its rows."""
    command = ["psql", "-X", "-w", "-q", "--csv", "-v", "ON_ERROR_STOP=1", "-f", "-"]
    try:
        result = subprocess.run(command, input=query, env=environment, capture_output=True, encoding="utf-8", check=False)
    except OSError as error:
        raise AllocationError(f"Could not run psql: {error}") from error
    if result.returncode != 0:
        raise AllocationError(f"The lookup in SEAD failed: {result.stderr.strip()}")
    return list(csv.DictReader(io.StringIO(result.stdout)))


def _literal(text: str) -> str:
    return "'" + text.replace("'", "''") + "'"


def _name(name: str) -> str:
    return '"' + name.replace('"', '""') + '"'
