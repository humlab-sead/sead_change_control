"""Tests for src/sims_allocate and bin/sims-allocate. No database and no real SIMS is needed."""

import contextlib
import http.server
import io
import json
import os
import subprocess
import sys
import tempfile
import threading
import unittest
import uuid
from pathlib import Path
from unittest import mock

REPOSITORY = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(REPOSITORY / "src"))

from sims_allocate import AllocationError, Row, allocate, allocation, cli, keys, sead, sims  # noqa: E402

# A type with a number column, because the first key list has text columns only.
NUMBERED = {"numbered": {"code": "number", "name": "string"}}

UUID_1 = "00000000-0000-4000-8000-000000000001"
UUID_2 = "00000000-0000-4000-8000-000000000002"


def key(entity_type, **values):
    return keys.make_key(Row(entity_type, **values))


class FakePsql:
    """Takes the place of subprocess.run in the lookup. Keeps every call and answers with the given CSV texts, in order."""

    TABLES = "entity_type,table_name,id_column,uuid_column\n"
    UNIT_TABLE = TABLES + "unit,tbl_units,unit_id,unit_uuid\n"

    def __init__(self, *answers, error=""):
        self.answers = list(answers)
        self.error = error
        self.calls = []

    def __call__(self, command, **options):
        self.calls.append((command, options))
        if self.answers:
            return subprocess.CompletedProcess(command, 0, self.answers.pop(0), "")
        return subprocess.CompletedProcess(command, 2, "", self.error)


class FakeSims:
    """Answers like POST /identity/resolve and POST /identity/binding-sets/<uuid>/confirm in the Authority Service.

    The same run again gives the first outcomes. A key with a confirmed identity is `matched`, and a key in a
    binding set that is not confirmed is refused.
    """

    def __init__(self, token):
        self.token = token
        self.requests = []  # (path, body) of every request
        self.runs = {}  # run ID -> (body that is compared, response)
        self.confirmed = set()  # binding sets
        self.issued = {}  # (entity type, source key) -> (binding set, ID, UUID)
        self.lose_connection = None  # "before" or "after" a confirmation
        self.good_confirmations = 0  # confirmations that still succeed before the connection is lost
        self.answer = None  # (status, body) for every request, in place of the normal answer
        fake = self

        class Handler(http.server.BaseHTTPRequestHandler):
            def do_POST(self):
                fake.handle(self)

            def log_message(self, *args):
                pass

        self.server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Handler)
        self.port = self.server.server_address[1]
        self.thread = threading.Thread(target=self.server.serve_forever, kwargs={"poll_interval": 0.01})
        self.thread.start()

    def close(self):
        self.server.shutdown()
        self.thread.join()
        self.server.server_close()

    def handle(self, handler):
        body = handler.rfile.read(int(handler.headers.get("Content-Length", 0)))
        content = json.loads(body) if body else None
        self.requests.append((handler.path, content))
        if handler.headers.get("Authorization") != f"Bearer {self.token}":
            answer = 401, {"detail": "A valid bearer token is required"}
        elif self.answer:
            answer = self.answer
        elif handler.path == "/identity/resolve":
            answer = self.resolve(content)
        else:
            answer = self.confirm(handler.path.split("/")[3])
        if answer is None:
            handler.close_connection = True
            return
        status, content = answer
        data = content if isinstance(content, bytes) else json.dumps(content).encode()
        handler.send_response(status)
        handler.send_header("Content-Length", str(len(data)))
        handler.end_headers()
        handler.wfile.write(data)

    def resolve(self, body):
        compared = [body["scope_name"], body["submission_name"], body["requests"]]
        if body["run_id"] in self.runs:
            first, response = self.runs[body["run_id"]]
            return (200, response) if first == compared else (409, {"detail": "already resolved with a different payload"})
        binding_set = str(uuid.uuid4())
        outcomes = []
        for request in body["requests"]:
            source = request["entity_type"], request["primary_signal"]["identity_value"]
            known = self.issued.get(source)
            if known and known[0] not in self.confirmed:
                return 409, {"detail": "belongs to a binding set that is not confirmed"}
            outcomes.append((source, "matched" if known else "new", known))
        response = {"binding_set": {"binding_set_uuid": binding_set, "lifecycle_state": "proposed"}, "outcomes": []}
        for source, outcome, known in outcomes:
            _, number, identity = known or self.issued.setdefault(source, (binding_set, 100 + len(self.issued), str(uuid.uuid4())))
            response["outcomes"].append(
                {"entity_type": source[0], "outcome": outcome, "target_id": number, "tracked_identity_uuid": identity}
            )
        self.runs[body["run_id"]] = compared, response
        return 200, response

    def confirm(self, binding_set):
        lost = None
        if self.lose_connection and self.good_confirmations:
            self.good_confirmations -= 1
        else:
            lost, self.lose_connection = self.lose_connection, None
        if lost != "before":
            self.confirmed.add(binding_set)
        return None if lost else (200, {"binding_set_uuid": binding_set, "lifecycle_state": "confirmed"})

    @property
    def paths(self):
        return [path for path, _ in self.requests]


class SimsTestCase(unittest.TestCase):
    """Gives each test a home folder with a token file, and a fake SIMS."""

    TOKEN = "normal-token-value"
    TOKEN_FILE = ".config/sead/sims-allocate-token"
    PORT_VARIABLE = "SIMS_PORT"

    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.home = Path(folder.name).resolve() / "home"
        self.sims = FakeSims(self.TOKEN)
        self.addCleanup(self.sims.close)
        kept = {name: value for name, value in os.environ.items() if not name.startswith(("PG", "SIMS_"))}
        environment = mock.patch.dict(os.environ, {**kept, "HOME": str(self.home), self.PORT_VARIABLE: str(self.sims.port)}, clear=True)
        environment.start()
        self.addCleanup(environment.stop)
        key_list = mock.patch.dict(keys.KEY_LIST, NUMBERED)
        key_list.start()
        self.addCleanup(key_list.stop)
        self.write_token(self.TOKEN + "\n")

    def write_token(self, text, name=None, mode=0o600):
        path = self.home / (name or self.TOKEN_FILE)
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text, encoding="utf-8")
        path.chmod(mode)
        return path


