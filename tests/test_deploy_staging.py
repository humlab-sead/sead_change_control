"""Tests for bin/deploy-staging. No database is needed.

The script runs in a temporary copy of the repository layout. Stand-ins for git, psql,
pg_dump and sqitch come first on PATH and write their arguments to calls.log.
"""

import gzip
import os
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path

REPO = Path(__file__).resolve().parents[1]

# psql answers "does the database exist" from the file db_exists, which a "create database" command creates.
STUBS = {
    "git": "exit 0\n",
    "psql": """
echo "psql $*" >> "$STUB_DIR/calls.log"
case "$*" in
    *"select 1 from pg_database"*) [ -f "$STUB_DIR/db_exists" ] && echo 1 ;;
    *"create database"*) touch "$STUB_DIR/db_exists" ;;
    *--command*) ;;
    *) cat >> "$STUB_DIR/restored.sql" ;;
esac
exit 0
""",
    "pg_dump": """
echo "pg_dump $*" >> "$STUB_DIR/calls.log"
[ -f "$STUB_DIR/pg_dump_fails" ] && exit 1
while [ $# -gt 0 ]; do
    [ "$1" == "-f" ] && echo "-- dump" > "$2"
    shift
done
exit 0
""",
    "sqitch": """
echo "sqitch $*" >> "$STUB_DIR/calls.log"
[ "$1" == "status" ] && cat "$STUB_DIR/status.txt"
exit 0
""",
}

PLAN = """%syntax-version=1.0.0
%project=general
%uri=https://github.com/humlab-sead/general

20260101_DML_FIRST 2026-01-01T00:00:00Z Test <test@example.org> # First
@2026.10 2026-10-01T00:00:00Z Test <test@example.org> # October
20261201_DML_SECOND 2026-12-01T00:00:00Z Test <test@example.org> # Second
@2026.12 2026-12-19T00:00:00Z Test <test@example.org> # December
"""

NOTHING_DEPLOYED = "# On database db:pg://u@h:1/x\nNo changes deployed\n"

DEPLOYED_TO_OCTOBER = """# On database db:pg://u@h:1/x
# Project:  general
# Change:   1234
# Name:     20260101_DML_FIRST
# Tag:      @2026.10
# Deployed: 2026-10-01 00:00:00 +0000
# By:       Test <test@example.org>
#
# Tag:
#   @2026.10 - 2026-10-01 00:00:00 +0000 - Test <test@example.org>
#
Undeployed change:
  * 20261201_DML_SECOND @2026.12
"""

# pg_dump 15 and later do not create schema public; the default starting point, made by pg_dump 11, does.
DUMP_WITHOUT_PUBLIC = "-- *not* creating schema, since initdb creates it\nALTER SCHEMA public OWNER TO sead_master;\n"
DUMP_WITH_PUBLIC = "CREATE SCHEMA public;\nALTER SCHEMA public OWNER TO postgres;\n"
DUMP_NAMING_DATABASE = (
    "DROP DATABASE IF EXISTS sead_source;\nCREATE DATABASE sead_source WITH TEMPLATE = template0;\n\\connect sead_source\n"
)


