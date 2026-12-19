"""Tests for change-request headers without GitHub or database access."""

import os
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path

REPO = Path(__file__).resolve().parents[1]
CHANGE = "20261219_DML_ADD_DATING_SAMPLE_TYPE"
ISSUE = "https://github.com/humlab-sead/sead_change_control/issues/461"
NOTE = "Add new `dating sample` sample type"
NATIVE_SQITCH = Path("/usr/bin/sqitch")


class ChangeRequestHeaderTest(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.root = Path(folder.name)
        (self.root / "bin").mkdir()
        (self.root / "commands").mkdir()
        (self.root / "general" / "deploy").mkdir(parents=True)
        (self.root / "home").mkdir()
        for name in ("add-change-request", "update-cr-header", "utility.sh"):
            shutil.copy(REPO / "bin" / name, self.root / "bin" / name)
        shutil.copytree(REPO / ".sqitch" / "templates", self.root / ".sqitch" / "templates")
        (self.root / "sqitch.conf").write_text("[core]\nengine = pg\n", encoding="utf-8")
        (self.root / "general" / "sqitch.plan").write_text("%syntax-version=1.0.0\n%project=general\n", encoding="utf-8")
        gh = self.root / "commands" / "gh"
        gh.write_text("#!/bin/sh\nexit 0\n", encoding="utf-8")
        gh.chmod(0o755)
        self.env = {
            "HOME": str(self.root / "home"),
            "PATH": f"{self.root / 'commands'}:/usr/bin:/bin",
            "SQITCH_FULLNAME": "Test Author",
            "SQITCH_EMAIL": "test@example.org",
        }

    def run_script(self, name, *args):
        return subprocess.run(
            ["bash", str(self.root / "bin" / name), *args],
            cwd=self.root,
            env=self.env,
            capture_output=True,
            text=True,
            check=False,
        )

    def prepare_existing_change(self, sql):
        plan = self.root / "general" / "sqitch.plan"
        with plan.open("a", encoding="utf-8") as file:
            file.write(f"\n{CHANGE} 2026-12-19T00:00:00Z Test Author <test@example.org> # {ISSUE}: {NOTE}\n")
        deploy = self.root / "general" / "deploy" / f"{CHANGE}.sql"
        deploy.write_text(sql, encoding="utf-8")
        return deploy

    @unittest.skipUnless(NATIVE_SQITCH.exists(), "Native Sqitch is not installed")
    def test_add_uses_repository_templates_without_user_templates(self):
        (self.root / "commands" / "sqitch").symlink_to(NATIVE_SQITCH)
        result = self.run_script(
            "add-change-request", "--project", "general", "--change", CHANGE, "--note", NOTE, "--issue-id", "461"
        )

        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        deploy = (self.root / "general" / "deploy" / f"{CHANGE}.sql").read_text(encoding="utf-8")
        header, separator, body = deploy.partition("*/")
        self.assertEqual(separator, "*/")
        self.assertTrue(header.startswith(f"-- Deploy general: {CHANGE}\n\n/*"))
        self.assertIn("  Author        Test Author", header)
        self.assertIn("  Date          2026-12-19", header)
        self.assertIn(f"  Description   {NOTE}", header)
        self.assertIn(f"  Issue         {ISSUE}", header)
        self.assertIn("  Idempotent    Yes", header)
        self.assertIn("  Notes", header)
        self.assertIn("begin;", body.lower())
        for kind in ("revert", "verify"):
            script = (self.root / "general" / kind / f"{CHANGE}.sql").read_text(encoding="utf-8")
            self.assertIn("  Author        Test Author", script.partition("*/")[0])

    def test_updates_only_existing_header_and_is_idempotent(self):
        body = "\n\nselect\n  Description from metadata;\n"
        deploy = self.prepare_existing_change(
            f"-- Deploy general: {CHANGE}\n\n"
            "/**********\n"
            "  Author        Test Author\n"
            "  Date          old\n"
            "  Description   old\n"
            "**********/" + body
        )
        result = self.run_script("update-cr-header", "--project", "general", "--change", CHANGE)

        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        first = deploy.read_text(encoding="utf-8")
        header, separator, actual_body = first.partition("*/")
        self.assertEqual(separator, "*/")
        self.assertEqual(actual_body, body)
        self.assertIn(f"  Description   {NOTE}", header)
        self.assertIn(f"  Issue         {ISSUE}", header)
        self.assertIn("  Date          2026-12-19", header)

        result = self.run_script("update-cr-header", "--project", "general", "--change", CHANGE)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertEqual(deploy.read_text(encoding="utf-8"), first)

    def test_refuses_a_file_without_a_metadata_header(self):
        original = (
            f"-- Deploy general: {CHANGE}\n\nBEGIN;\n\n-- XXX Add DDLs here.\n"
            f"  Date          2026-12-19\n  Issue         {ISSUE}\n  Description   {NOTE}\nCOMMIT;\n"
        )
        deploy = self.prepare_existing_change(original)
        result = self.run_script("update-cr-header", "--project", "general", "--change", CHANGE)

        self.assertNotEqual(result.returncode, 0)
        self.assertIn("header", result.stderr.lower())
        self.assertEqual(deploy.read_text(encoding="utf-8"), original)

    def test_refuses_a_single_line_comment_without_changing_sql(self):
        original = f"-- Deploy general: {CHANGE}\n\n/* not a header */\nselect 1;\n"
        deploy = self.prepare_existing_change(original)
        result = self.run_script("update-cr-header", "--project", "general", "--change", CHANGE)

        self.assertNotEqual(result.returncode, 0)
        self.assertEqual(deploy.read_text(encoding="utf-8"), original)

    def test_add_refuses_a_generated_file_without_a_header(self):
        sqitch = self.root / "commands" / "sqitch"
        sqitch.write_text(
            "#!/bin/sh\n"
            f"printf '%s\\n' 'BEGIN;' 'COMMIT;' > general/deploy/{CHANGE}.sql\n"
            f"printf '%s\\n' '{CHANGE} 2026-12-19T00:00:00Z Test Author <test@example.org> # Example' "
            ">> general/sqitch.plan\n",
            encoding="utf-8",
        )
        sqitch.chmod(0o755)
        result = self.run_script("add-change-request", "--project", "general", "--change", CHANGE, "--note", NOTE)

        self.assertNotEqual(result.returncode, 0)
        self.assertIn("header", result.stderr.lower())
        self.assertEqual((self.root / "general" / "deploy" / f"{CHANGE}.sql").read_text(encoding="utf-8"), "BEGIN;\nCOMMIT;\n")


if __name__ == "__main__":
    unittest.main()