class KeysTest(unittest.TestCase):
    def setUp(self):
        patcher = mock.patch.dict(keys.KEY_LIST, NUMBERED)
        patcher.start()
        self.addCleanup(patcher.stop)

    def source_key(self, entity_type, **values):
        return keys.source_key(keys.make_key(Row(entity_type, **values)))

    def assert_refused(self, row, *texts):
        with self.assertRaises(AllocationError) as caught:
            keys.make_key(row)
        for text in texts:
            self.assertIn(text, str(caught.exception))

    def test_first_key_list(self):
        committed = keys.load_key_list(keys.KEY_LIST_FILE)
        self.assertEqual(committed, {"sample_type": {"type_name": "string"}, "unit": {"unit_name": "string"}})

    def test_text_key_has_the_format_of_shape_shifter(self):
        self.assertEqual(self.source_key("sample_type", type_name="Dating sample"), '[1,[["type_name","string","Dating sample"]]]')

    def test_text_is_not_escaped_or_trimmed(self):
        self.assertEqual(self.source_key("unit", unit_name=" Röd"), '[1,[["unit_name","string"," Röd"]]]')

    def test_numbers_from_python_and_text_give_the_same_key(self):
        for value in (5, "5", "5.0", 5.0):
            self.assertEqual(self.source_key("numbered", name="a", code=value), '[1,[["code","number","5"],["name","string","a"]]]')

    def test_number_has_no_exponent(self):
        self.assertIn('"100"', self.source_key("numbered", code=100, name="a"))

    def test_unknown_entity_type_is_refused(self):
        self.assert_refused(Row("planet", name="Mars"), "planet", "key list")

    def test_unknown_column_is_refused(self):
        self.assert_refused(Row("unit", unit_name="pH", description="acidity"), "unit", "description")

    def test_missing_and_blank_values_are_refused(self):
        self.assert_refused(Row("unit"), "unit", "unit_name")
        for value in (None, "", "  ", float("nan")):
            with self.subTest(value=value):
                self.assert_refused(Row("unit", unit_name=value), "unit", "unit_name")
                self.assert_refused(Row("numbered", code=value, name="a"), "numbered", "code")

    def test_value_that_is_not_a_finite_number_is_refused_in_a_number_column(self):
        for value in ("abc", "inf", "NaN", True):
            with self.subTest(value=value):
                self.assert_refused(Row("numbered", code=value, name="a"), "numbered", "code")

    def test_value_that_is_not_text_is_refused_in_a_text_column(self):
        self.assert_refused(Row("unit", unit_name=5), "unit", "unit_name", "text")

    def test_key_list_with_an_unknown_value_type_is_refused(self):
        with tempfile.TemporaryDirectory() as folder:
            path = Path(folder) / "key_list.csv"
            path.write_text("entity_type,column,value_type\nunit,unit_name,date\n", encoding="utf-8")
            with self.assertRaises(AllocationError) as caught:
                keys.load_key_list(path)
        self.assertIn("date", str(caught.exception))