class DeployStagingTest(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.root = Path(folder.name)
        self.stub_dir = self.root / "stubs"
        for name in ("bin", "stubs", "starting_point", "general"):
            (self.root / name).mkdir()
        for name in ("deploy-staging", "utility.sh"):
            shutil.copy(REPO / "bin" / name, self.root / "bin" / name)
        for name, body in STUBS.items():
            stub = self.stub_dir / name
            stub.write_text("#!/bin/bash\n" + body, encoding="utf-8")
            stub.chmod(0o755)
        (self.root / "projects.txt").write_text("general\n", encoding="utf-8")
        (self.root / "general" / "sqitch.plan").write_text(PLAN, encoding="utf-8")
        self.write_dump("role_permissions.sql.gz", "-- permissions\n")
        self.set_status(NOTHING_DEPLOYED)

    def write_dump(self, name, sql):
        path = self.root / "starting_point" / name
        path.write_bytes(gzip.compress(sql.encode()))
        return f"./starting_point/{name}"

    def set_status(self, text):
        (self.stub_dir / "status.txt").write_text(text, encoding="utf-8")

    def deploy_staging(self, *options):
        """Runs the script and returns the finished process."""
        env = {
            "HOME": str(self.root),
            "PATH": f"{self.stub_dir}:{os.environ['PATH']}",
            "STUB_DIR": str(self.stub_dir),
        }
        return subprocess.run(
            ["bash", "bin/deploy-staging", "--host", "localhost", "--port", "1", "--user", "tester", *options],
            cwd=self.root,
            env=env,
            stdin=subprocess.DEVNULL,
            capture_output=True,
            text=True,
            check=False,
        )

    def restore(self, sql, *options):
        dump = self.write_dump("source.sql.gz", sql)
        return self.deploy_staging(
            "--create-database", "--source-type", "dump", "--source", dump, "--target-db-name", "sead_copy", *options
        )

    def calls(self, text=""):
        log = self.stub_dir / "calls.log"
        lines = log.read_text(encoding="utf-8").splitlines() if log.exists() else []
        return [line for line in lines if text in line]

    def snapshots(self):
        return sorted(path.name for path in (self.root / "starting_point").glob("sead_source_*"))

    def deployed_to(self):
        return [line.split(" --to ")[1].split()[0] for line in self.calls("sqitch deploy")]

    def test_snapshot_does_not_name_the_source_database(self):
        result = self.deploy_staging("--create-snapshot", "--source", "sead_source")
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        (call,) = self.calls("pg_dump")
        for option in ("-C", "--create", "-c", "--clean", "--if-exists"):
            self.assertNotIn(option, call.split())
        (name,) = self.snapshots()
        self.assertTrue(name.endswith(".sql.gz"), name)

    def test_snapshot_dry_run_prints_the_same_options_and_writes_nothing(self):
        result = self.deploy_staging("--create-snapshot", "--source", "sead_source", "--dry-run")
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertIn("pg_dump", result.stdout)
        self.assertNotIn("-C", result.stdout.split())
        self.assertNotIn("--if-exists", result.stdout.split())
        self.assertEqual(self.calls("pg_dump"), [])
        self.assertEqual(self.snapshots(), [])

    def test_failed_snapshot_leaves_no_archive(self):
        (self.stub_dir / "pg_dump_fails").touch()
        result = self.deploy_staging("--create-snapshot", "--source", "sead_source")
        self.assertNotEqual(result.returncode, 0)
        self.assertEqual([name for name in self.snapshots() if name.endswith(".gz")], [])

    def test_dump_that_names_its_database_is_refused_before_any_change(self):
        for line in DUMP_NAMING_DATABASE.splitlines():
            with self.subTest(line=line):
                (self.stub_dir / "db_exists").touch()
                result = self.restore(f"-- header\n{line}\n", "--deploy-to-tag", "@2026.12")
                self.assertEqual(result.returncode, 64, result.stdout + result.stderr)
                self.assertIn("new snapshot", result.stdout + result.stderr)
                self.assertEqual(self.calls("--command"), [])
                self.assertFalse((self.stub_dir / "restored.sql").exists())

    def test_missing_dump_is_refused_before_any_change(self):
        (self.stub_dir / "db_exists").touch()
        result = self.deploy_staging(
            "--create-database", "--source-type", "dump", "--source", "./starting_point/none.sql.gz",
            "--target-db-name", "sead_copy", "--deploy-to-tag", "@2026.12",
        )  # fmt: skip
        self.assertNotEqual(result.returncode, 0)
        self.assertEqual(self.calls("--command"), [])

    def test_public_is_kept_when_the_dump_does_not_create_it(self):
        result = self.restore(DUMP_WITHOUT_PUBLIC, "--deploy-starting-point")
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertEqual(self.calls("drop schema"), [])
        restored = (self.stub_dir / "restored.sql").read_text(encoding="utf-8")
        self.assertEqual(restored, DUMP_WITHOUT_PUBLIC + "-- permissions\n")

    def test_public_is_dropped_before_the_restore_when_the_dump_creates_it(self):
        result = self.restore(DUMP_WITH_PUBLIC, "--deploy-starting-point")
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        (drop,) = self.calls("drop schema")
        self.assertIn("--dbname=sead_copy", drop)
        calls = self.calls()
        restores = [i for i, call in enumerate(calls) if call.startswith("psql -v") and "--command" not in call]
        self.assertEqual(len(restores), 2)
        self.assertLess(calls.index(drop), restores[0])

    def test_public_is_dropped_when_the_dump_has_windows_line_endings(self):
        # starting_point/sead_master_9_public.sql.gz has them.
        result = self.restore(DUMP_WITH_PUBLIC.replace("\n", "\r\n"), "--deploy-starting-point")
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertEqual(len(self.calls("drop schema")), 1)

    def test_deploy_on_a_dump_skips_tags_it_already_records(self):
        self.set_status(DEPLOYED_TO_OCTOBER)
        result = self.restore(DUMP_WITHOUT_PUBLIC, "--deploy-to-tag", "@2026.12")
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertEqual(self.deployed_to(), ["@2026.12"])

    def test_empty_database_gets_every_tag_in_order(self):
        result = self.deploy_staging(
            "--create-database", "--source-type", "empty", "--target-db-name", "sead_new", "--deploy-to-tag", "@2026.12"
        )
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertEqual(self.deployed_to(), ["@2026.10", "@2026.12"])


if __name__ == "__main__":
    unittest.main()
