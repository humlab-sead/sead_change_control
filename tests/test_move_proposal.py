"""Tests for the script bundled with the move-proposal skill, using this repository's index layout.

The script is the same as in sead_shape_shifter, which has the full test suite.
"""

import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

SCRIPT = Path(__file__).resolve().parents[1] / ".agents/skills/move-proposal/scripts/move_proposal.py"

HEADER = "# Proposals\n\n| Proposal | Status | Decision summary |\n| --- | --- | --- |\n"
INDEX = HEADER + "| [Topic](./TOPIC.md) | Approved | Do the thing. |\n"
TOPIC = "# Topic\n\n## Status\n\n- Approved\n- Goal: do it\n\n## Summary\n\nSee [guide](../GUIDE.md).\n"


class MoveProposalTest(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.repo = Path(folder.name)
        self.proposals = self.repo / "docs/proposals"
        self.proposals.mkdir(parents=True)
        (self.repo / "docs/GUIDE.md").write_text("[topic](proposals/TOPIC.md)\n", encoding="utf-8")
        (self.proposals / "README.md").write_text(INDEX, encoding="utf-8")
        (self.proposals / "TOPIC.md").write_text(TOPIC, encoding="utf-8")
        self.git("init", "-q", "-b", "dev")
        self.git("config", "user.email", "test@example.org")
        self.git("config", "user.name", "Test")
        self.git("config", "core.hooksPath", "/dev/null")
        self.git("add", ".")
        self.git("commit", "-q", "-m", "start")

    def git(self, *args):
        return subprocess.run(["git", "-C", str(self.repo), *args], check=True, capture_output=True, text=True).stdout.strip()

    def move(self, *args, stdin=""):
        command = [sys.executable, str(SCRIPT), *args, "--new-branch-on", "dev"]
        return subprocess.run(command, cwd=self.repo, input=stdin, capture_output=True, text=True, check=False)

    def test_preview_changes_nothing(self):
        result = self.move("TOPIC", "done")

        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("new branch chore/move-topic-to-done", result.stdout)
        self.assertEqual(self.git("status", "--porcelain"), "")
        self.assertEqual(self.git("branch", "--show-current"), "dev")

    def test_done_and_archive_remove_the_index_row_and_leave_dev_unchanged(self):
        for destination in ("done", "archive"):
            with self.subTest(destination=destination):
                self.git("switch", "-q", "dev")
                before = self.git("rev-parse", "dev")

                result = self.move("TOPIC", destination, "--apply", "--status-stdin", stdin="- Finished\n")

                self.assertEqual(result.returncode, 0, result.stderr)
                text = (self.proposals / destination / "TOPIC.md").read_text(encoding="utf-8")
                self.assertIn("- Finished\n- Goal: do it", text)
                self.assertIn("[guide](../../GUIDE.md)", text)
                self.assertEqual((self.proposals / "README.md").read_text(encoding="utf-8"), HEADER)
                self.assertEqual((self.repo / "docs/GUIDE.md").read_text(encoding="utf-8"), f"[topic](proposals/{destination}/TOPIC.md)\n")
                self.assertEqual(self.git("rev-parse", "dev"), before)
                self.assertEqual(self.git("branch", "--show-current"), f"chore/move-topic-to-{destination}")

    def test_on_hold_keeps_the_index_row_with_the_new_status(self):
        result = self.move("TOPIC", "onhold", "--apply", "--status-stdin", stdin="- On hold; no time\n")

        self.assertEqual(result.returncode, 0, result.stderr)
        index = (self.proposals / "README.md").read_text(encoding="utf-8")
        self.assertIn("| [Topic](./onhold/TOPIC.md) | On hold; no time | Do the thing. |\n", index)


if __name__ == "__main__":
    unittest.main()