class LookupTest(unittest.TestCase):
    def lookup(self, psql, *wanted, rehearsal=False, **environment):
        """Runs the lookup with a fake psql and only the given PG* variables. Returns the result and the error output."""
        kept = {name: value for name, value in os.environ.items() if not name.startswith("PG")}
        errors = io.StringIO()
        with (
            mock.patch.object(subprocess, "run", psql),
            mock.patch.dict(os.environ, {**kept, **environment}, clear=True),
            contextlib.redirect_stderr(errors),
        ):
            return sead.lookup(wanted, rehearsal=rehearsal), errors.getvalue()

    def assert_refused(self, psql, *texts, wanted=None, **options):
        with self.assertRaises(AllocationError) as caught:
            self.lookup(psql, wanted or key("unit", unit_name="metres"), **options)
        for text in texts:
            self.assertIn(text, str(caught.exception))

    def test_found_row_has_the_values_from_sead(self):
        metres, new = key("unit", unit_name="metres"), key("unit", unit_name="pH")
        psql = FakePsql(FakePsql.UNIT_TABLE, f"n,id,uuid\n0,1,{UUID_1}\n")

        found, _ = self.lookup(psql, metres, new)

        self.assertEqual(found, {metres: keys.Identity(1, UUID_1, "existing")})

    def test_each_type_is_looked_up_in_its_own_table(self):
        metres, sample = key("unit", unit_name="metres"), key("sample_type", type_name="Dating sample")
        tables = FakePsql.UNIT_TABLE + "sample_type,tbl_sample_types,sample_type_id,sample_type_uuid\n"
        psql = FakePsql(tables, f"n,id,uuid\n0,1,{UUID_1}\n", f"n,id,uuid\n0,23,{UUID_2}\n")

        found, _ = self.lookup(psql, metres, sample)

        self.assertEqual({row.entity_type: identity.id for row, identity in found.items()}, {"unit": 1, "sample_type": 23})
        self.assertIn('from json_to_recordset', psql.calls[2][1]["input"])
        self.assertIn('public."tbl_sample_types"', psql.calls[2][1]["input"])

    def test_query_text(self):
        psql = FakePsql(FakePsql.UNIT_TABLE, "n,id,uuid\n")

        self.lookup(psql, key("unit", unit_name="a'b\"c\\ä:name"))

        self.assertEqual(
            psql.calls[1][1]["input"],
            'select r.n, t."unit_id" as id, t."unit_uuid" as uuid\n'
            """from json_to_recordset('[{"n": 0, "unit_name": "a''b\\"c\\\\ä:name"}]') as r(n int, "unit_name" text)\n"""
            'join public."tbl_units" t on t."unit_name" = r."unit_name";\n',
        )

    def test_number_column_is_compared_as_a_number(self):
        with mock.patch.dict(keys.KEY_LIST, NUMBERED):
            psql = FakePsql(FakePsql.TABLES + 'numbered,tbl_"odd,numbered_id,numbered_uuid\n', "n,id,uuid\n")
            self.lookup(psql, key("numbered", code="5.0", name="a"))

        query = psql.calls[1][1]["input"]
        self.assertIn('as r(n int, "code" numeric, "name" text)', query)
        self.assertIn('public."tbl_""odd" t on t."code" = r."code" and t."name" = r."name"', query)

    def test_session_is_read_only_and_uses_utf_8(self):
        psql = FakePsql(FakePsql.UNIT_TABLE, "n,id,uuid\n")

        self.lookup(psql, key("unit", unit_name="ä"), PGCLIENTENCODING="LATIN1", PGOPTIONS="-c lock_timeout=5s")

        for command, options in psql.calls:
            self.assertEqual(command, ["psql", "-X", "-w", "-q", "--csv", "-v", "ON_ERROR_STOP=1", "-f", "-"])
            self.assertEqual(options["encoding"], "utf-8")
            self.assertEqual(options["env"]["PGCLIENTENCODING"], "UTF8")
            self.assertEqual(options["env"]["PGOPTIONS"], "-c lock_timeout=5s -c default_transaction_read_only=on")
            self.assertEqual(options["env"]["PGDATABASE"], "sead_staging")

    def test_connection_is_shown_and_nothing_else_can_change_it(self):
        psql = FakePsql(FakePsql.UNIT_TABLE, "n,id,uuid\n")

        _, shown = self.lookup(
            psql, key("unit", unit_name="pH"), PGHOST="db.example", PGPORT="5499", PGUSER="reader", PGSERVICE="other", PGHOSTADDR="192.0.2.1"
        )

        for text in ("db.example", "5499", "reader", "sead_staging"):
            self.assertIn(text, shown)
        self.assertNotIn("PGSERVICE", psql.calls[0][1]["env"])
        self.assertNotIn("PGHOSTADDR", psql.calls[0][1]["env"])

    def test_several_matches_are_refused(self):
        psql = FakePsql(FakePsql.UNIT_TABLE, f"n,id,uuid\n0,1,{UUID_1}\n0,2,{UUID_2}\n")
        self.assert_refused(psql, "several rows", "metres", "1, 2")

    def test_match_without_a_uuid_is_refused(self):
        self.assert_refused(FakePsql(FakePsql.UNIT_TABLE, "n,id,uuid\n0,1,\n"), "no UUID", "metres")

    def test_failed_psql_is_refused_with_its_error(self):
        self.assert_refused(FakePsql(error="connection refused"), "connection refused")

    def test_missing_psql_is_refused(self):
        self.assert_refused(mock.Mock(side_effect=FileNotFoundError(2, "No such file", "psql")), "psql")

    def test_type_without_a_table_is_refused(self):
        self.assert_refused(FakePsql(FakePsql.TABLES), "unit", "tbl_tracked_entity_types")

    def test_only_a_rehearsal_may_use_another_database(self):
        psql = FakePsql(FakePsql.UNIT_TABLE, "n,id,uuid\n")
        self.assert_refused(psql, "sead_staging_copy", "sead_staging", PGDATABASE="sead_staging_copy")
        self.assertEqual(psql.calls, [])

        self.lookup(psql, key("unit", unit_name="pH"), rehearsal=True, PGDATABASE="sead_staging_copy")
        self.assertEqual(psql.calls[0][1]["env"]["PGDATABASE"], "sead_staging_copy")


