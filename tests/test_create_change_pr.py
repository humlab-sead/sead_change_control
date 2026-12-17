"""Tests for bin/workflow/create_change_pr.py. No GitHub access is needed."""

import importlib.util
import sys
import unittest
from pathlib import Path

SCRIPT = Path(__file__).resolve().parents[1] / "bin" / "workflow" / "create_change_pr.py"
spec = importlib.util.spec_from_file_location("create_change_pr", SCRIPT)
workflow = importlib.util.module_from_spec(spec)
sys.modules[spec.name] = workflow
spec.loader.exec_module(workflow)


class CreateChangePullRequestTest(unittest.TestCase):
    def test_builds_conventional_commit_subject(self):
        self.assertEqual(
            workflow.commit_subject_line("fix", "bin", "validate branch arguments"),
            "fix(bin): validate branch arguments",
        )

    def test_rejects_non_specific_paths(self):
        for paths in ([], ["."], ["-A"]):
            with self.subTest(paths=paths), self.assertRaises(workflow.WorkflowError):
                workflow.resolve_paths(paths)

    def test_parses_closing_issues_once(self):
        self.assertEqual(workflow.parse_closing_issues(["12", "#12", "34"]), [12, 34])

    def test_rejects_invalid_closing_issue(self):
        with self.assertRaisesRegex(workflow.WorkflowError, "expects an issue number"):
            workflow.parse_closing_issues(["owner/repo#12"])

    def test_renders_target_repository_pr_body(self):
        body = workflow.render_body(
            summary="Add workflow commands.",
            files=["bin/workflow/create_change_pr.py"],
            validation=["python3 -m unittest discover -s tests: passed"],
            closing_issues=[12],
        )
        self.assertIn("Files changed:", body)
        self.assertIn("`bin/workflow/create_change_pr.py`", body)
        self.assertIn("Closes #12", body)
        self.assertIn("python3 -m unittest discover -s tests: passed", body)
        self.assertNotIn("User-facing release note", body)


if __name__ == "__main__":
    unittest.main()
