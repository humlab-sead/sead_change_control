"""Sends the two requests to SIMS: get IDs and UUIDs for a batch of rows, and confirm the batch.

SIMS is reached on 127.0.0.1, normally through an SSH tunnel. The port comes from SIMS_PORT and the token from
~/.config/sead/sims-allocate-token. A rehearsal has its own port variable and token file.
"""

import getpass
import hashlib
import http.client
import json
import os
import stat
import uuid
from collections.abc import Iterable
from dataclasses import dataclass, field
from pathlib import Path
from typing import Any, NamedTuple

from sims_allocate.keys import AllocationError, Identity, Key, source_key

HOST = "127.0.0.1"
TIMEOUT_SECONDS = 60
SCOPE = "sead://admin"
PORT_VARIABLE = "SIMS_PORT"
TOKEN_FILE = "~/.config/sead/sims-allocate-token"
REHEARSAL_PORT_VARIABLE = "SIMS_REHEARSAL_PORT"
REHEARSAL_TOKEN_FILE = "~/.config/sead/sims-allocate-rehearsal-token"


@dataclass(frozen=True)
class Connection:
    port: int
    token: str = field(repr=False)


class Batch(NamedTuple):
    """The answer of SIMS to one request."""

    uuid: str  # UUID of the binding set
    new: dict[Key, Identity]  # rows that got an ID and a UUID in this batch
    known: dict[Key, Identity]  # rows that had an ID and a UUID in SIMS before this batch


def connect(*, rehearsal: bool) -> Connection:
    """Reads the port and the token. Does not send anything."""
    variable, token_file = (REHEARSAL_PORT_VARIABLE, REHEARSAL_TOKEN_FILE) if rehearsal else (PORT_VARIABLE, TOKEN_FILE)
    text = os.environ.get(variable, "")
    if not (text.isascii() and text.isdigit() and 1 <= int(text) <= 65535):
        raise AllocationError(f"Set {variable} to the local port of SIMS or of the SSH tunnel (1-65535)")
    return Connection(int(text), _read_token(token_file))


def resolve(connection: Connection, change: str, wanted: Iterable[Key]) -> Batch:
    """Gets an ID and a UUID for each row. The same change and rows always give the same answer."""
    rows = sorted((key.entity_type, source_key(key), key) for key in wanted)
    sent = [[entity_type, value] for entity_type, value, _ in rows]
    run_hash = hashlib.sha256(json.dumps(sent).encode()).hexdigest()[:16]
    body = {
        "scope_name": SCOPE,
        "run_id": f"{change}:{run_hash}",
        "submission_name": change,
        "created_by": getpass.getuser(),
        "requests": [
            {"entity_type": entity_type, "primary_signal": {"identity_type": "business_key", "identity_value": value}}
            for entity_type, value in sent
        ],
    }
    response = _post(connection, "/identity/resolve", body)
    try:
        return _read_batch(response, [key for _, _, key in rows])
    except (KeyError, TypeError, ValueError, AttributeError) as error:
        raise AllocationError(f"SIMS gave an unexpected response, so nothing was confirmed or written: {error!r}") from error


def confirm(connection: Connection, binding_set_uuid: str) -> None:
    """Confirms a batch. Confirming it again is harmless."""
    _post(connection, f"/identity/binding-sets/{binding_set_uuid}/confirm")


def _read_batch(response: Any, keys: list[Key]) -> Batch:
    """Checks that the response has an ID and a UUID for each row. SIMS answers in the order of the request."""
    batch = Batch(str(uuid.UUID(response["binding_set"]["binding_set_uuid"])), {}, {})
    for key, outcome in zip(keys, response["outcomes"], strict=True):
        if outcome["entity_type"] != key.entity_type:
            raise ValueError(f"entity type {outcome['entity_type']!r} for {key}")
        if type(outcome["target_id"]) is not int:
            raise ValueError(f"ID {outcome['target_id']!r} for {key}")
        number, identity = outcome["target_id"], str(uuid.UUID(outcome["tracked_identity_uuid"]))
        if outcome["outcome"] == "new":
            batch.new[key] = Identity(number, identity, "insert", batch.uuid)
        elif outcome["outcome"] == "matched":
            batch.known[key] = Identity(number, identity, "matched", batch.uuid)
        else:
            raise ValueError(f"outcome {outcome['outcome']!r} for {key}")
    return batch


def _post(connection: Connection, path: str, body: Any = None) -> Any:
    """Sends one request and returns the JSON answer. Raises AllocationError unless the status is 200."""
    headers = {"Authorization": f"Bearer {connection.token}", "Content-Type": "application/json"}
    # http.client ignores proxy settings and does not follow redirects, so the token stays on this computer or in the tunnel.
    client = http.client.HTTPConnection(HOST, connection.port, timeout=TIMEOUT_SECONDS)
    try:
        client.request("POST", path, body=None if body is None else json.dumps(body), headers=headers)
        response = client.getresponse()
        status, content = response.status, response.read()
    except (OSError, http.client.HTTPException) as error:
        raise AllocationError(
            f"The connection to SIMS on {HOST}:{connection.port} failed: {error!r}. "
            "Repeat the same request, with the same rows. SIMS then gives the same IDs and UUIDs"
        ) from error
    finally:
        client.close()
    try:
        answer = json.loads(content)
    except ValueError:
        answer = None
    if status != 200:
        detail = answer.get("detail", "") if isinstance(answer, dict) else ""
        text = detail if isinstance(detail, str) else json.dumps(detail, ensure_ascii=False)
        hint = ". If an earlier request was interrupted, repeat that request first, with the same rows" if status == 409 else ""
        raise AllocationError(f"SIMS refused the request: HTTP {status} {text}".rstrip() + hint)
    return answer


def _read_token(file_name: str) -> str:
    """Returns the token from a file with one line. The error messages never contain the token."""
    path = Path(file_name).expanduser()
    try:
        with path.open("rb") as file:
            if os.fstat(file.fileno()).st_mode & (stat.S_IRGRP | stat.S_IROTH):
                raise AllocationError(f"Token file {path} can be read by other users; run: chmod 600 {path}")
            lines = file.read().splitlines()
    except OSError as error:
        raise AllocationError(f"Token file {path} cannot be read: {error.strerror}") from error
    if not lines or not lines[0].strip():
        raise AllocationError(f"Token file {path} is empty")
    if len(lines) > 1:
        raise AllocationError(f"Token file {path} has more than one line")
    try:
        token = lines[0].strip().decode("ascii")
    except UnicodeDecodeError:
        token = ""
    if not token or not token.isprintable() or " " in token:
        raise AllocationError(f"Token file {path} does not contain a valid token")
    return token