class RequestsTest(SimsTestCase):
    CHANGE = "general:20261230_DML_TEST"

    def setUp(self):
        super().setUp()
        self.wanted = [key("unit", unit_name="pH"), key("unit", unit_name="Röd"), key("sample_type", type_name="Core")]

    def resolve(self, wanted=None):
        return sims.resolve(sims.connect(rehearsal=False), self.CHANGE, wanted or self.wanted)

    def assert_refused(self, *texts, action=None):
        with self.assertRaises(AllocationError) as caught:
            (action or self.resolve)()
        for text in texts:
            self.assertIn(text, str(caught.exception))
        self.assertNotIn(self.TOKEN, str(caught.exception))

    def test_resolve_request(self):
        self.resolve()

        (path, body), = self.sims.requests
        self.assertEqual(path, "/identity/resolve")
        self.assertRegex(body.pop("run_id"), r"^general:20261230_DML_TEST:[0-9a-f]{16}$")
        self.assertTrue(body.pop("created_by"))
        source_keys = [("sample_type", '[1,[["type_name","string","Core"]]]')]
        source_keys += [("unit", f'[1,[["unit_name","string","{name}"]]]') for name in ("Röd", "pH")]
        self.assertEqual(
            body,
            {
                "scope_name": "sead://admin",
                "submission_name": self.CHANGE,
                "requests": [
                    {"entity_type": entity_type, "primary_signal": {"identity_type": "business_key", "identity_value": value}}
                    for entity_type, value in source_keys
                ],
            },
        )

    def test_row_order_does_not_change_the_run(self):
        first = self.resolve()
        self.assertEqual(self.resolve(self.wanted[::-1]), first)
        self.assertEqual(len(self.sims.runs), 1)

    def test_other_rows_or_another_change_give_another_run(self):
        connection = sims.connect(rehearsal=False)
        sims.resolve(connection, self.CHANGE, self.wanted[:1])
        sims.resolve(connection, self.CHANGE, self.wanted[1:])
        self.sims.confirmed.update(binding_set for binding_set, _, _ in self.sims.issued.values())
        sims.resolve(connection, "general:20261230_DML_OTHER", self.wanted[:1])
        self.assertEqual(len(self.sims.runs), 3)

    def test_batch_has_the_values_from_sims(self):
        batch = self.resolve()

        self.assertEqual(batch.known, {})
        self.assertEqual(set(batch.new), set(self.wanted))
        issued = {(entity_type, number, identity) for (entity_type, _), (_, number, identity) in self.sims.issued.items()}
        self.assertEqual({(row.entity_type, identity.id, identity.uuid) for row, identity in batch.new.items()}, issued)
        self.assertEqual({(identity.status, identity.binding_set_uuid) for identity in batch.new.values()}, {("insert", batch.uuid)})

    def test_key_that_sims_already_knows_is_not_new(self):
        connection = sims.connect(rehearsal=False)
        first = sims.resolve(connection, "general:20261230_DML_OTHER", self.wanted[:1])
        sims.confirm(connection, first.uuid)

        batch = self.resolve()

        self.assertEqual(set(batch.new), set(self.wanted[1:]))
        self.assertEqual({row: identity[:2] for row, identity in batch.known.items()}, {row: identity[:2] for row, identity in first.new.items()})

    def test_confirm(self):
        batch = self.resolve()
        sims.confirm(sims.connect(rehearsal=False), batch.uuid)
        self.assertEqual(self.sims.paths, ["/identity/resolve", f"/identity/binding-sets/{batch.uuid}/confirm"])
        self.assertEqual(self.sims.confirmed, {batch.uuid})

    def test_refusal_shows_status_and_detail(self):
        for status in (401, 403, 409, 422, 500):
            with self.subTest(status=status):
                self.sims.answer = status, {"detail": f"reason {status}"}
                self.assert_refused(f"HTTP {status}", f"reason {status}")
                self.assert_refused(
                    f"HTTP {status}", f"reason {status}", action=lambda: sims.confirm(sims.connect(rehearsal=False), str(uuid.uuid4()))
                )

    def test_refusal_without_a_readable_detail(self):
        for body in (b"<html>", {"detail": [{"msg": "field required"}]}, []):
            with self.subTest(body=body):
                self.sims.answer = 422, body
                self.assert_refused("HTTP 422", "field required" if isinstance(body, dict) else "")

    def test_redirect_is_not_followed(self):
        self.sims.answer = 307, {}
        self.assert_refused("HTTP 307")
        self.assertEqual(len(self.sims.requests), 1)

    def test_lost_connection_says_that_the_request_can_be_repeated(self):
        self.sims.lose_connection = "before"
        batch = self.resolve()
        self.assert_refused("same request", action=lambda: sims.confirm(sims.connect(rehearsal=False), batch.uuid))

        self.sims.close()
        self.assert_refused("same request")

    def test_wrong_response_is_refused(self):
        self.resolve()
        _, response = self.sims.runs.popitem()[1]

        def changed(position=0, **values):
            outcomes = [dict(outcome) for outcome in response["outcomes"]]
            outcomes[position].update(values)
            return {**response, "outcomes": outcomes}

        answers = {
            "not JSON": b"<html>",
            "not an object": [],
            "no binding set": {"outcomes": response["outcomes"]},
            "bad binding set": {**response, "binding_set": {"binding_set_uuid": "x"}},
            "missing outcome": {**response, "outcomes": response["outcomes"][:-1]},
            "other entity type": changed(entity_type="unit"),
            "no ID": changed(target_id=None),
            "ID is not a number": changed(target_id="7"),
            "no UUID": changed(tracked_identity_uuid=None),
            "bad UUID": changed(tracked_identity_uuid="x"),
            "unknown outcome": changed(outcome="pending"),
        }
        for name, answer in answers.items():
            with self.subTest(name):
                self.sims.answer = 200, answer
                self.assert_refused("unexpected response")


class TokenTest(SimsTestCase):
    def assert_refused(self, *texts, rehearsal=False):
        with self.assertRaises(AllocationError) as caught:
            sims.connect(rehearsal=rehearsal)
        for text in texts:
            self.assertIn(text, str(caught.exception))
        self.assertNotIn(self.TOKEN, str(caught.exception))
        self.assertEqual(self.sims.requests, [])

    def test_file_that_others_can_read_is_refused(self):
        for mode in (0o640, 0o604):
            self.write_token(self.TOKEN, mode=mode)
            self.assert_refused("chmod 600")

    def test_file_that_cannot_be_used_is_refused(self):
        for text, reason in (("", "empty"), ("\n", "empty"), (f"{self.TOKEN}\nother", "more than one line"), (f"{self.TOKEN} ä", "valid token")):
            with self.subTest(text=text):
                self.write_token(text)
                self.assert_refused(reason)

    def test_missing_file_is_refused(self):
        (self.home / self.TOKEN_FILE).unlink()
        self.assert_refused("sims-allocate-token")

    def test_missing_or_wrong_port_is_refused(self):
        for port in (None, "", "abc", "0", "65536"):
            with self.subTest(port=port):
                os.environ.pop("SIMS_PORT", None)
                if port is not None:
                    os.environ["SIMS_PORT"] = port
                self.assert_refused("SIMS_PORT")

    def test_token_is_not_in_the_text_of_the_connection(self):
        self.assertNotIn(self.TOKEN, repr(sims.connect(rehearsal=False)))

    def test_rehearsal_uses_its_own_port_and_token_only(self):
        self.assert_refused("SIMS_REHEARSAL_PORT", rehearsal=True)
        os.environ["SIMS_REHEARSAL_PORT"] = "55555"
        self.assert_refused("sims-allocate-rehearsal-token", rehearsal=True)
        self.write_token("rehearsal-token-value", ".config/sead/sims-allocate-rehearsal-token")

        connection = sims.connect(rehearsal=True)

        self.assertEqual((connection.port, connection.token), (55555, "rehearsal-token-value"))


