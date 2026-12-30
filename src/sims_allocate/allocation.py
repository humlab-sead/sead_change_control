"""Gets the IDs and UUIDs of all tracked rows of a change request."""

import os
import re
from collections.abc import Iterable, Iterator, Mapping
from pathlib import Path

from sims_allocate import result_files, sead, sims
from sims_allocate.keys import AllocationError, Identity, Key, Row, key_columns, make_key

REPOSITORY_ROOT = Path(__file__).resolve().parents[2]
CHANGE = re.compile(r"(?P<project>\w[\w.-]*):(?P<name>\w[\w.-]*)", re.ASCII)

KNOWN_ROWS_HELP = """\
Any new rows in the request were written. Each row above has one of these causes:
- Another change that is not deployed yet has the row. Add a dependency on that change, and leave the row out of this request.
- A result file of this change is missing or was edited. Get it back from Git (git restore).
- An earlier request was interrupted, and was changed before it was repeated. Repeat the original request, with the same rows."""


class Identities(Mapping[tuple[str, ...], Identity]):
    """The requested rows. `ids["unit", "pH"]` gives the `id`, `uuid` and `status` of one row."""

    def __init__(self, identities: Mapping[Key, Identity]) -> None:
        self._identities = dict(identities)

    def __getitem__(self, item: tuple[object, ...]) -> Identity:
        """Takes the entity type and the key values, in the order of the key list."""
        if not isinstance(item, tuple) or not item:
            raise KeyError(item)
        entity_type, *values = item
        columns = key_columns(entity_type)
        if len(values) != len(columns):
            raise KeyError(item)
        return self._identities[make_key(Row(entity_type, **dict(zip(columns, values))))]

    def __iter__(self) -> Iterator[tuple[str, ...]]:
        return ((key.entity_type, *key.texts) for key in self._identities)

    def __len__(self) -> int:
        return len(self._identities)


def allocate(change: str, rows: Iterable[Row], *, approve: bool = False, rehearsal: str | os.PathLike[str] | None = None) -> Identities:
    """Returns the ID and UUID of every requested row, and keeps them in the result files of the change request.

    Rows in the result files keep their values. Other rows are looked up in SEAD, and rows that are not there get an ID
    and a UUID from SIMS. A run in which every row is in the result files contacts neither.

    change: `<project>:<change>`, the name of a change request that has a deploy script.
    approve: must be true when SIMS has to issue IDs. Otherwise the run fails, and the error lists the rows.
    rehearsal: a folder outside the repository that is used in place of it, together with a rehearsal copy of SIMS.

    Raises AllocationError when a row has no ID and UUID after the run.
    """
    folder = _result_folder(change, rehearsal)
    keys = list(dict.fromkeys(make_key(row) for row in rows))
    identities = result_files.read(folder, dict.fromkeys(key.entity_type for key in keys))
    missing = [key for key in keys if key not in identities]
    if missing:
        identities.update(_get_missing(change, folder, missing, approve=approve, rehearsal=rehearsal is not None))
    return Identities({key: identities[key] for key in keys})


def _get_missing(change: str, folder: Path, missing: list[Key], *, approve: bool, rehearsal: bool) -> dict[Key, Identity]:
    """Gets rows that are not in the result files from SEAD or SIMS, and adds them to the result files.

    Finishes one entity type before the next: one batch, its confirmation and one file. If the run stops, the rows of a
    type are therefore either all in its file or all missing, and the same request sends the same batches again.
    """
    found = sead.lookup(missing, rehearsal=rehearsal)
    unknown = [key for key in missing if key not in found]
    if unknown and not approve:
        raise AllocationError(_approval_message(found, unknown))
    connection = sims.connect(rehearsal=rehearsal) if unknown else None

    added: dict[Key, Identity] = {}
    known: dict[Key, Identity] = {}
    for entity_type in dict.fromkeys(key.entity_type for key in missing):
        identities = {key: identity for key, identity in found.items() if key.entity_type == entity_type}
        wanted = [key for key in unknown if key.entity_type == entity_type]
        if connection and wanted:
            batch = sims.resolve(connection, change, wanted)
            sims.confirm(connection, batch.uuid)
            identities.update(batch.new)
            known.update(batch.known)
        if identities:
            identities = {key: identities[key] for key in missing if key in identities}
            result_files.write(folder, entity_type, identities)
            added.update(identities)
    if known:
        rows = "\n".join(f"  {key}: ID {identity.id}, UUID {identity.uuid}" for key, identity in known.items())
        raise AllocationError(f"SIMS already knows these rows, but they are neither in the result files nor in SEAD:\n{rows}\n{KNOWN_ROWS_HELP}")
    return added


def _approval_message(found: Mapping[Key, Identity], unknown: list[Key]) -> str:
    lines = [f"{len(unknown)} row(s) need a new ID from SIMS. Nothing was requested or written:", *(f"  {key}" for key in unknown)]
    if found:
        lines += ["These rows are already in SEAD:", *(f"  {key}: ID {identity.id}" for key, identity in found.items())]
    lines.append("An ID cannot be taken back. Check the rows and the database above, then repeat with --yes (in Python: approve=True)")
    return "\n".join(lines)


def _result_folder(change: str, rehearsal: str | os.PathLike[str] | None) -> Path:
    """Returns the folder for the result files of a change request that has a deploy script."""
    match = CHANGE.fullmatch(change)
    if not match:
        raise AllocationError(f"{change!r} is not the name of a change request in the form <project>:<change>")
    root = REPOSITORY_ROOT if rehearsal is None else Path(rehearsal).resolve()
    folder = root / match["project"] / "deploy" / match["name"]
    # The second check finds a link into the repository inside the rehearsal folder.
    if rehearsal is not None and (root.is_relative_to(REPOSITORY_ROOT) or folder.resolve().is_relative_to(REPOSITORY_ROOT)):
        raise AllocationError(f"The rehearsal folder {rehearsal} must be outside the repository {REPOSITORY_ROOT}")
    script = folder.with_name(f"{folder.name}.sql")
    if not script.is_file():
        raise AllocationError(f"There is no deploy script for {change}: {script}")
    return folder