class AllocateTestCase(SimsTestCase):
    """Adds a repository with one change request, and a lookup that finds the rows in `self.in_sead`."""

    CHANGE = "general:20261230_DML_TEST"
    HEADER = "unit_name,id,uuid,status,binding_set_uuid\n"

    def setUp(self):
        super().setUp()
        self.root = self.make_root("repository")
        self.in_sead = {}
        self.lookups = []

        def lookup(wanted, *, rehearsal):
            self.lookups.append((list(wanted), rehearsal))
            return {row: self.in_sead[row] for row in wanted if row in self.in_sead}

        for patcher in (mock.patch.object(allocation, "REPOSITORY_ROOT", self.root), mock.patch.object(sead, "lookup", lookup)):
            patcher.start()
            self.addCleanup(patcher.stop)

    def make_root(self, name, change=CHANGE):
        root = self.home.parent / name
        project, _, script = change.partition(":")
        (root / project / "deploy").mkdir(parents=True, exist_ok=True)
        (root / project / "deploy" / f"{script}.sql").touch()
        return root

    def folder(self, root=None):
        return (root or self.root) / "general/deploy/20261230_DML_TEST"

    def files(self, root=None):
        """Returns the content of every result file, and of any other file next to them."""
        folder = self.folder(root)
        return {path.name: path.read_text(encoding="utf-8") for path in folder.iterdir()} if folder.exists() else {}

    def units(self, *names):
        return [Row("unit", unit_name=name) for name in names]

    def allocate(self, rows, **options):
        return allocate(self.CHANGE, rows, **{"approve": True, **options})

    def assert_refused(self, rows, *texts, change=CHANGE, **options):
        """Checks that the run fails with these texts in its message. Returns the message."""
        with self.assertRaises(AllocationError) as caught:
            allocate(change, rows, **{"approve": True, **options})
        for text in texts:
            self.assertIn(text, str(caught.exception))
        return str(caught.exception)

    def sent_keys(self, request=-1):
        resolves = [body for path, body in self.sims.requests if path == "/identity/resolve"]
        return [json.loads(item["primary_signal"]["identity_value"])[1][0][2] for item in resolves[request]["requests"]]

    def without_settings(self):
        """Removes everything that is needed to reach SIMS or SEAD."""
        del os.environ[self.PORT_VARIABLE]
        (self.home / self.TOKEN_FILE).unlink()
        return mock.patch.object(sead, "lookup", side_effect=AssertionError("SEAD must not be used"))


class StepsTest(AllocateTestCase):
    def test_new_rows(self):
        ids = self.allocate([*self.units("pH", "Röd"), Row("sample_type", type_name="Core")])

        self.assertEqual(self.sent_keys(0), ["Röd", "pH"])
        self.assertEqual(self.sent_keys(1), ["Core"])
        red, ph = ids["unit", "Röd"], ids["unit", "pH"]
        batch = ph.binding_set_uuid
        self.assertEqual(self.sims.confirmed, {batch, ids["sample_type", "Core"].binding_set_uuid})
        self.assertEqual(len(self.sims.requests), 4)
        self.assertEqual((ph.status, red.status), ("insert", "insert"))
        self.assertNotEqual(ph.id, red.id)
        self.assertEqual(
            self.files()["sims_unit.csv"], f"{self.HEADER}pH,{ph.id},{ph.uuid},insert,{batch}\nRöd,{red.id},{red.uuid},insert,{batch}\n"
        )
        self.assertEqual(set(self.files()), {"sims_unit.csv", "sims_sample_type.csv"})

    def test_existing_and_new_rows(self):
        self.in_sead[key("unit", unit_name="metres")] = keys.Identity(1, UUID_1, "existing")

        ids = self.allocate(self.units("metres", "pH"))

        self.assertEqual(self.sent_keys(), ["pH"])
        self.assertEqual(ids["unit", "metres"], (1, UUID_1, "existing", ""))
        self.assertEqual(self.files()["sims_unit.csv"].splitlines()[1], f"metres,1,{UUID_1},existing,")
        self.assertEqual(self.files()["sims_unit.csv"].splitlines()[2].split(",")[3], "insert")

    def test_existing_rows_need_no_approval_and_no_sims(self):
        self.in_sead[key("unit", unit_name="metres")] = keys.Identity(1, UUID_1, "existing")
        del os.environ["SIMS_PORT"]

        ids = self.allocate(self.units("metres"), approve=False)

        self.assertEqual(ids["unit", "metres"].id, 1)
        self.assertEqual(self.files(), {"sims_unit.csv": f"{self.HEADER}metres,1,{UUID_1},existing,\n"})
        self.assertEqual(self.sims.requests, [])

    def test_row_that_is_requested_twice_is_one_row(self):
        ids = self.allocate([Row("numbered", code=5, name="a"), Row("numbered", name="a", code="5.0")])

        self.assertEqual(self.sent_keys(), ["5"])
        self.assertEqual(len(ids), 1)
        self.assertEqual(len(self.files()["sims_numbered.csv"].splitlines()), 2)

    def test_result_accepts_a_number_or_its_text(self):
        ids = self.allocate([Row("numbered", code=5, name="a")])

        self.assertEqual(ids["numbered", 5, "a"], ids["numbered", "5.0", "a"])
        self.assertEqual(list(ids), [("numbered", "5", "a")])
        for item in (("numbered", 6, "a"), ("numbered", 5), "numbered"):
            with self.subTest(item=item), self.assertRaises(KeyError):
                ids[item]

    def test_rerun_uses_the_files_only(self):
        rows = [*self.units('a "quoted", name', "two\nlines", " Röd "), Row("numbered", code=5, name="a")]
        first = self.allocate(rows)
        files = self.files()

        with self.without_settings():
            second = self.allocate(rows, approve=False)

        self.assertEqual(dict(second.items()), dict(first.items()))
        self.assertEqual(self.files(), files)
        self.assertEqual(len(self.sims.requests), 4)

    def test_added_row_leaves_the_other_lines_unchanged(self):
        self.allocate([*self.units("pH", "Röd"), Row("sample_type", type_name="Core")])
        before = self.files()

        self.allocate([*self.units("new", "Röd", "pH"), Row("sample_type", type_name="Core")])

        self.assertEqual(self.lookups[-1][0], [key("unit", unit_name="new")])
        self.assertEqual(self.sent_keys(), ["new"])
        self.assertTrue(self.files()["sims_unit.csv"].startswith(before["sims_unit.csv"]))
        self.assertEqual(len(self.files()["sims_unit.csv"].splitlines()), 4)
        self.assertEqual(self.files()["sims_sample_type.csv"], before["sims_sample_type.csv"])

    def test_without_approval_nothing_is_sent_or_written(self):
        self.in_sead[key("unit", unit_name="metres")] = keys.Identity(1, UUID_1, "existing")

        message = self.assert_refused(self.units("metres", "pH", "Röd"), "2 row(s)", 'unit_name="pH"', 'unit_name="Röd"', approve=False)

        self.assertRegex(message, r'metres.*1')
        self.assertIn("--yes", message)
        self.assertEqual(self.sims.requests, [])
        self.assertFalse(self.folder().exists())

    def test_row_that_only_sims_knows(self):
        self.make_root("repository", "general:20261230_DML_OTHER")
        self.in_sead[key("unit", unit_name="metres")] = keys.Identity(1, UUID_1, "existing")
        other = allocate("general:20261230_DML_OTHER", self.units("pH"), approve=True)["unit", "pH"]

        message = self.assert_refused(self.units("metres", "pH", "new"), 'unit_name="pH"', str(other.id), other.uuid)

        for text in ("dependency", "restore", "original request"):
            self.assertIn(text, message)
        self.assertEqual([line.split(",")[0] for line in self.files()["sims_unit.csv"].splitlines()[1:]], ["metres", "new"])
        self.assertNotIn("new", message.split("\n")[1])

        self.assert_refused(self.units("metres", "pH", "new"), 'unit_name="pH"', str(other.id))
        self.assertEqual(self.sent_keys(), ["pH"])

    def test_refused_request_writes_nothing(self):
        for status in (401, 403, 409, 422):
            with self.subTest(status=status):
                self.sims.answer = status, {"detail": f"reason {status}"}
                self.assert_refused(self.units("pH"), f"HTTP {status}", f"reason {status}")
                self.assertEqual(self.files(), {})

    def test_refusal_of_a_later_type_keeps_the_finished_type(self):
        self.allocate(self.units("pH"))
        self.make_root("repository", "general:20261230_DML_OTHER")
        self.sims.lose_connection = "before"
        with self.assertRaises(AllocationError):
            allocate("general:20261230_DML_OTHER", [Row("sample_type", type_name="Core")], approve=True)

        self.assert_refused([*self.units("pH", "Röd"), Row("sample_type", type_name="Core")], "HTTP 409")

        self.assertEqual(set(self.files()), {"sims_unit.csv"})
        self.assertEqual([line.split(",")[0] for line in self.files()["sims_unit.csv"].splitlines()[1:]], ["pH", "Röd"])

    def test_wrong_response_is_not_confirmed_or_written(self):
        self.sims.answer = 200, {"binding_set": {"binding_set_uuid": UUID_1}, "outcomes": []}
        self.assert_refused(self.units("pH"), "unexpected response")
        self.assertEqual(self.sims.paths, ["/identity/resolve"])
        self.assertEqual(self.files(), {})

    def test_failed_lookup_sends_nothing(self):
        with mock.patch.object(sead, "lookup", side_effect=AllocationError("several rows")):
            self.assert_refused(self.units("pH"), "several rows")
        self.assertEqual(self.sims.requests, [])
        self.assertEqual(self.files(), {})

    def test_wrong_row_sends_nothing(self):
        self.assert_refused([*self.units("pH"), Row("planet", name="Mars")], "planet")
        self.assert_refused(self.units("pH", " "), "unit_name")
        self.assertEqual((self.lookups, self.sims.requests), ([], []))

    def test_change_without_a_deploy_script_is_refused(self):
        for change in ("general:20261230_DML_MISSING", "other:20261230_DML_TEST"):
            self.assert_refused(self.units("pH"), change, change=change)
        for change in ("general", "general:", ":x", "general:../deploy/20261230_DML_TEST", "../repository/general:20261230_DML_TEST", "a:b:c"):
            with self.subTest(change=change):
                self.assert_refused(self.units("pH"), "<project>:<change>", change=change)
        self.assertEqual(self.lookups, [])

    def test_damaged_result_file_is_refused(self):
        line = f"pH,1,{UUID_1},insert,{UUID_2}\n"
        contents = {
            "header": "name,id,uuid,status,binding_set_uuid\n" + line,
            "empty": "",
            "merge conflict": self.HEADER + "<<<<<<< HEAD\n" + line,
            "same key twice": self.HEADER + line + line,
            "ID": self.HEADER + line.replace(",1,", ",x,"),
            "UUID": self.HEADER + line.replace(UUID_1, "x"),
            "status": self.HEADER + line.replace("insert", "new"),
            "key": self.HEADER + line.replace("pH", ""),
        }
        self.folder().mkdir()
        for name, content in contents.items():
            with self.subTest(name):
                (self.folder() / "sims_unit.csv").write_text(content, encoding="utf-8")
                self.assert_refused(self.units("new"), "sims_unit.csv")
        self.assertEqual((self.lookups, self.sims.requests), ([], []))


class InterruptionTest(AllocateTestCase):
    """The request has two entity types. Units are first, so they are finished before the sample type is sent."""

    def setUp(self):
        super().setUp()
        self.rows = [*self.units("pH", "Röd"), Row("sample_type", type_name="Core")]

    def assert_repeated_request_completes(self, *finished):
        """Repeats the request without any other action. Only the files of the finished types may exist before that."""
        before = self.files()
        self.assertEqual(set(before), set(finished))
        issued = {number for _, number, _ in self.sims.issued.values()}

        ids = self.allocate(self.rows)

        self.assertLessEqual(issued, {identity.id for identity in ids.values()})
        self.assertEqual(len(self.sims.issued), 3)
        self.assertEqual({identity.status for identity in ids.values()}, {"insert"})
        self.assertEqual({name: len(text.splitlines()) for name, text in self.files().items()}, {"sims_unit.csv": 3, "sims_sample_type.csv": 2})
        for name, text in before.items():
            self.assertEqual(self.files()[name], text)

    def test_request_that_stops_after_any_step_is_completed_by_repeating_it(self):
        # Each round adds rows, so the files also have rows of earlier runs that are not committed.
        steps = ((sims, "resolve"), (sims, "confirm"), (os, "replace"))
        for last in range(1, 2 * len(steps) + 1):
            rows = [*self.units(f"unit {last}", f"other {last}"), Row("sample_type", type_name=f"type {last}")]
            done = []

            def stopping(function):
                def step(*arguments):
                    result = function(*arguments)
                    done.append(function.__name__)
                    if len(done) == last:
                        raise KeyboardInterrupt
                    return result

                return step

            with self.subTest(last=last):
                with contextlib.ExitStack() as patches:
                    for module, name in steps:
                        patches.enter_context(mock.patch.object(module, name, stopping(getattr(module, name))))
                    self.assertRaises(KeyboardInterrupt, self.allocate, rows)
                self.assertEqual(len(done), last)

                ids = self.allocate(rows)

                self.assertEqual({identity.status for identity in ids.values()}, {"insert"})
                self.assertEqual(len(self.sims.issued), 3 * last)
                self.assertEqual(len(self.files()["sims_unit.csv"].splitlines()), 1 + 2 * last)
                self.assertEqual(len(self.files()["sims_sample_type.csv"].splitlines()), 1 + last)

    def test_connection_is_lost_before_the_confirmation(self):
        self.sims.lose_connection = "before"
        self.assert_refused(self.rows, "same request")
        self.assertEqual(self.sims.confirmed, set())
        self.assert_repeated_request_completes()

    def test_connection_is_lost_after_the_confirmation(self):
        self.sims.lose_connection = "after"
        self.assert_refused(self.rows, "same request")
        self.assertEqual(len(self.sims.confirmed), 1)
        self.assert_repeated_request_completes()

    def test_connection_is_lost_at_the_second_type(self):
        self.sims.lose_connection, self.sims.good_confirmations = "after", 1
        self.assert_refused(self.rows, "same request")
        self.assertEqual(len(self.sims.confirmed), 2)
        self.assert_repeated_request_completes("sims_unit.csv")

    def test_writing_fails_after_the_confirmation(self):
        # A folder with the temporary name of the second file makes only that file fail.
        blocker = self.folder() / ".sims_sample_type.csv.tmp"
        blocker.mkdir(parents=True)
        self.assert_refused(self.rows, "same request")
        self.assertEqual(len(self.sims.confirmed), 2)
        blocker.rmdir()
        self.assert_repeated_request_completes("sims_unit.csv")

    def test_changed_request_is_refused_until_the_first_one_is_repeated(self):
        self.sims.lose_connection = "before"
        self.assert_refused(self.rows)
        changed = [*self.rows, *self.units("new")]
        self.assert_refused(changed, "HTTP 409", "interrupted")
        self.assert_repeated_request_completes()
        self.assertEqual(len(self.allocate(changed)), 4)

    def test_request_that_is_changed_after_the_confirmation_is_completed_by_the_first_one(self):
        self.sims.lose_connection = "after"
        self.assert_refused(self.rows)
        changed = [*self.rows, *self.units("new")]

        message = self.assert_refused(changed, 'unit_name="pH"', 'unit_name="Röd"', "Repeat the original request")
        self.assertNotIn("Core", message)
        self.assertNotIn("undo", message)
        added = self.allocate(self.units("new"), approve=False)
        self.allocate(self.rows)

        ids = self.allocate(changed, approve=False)
        self.assertEqual({identity.id for identity in ids.values()}, {number for _, number, _ in self.sims.issued.values()})
        self.assertEqual(ids["unit", "new"], added["unit", "new"])


class RehearsalTest(AllocateTestCase):
    TOKEN = "rehearsal-token-value"
    TOKEN_FILE = ".config/sead/sims-allocate-rehearsal-token"
    PORT_VARIABLE = "SIMS_REHEARSAL_PORT"

    def test_files_are_written_in_the_given_folder_only(self):
        copy = self.make_root("copy")

        ids = self.allocate(self.units("pH"), rehearsal=copy)

        self.assertEqual(ids["unit", "pH"].status, "insert")
        self.assertEqual(set(self.files(copy)), {"sims_unit.csv"})
        self.assertEqual(self.files(), {})
        self.assertEqual(self.lookups, [([key("unit", unit_name="pH")], True)])

    def test_normal_port_and_token_are_not_used(self):
        copy = self.make_root("copy")
        os.environ["SIMS_PORT"] = os.environ.pop("SIMS_REHEARSAL_PORT")
        self.write_token(self.TOKEN, ".config/sead/sims-allocate-token")
        self.assert_refused(self.units("pH"), "SIMS_REHEARSAL_PORT", rehearsal=copy)
        self.assertEqual(self.sims.requests, [])

    def test_folder_inside_the_repository_is_refused(self):
        inside = self.make_root("repository/tmp/copy")
        link = self.home.parent / "link"
        link.symlink_to(inside)
        for folder in (self.root, str(inside), link):
            with self.subTest(folder=folder):
                self.assert_refused(self.units("pH"), "repository", rehearsal=folder)

        # A folder outside the repository, whose project is a link into it.
        outside = self.home.parent / "outside"
        outside.mkdir()
        (outside / "general").symlink_to(self.root / "general")
        self.assert_refused(self.units("pH"), "repository", rehearsal=outside)
        self.assertEqual((self.lookups, self.sims.requests), ([], []))


class CommandTest(AllocateTestCase):
    ROWS = "entity_type,type_name,unit_name\nsample_type,Core,\nunit,,pH\nunit,,Röd\n"

    def run_main(self, *arguments, rows=ROWS):
        """Runs the command in this process. Returns the exit code, the output and the error output."""
        path = self.home.parent / "rows.csv"
        path.write_text(rows, encoding="utf-8")
        out, err = io.StringIO(), io.StringIO()
        with contextlib.redirect_stdout(out), contextlib.redirect_stderr(err):
            try:
                status = cli.main([self.CHANGE, str(path), *arguments])
            except SystemExit as stop:
                status = stop.code
        self.assertNotIn(self.TOKEN, out.getvalue() + err.getvalue() + "".join(self.files().values()))
        return status, out.getvalue(), err.getvalue()

    def test_rows_are_printed_with_their_values(self):
        self.in_sead[key("sample_type", type_name="Core")] = keys.Identity(1, UUID_1, "existing")

        status, out, err = self.run_main("--yes")

        self.assertEqual((status, err), (0, ""))
        ph = self.allocate(self.units("pH"))["unit", "pH"]
        self.assertEqual(out.splitlines()[:2], [f"existing\t1\t{UUID_1}\tsample_type\tCore", f"insert\t{ph.id}\t{ph.uuid}\tunit\tpH"])
        self.assertEqual(len(out.splitlines()), 3)

    def test_command_and_python_write_the_same_files(self):
        status, _, _ = self.run_main("--yes")
        self.assertEqual(status, 0)
        written = self.files()

        # The same request gives the same answer from SIMS, so the files can be compared after removing them.
        for path in self.folder().iterdir():
            path.unlink()
        self.allocate([Row("sample_type", type_name="Core"), *self.units("pH", "Röd")])

        self.assertEqual(self.files(), written)
        self.assertEqual(len(self.sims.runs), 2)

    def test_error_gives_exit_code_1(self):
        status, out, err = self.run_main()
        self.assertEqual((status, out), (1, ""))
        self.assertIn("3 row(s) need a new ID", err)
        self.assertEqual(self.sims.requests, [])

        self.sims.answer = 401, {"detail": "A valid bearer token is required"}
        status, _, err = self.run_main("--yes")
        self.assertEqual(status, 1)
        self.assertIn("HTTP 401", err)

    def test_value_in_a_column_of_another_type_is_refused(self):
        status, _, err = self.run_main("--yes", rows="entity_type,type_name,unit_name\nunit,Core,pH\n")
        self.assertEqual(status, 1)
        self.assertIn("type_name", err)

    def test_file_in_another_form_is_refused(self):
        for rows, text in (
            ("type,unit_name\nunit,pH\n", "entity_type"),
            ("", "entity_type"),
            ("entity_type,unit_name\nunit,pH,7\n", "line 2"),
            ("entity_type,unit_name\nunit\n", "unit_name"),
        ):
            with self.subTest(rows=rows):
                status, _, err = self.run_main("--yes", rows=rows)
                self.assertEqual(status, 1)
                self.assertIn(text, err)
        self.assertEqual(self.sims.requests, [])

    def test_file_with_a_byte_order_mark_is_accepted(self):
        status, _, err = self.run_main("--yes", rows="\ufeffentity_type,unit_name\nunit,pH\n")
        self.assertEqual((status, err), (0, ""))

    def test_wrong_arguments_give_exit_code_2(self):
        self.assertEqual(self.run_main("--port", "1")[0], 2)
        self.assertEqual(self.run_main("--ye")[0], 2)
        with contextlib.redirect_stderr(io.StringIO()) as err, self.assertRaises(SystemExit) as stop:
            cli.main([self.CHANGE, str(self.home / "missing.csv")])
        self.assertEqual(stop.exception.code, 2)
        self.assertIn("missing.csv", err.getvalue())

    def test_script_in_a_rehearsal(self):
        copy = self.make_root("copy")
        os.environ["SIMS_REHEARSAL_PORT"] = os.environ.pop("SIMS_PORT")
        self.write_token(self.TOKEN, ".config/sead/sims-allocate-rehearsal-token")
        tools = self.home / "tools"
        tools.mkdir()
        psql = tools / "psql"
        psql.write_text(
            f"#!{sys.executable}\n"
            "import sys\n"
            "tracked = 'tbl_tracked_entity_types' in sys.stdin.read()\n"
            f"sys.stdout.write({FakePsql.UNIT_TABLE!r} if tracked else 'n,id,uuid\\n1,1,{UUID_1}\\n')\n"
        )
        psql.chmod(0o755)
        rows = self.home / "rows.csv"
        rows.write_text("entity_type,unit_name\nunit,pH\nunit,metres\n", encoding="utf-8")
        command = [str(REPOSITORY / "bin/sims-allocate"), self.CHANGE, str(rows), "--rehearsal", str(copy)]
        environment = {**os.environ, "PATH": f"{tools}{os.pathsep}{os.environ['PATH']}", "PGDATABASE": "sead_staging_copy"}

        refused = subprocess.run(command, env=environment, capture_output=True, encoding="utf-8", check=False)
        self.assertEqual((refused.returncode, refused.stdout, self.files(copy)), (1, "", {}))
        self.assertIn("1 row(s) need a new ID", refused.stderr)

        done = subprocess.run([*command, "--yes"], env=environment, capture_output=True, encoding="utf-8", check=False)
        self.assertEqual(done.returncode, 0, done.stderr)
        self.assertIn("database sead_staging_copy", done.stderr)
        self.assertEqual([line.split("\t")[0] for line in done.stdout.splitlines()], ["insert", "existing"])
        self.assertEqual(set(self.files(copy)), {"sims_unit.csv"})
        self.assertNotIn(self.TOKEN, refused.stderr + done.stderr + done.stdout + self.files(copy)["sims_unit.csv"])


if __name__ == "__main__":
    unittest.main()
