#!/usr/bin/env python3
"""Open and merge a change pull request from uncommitted work.

This runs the repeatable part of the repository pull request workflow:

1. create a branch from the current checkout,
2. stage only the paths named on the command line,
3. commit with a Conventional Commit message,
4. push the branch and open a pull request,
5. optionally merge the pull request.

The script never runs ``git add .``, so unrelated work stays uncommitted. Pull
requests into ``staging`` and ``main`` are promotions; this script refuses those
targets and points at the promotion workflow instead.

Example::

    python3 bin/workflow/create_change_pr.py \\
        --type chore \\
        --scope bin \\
        --subject "add pull request workflow" \\
        --path bin/workflow/create_change_pr.py \\
        --dry-run
"""

from __future__ import annotations

import argparse
import re
import shutil
import subprocess
import sys
import tempfile
from dataclasses import dataclass, field
from pathlib import Path
from typing import Sequence

REPO_ROOT = Path(__file__).resolve().parents[2]

DEFAULT_BASE_BRANCH = "dev"
PROMOTION_BASE_BRANCHES = frozenset({"staging", "main"})
MAX_SUBJECT_LENGTH = 72
COMMIT_TYPES = frozenset({"feat", "fix", "docs", "style", "refactor", "perf", "test", "build", "ci", "chore", "revert"})

# Paths that would stage an arbitrary amount of unrelated work.
BLANKET_PATHS = frozenset({".", "./", "*", ":/", "-A"})

FALLBACK_VALIDATION = "Not verified: no validation evidence supplied."

PR_URL_PATTERN = re.compile(r"/pull/(\d+)")

# `--closes` accepts a bare number or a `#`-prefixed one, and nothing else.
CLOSING_ISSUE_PATTERN = re.compile(r"^#?(?P<number>[1-9][0-9]*)$")

# `<type>(<scope>): <description>`, with an optional `!` marking a breaking change.
CONVENTIONAL_SUBJECT_PATTERN = re.compile(r"^(?P<type>[a-z]+)(?:\((?P<scope>[^)]+)\))?(?P<breaking>!)?: (?P<description>.+)$")

class WorkflowError(RuntimeError):
    """Reports a repository state or argument problem that stops the workflow."""


def commit_subject_line(commit_type: str, scope: str | None, subject: str) -> str:
    """Return the Conventional Commit subject line, or raise for an invalid subject."""
    normalized = subject.strip()
    if not normalized:
        raise WorkflowError("Commit subject is empty.")
    prefix = f"{commit_type}({scope}): " if scope else f"{commit_type}: "
    return validate_subject_line(f"{prefix}{normalized}")


def validate_subject_line(line: str) -> str:
    """Return a fully composed Conventional Commit subject line, or raise for a rule violation.

    Both a hand-written subject and a generated one pass through this check, so the
    repository rules apply the same way whichever source produced the line.
    """
    normalized = line.strip()
    if not normalized:
        raise WorkflowError("Commit subject is empty.")
    if "\n" in normalized:
        raise WorkflowError(f"Commit subject must be a single line, received {len(normalized.splitlines())} lines.")
    if len(normalized) > MAX_SUBJECT_LENGTH:
        raise WorkflowError(f"Commit subject line is {len(normalized)} characters; the limit is {MAX_SUBJECT_LENGTH}.")
    match = CONVENTIONAL_SUBJECT_PATTERN.match(normalized)
    if match is None:
        raise WorkflowError(f"Commit subject is not `<type>(<scope>): <description>` with an optional `!`: {normalized!r}")
    if match.group("type") not in COMMIT_TYPES:
        raise WorkflowError(f"Unknown commit type {match.group('type')!r}; use one of: {', '.join(sorted(COMMIT_TYPES))}.")
    description = match.group("description")
    if description.endswith("."):
        raise WorkflowError(f"Commit subject must not end with a period: {normalized!r}")
    if description[:1].isupper():
        raise WorkflowError(f"Commit subject must start lowercase: {description!r}")
    return normalized


def branch_name_for(commit_type: str, subject: str) -> str:
    """Return a branch name of the form `<type>/<slug>` for the supplied subject."""
    slug = re.sub(r"[^a-z0-9]+", "-", subject.lower()).strip("-")
    words = [word for word in slug.split("-") if word][:6]
    return f"{commit_type}/{'-'.join(words) or 'change'}"


def render_closing_lines(closing_issues: Sequence[int]) -> str:
    """Return one `Closes #<issue>` line per issue, or an empty string when there are none."""
    return "\n".join(f"Closes #{number}" for number in closing_issues)


def parse_closing_issues(values: Sequence[str] | None) -> list[int]:
    """Return the issue numbers named by `--closes`, in order and without duplicates.

    Accepts `695` and `#695`. Anything else is rejected, because a malformed value would
    otherwise reach the pull request body as text that GitHub ignores.
    """
    numbers: list[int] = []
    for value in values or ():
        match = CLOSING_ISSUE_PATTERN.match(value.strip())
        if match is None:
            raise WorkflowError(f"--closes expects an issue number such as 695 or #695; received {value!r}.")
        numbers.append(int(match.group("number")))
    return list(dict.fromkeys(numbers))


def render_body(
    *,
    summary: str,
    files: Sequence[str],
    validation: Sequence[str],
    closing_issues: Sequence[int] = (),
) -> str:
    """Return a pull request body with the summary, changed paths, and validation evidence."""
    file_lines = "\n".join(f"- `{name}`" for name in files) or "- None recorded."
    validation_lines = "\n".join(f"- {item}" for item in validation) or f"- {FALLBACK_VALIDATION}"
    closing_block = f"\n\n{render_closing_lines(closing_issues)}" if closing_issues else ""
    return (
        f"## Summary\n\n{summary}\n\nFiles changed:\n\n{file_lines}{closing_block}\n\n"
        f"## Validation\n\n{validation_lines}\n"
    )


def compose_validation(custom: Sequence[str] | None) -> list[str]:
    """Return the supplied validation lines or a warning that validation was not recorded."""
    return list(custom or []) or [FALLBACK_VALIDATION]


def ensure_specific_paths(paths: Sequence[str]) -> None:
    """Reject an empty path list and paths that would stage the whole tree."""
    if not paths:
        raise WorkflowError("Pass at least one --path to choose the changes to stage.")
    for path in paths:
        if path.strip() in BLANKET_PATHS:
            raise WorkflowError(f"Refusing blanket path {path!r}; pass specific file or directory paths.")


def resolve_paths(paths: Sequence[str] | None) -> list[str]:
    """Return the named paths to stage."""
    named = list(paths or [])
    ensure_specific_paths(named)
    return named


class CommandRunner:
    """Run repository commands, printing instead of executing changing ones during a dry run."""

    def __init__(self, *, dry_run: bool) -> None:
        self.dry_run = dry_run

    def read(self, command: Sequence[str]) -> str:
        """Run a read-only command and return its trimmed standard output."""
        return self.read_raw(command).strip()

    def read_raw(self, command: Sequence[str]) -> str:
        """Run a read-only command and return its standard output unchanged.

        Callers that parse NUL-separated output keep leading spaces, because the first
        status entry may begin with the worktree status column.
        """
        result = subprocess.run(list(command), cwd=REPO_ROOT, text=True, capture_output=True, check=False)
        if result.returncode != 0:
            detail = (result.stderr or result.stdout or "").strip()
            raise WorkflowError(f"Command failed: {' '.join(command)}\n{detail}")
        return result.stdout

    def change(self, command: Sequence[str]) -> str:
        """Run a command that changes local or remote state, or print it during a dry run."""
        if self.dry_run:
            print(f"[dry-run] {' '.join(command)}")
            return ""
        return self.read(command)


@dataclass
class Plan:
    """Everything the workflow needs after validation, before any change is made."""

    runner: CommandRunner
    base: str
    branch: str
    message: str
    subject: str
    files: list[str] = field(default_factory=list)
    paths: list[str] = field(default_factory=list)
    body: str = ""
    merge_method: str = "merge"
    merge: bool = True
    keep_branch: bool = False
    closing_issues: list[int] = field(default_factory=list)


def commit_command(plan: Plan) -> list[str]:
    """Return the commit command, repeating the closing references in the commit message.

    The pull request targets `dev`, which is not the default branch, so the body reference does
    not close anything by itself. The commit message carries the same keywords, which close the
    issues when the commit reaches `main` through promotion.
    """
    command = ["git", "commit", "-m", plan.message]
    if plan.closing_issues:
        command.extend(["-m", render_closing_lines(plan.closing_issues)])
    return command


def pending_paths(runner: CommandRunner, paths: Sequence[str]) -> list[str]:
    """Return the changed file names under the supplied paths, or under the whole tree."""
    command = ["git", "status", "--porcelain=v1", "-z"]
    if paths:
        command.extend(["--", *paths])
    output = runner.read_raw(command)
    entries = [entry for entry in output.split("\0") if entry]
    names: list[str] = []
    index = 0
    while index < len(entries):
        entry = entries[index]
        status, name = entry[:2], entry[3:]
        if status.strip() in {"R", "C"} and index + 1 < len(entries):
            index += 1
        names.append(name)
        index += 1
    return names


def branch_exists(branch: str) -> bool:
    """Return True when the branch exists locally or on origin."""
    local = subprocess.run(
        ["git", "rev-parse", "--verify", "--quiet", f"refs/heads/{branch}"],
        cwd=REPO_ROOT,
        capture_output=True,
        text=True,
        check=False,
    )
    if local.returncode == 0:
        return True
    remote = subprocess.run(
        ["git", "ls-remote", "--exit-code", "--heads", "origin", branch],
        cwd=REPO_ROOT,
        capture_output=True,
        text=True,
        check=False,
    )
    return remote.returncode == 0


def build_plan(args: argparse.Namespace) -> Plan:
    """Validate the request and return the steps to run, without changing anything."""
    for command in ("git", "gh"):
        if shutil.which(command) is None:
            raise WorkflowError(f"Required command not found: {command}")

    paths = resolve_paths(args.paths)
    closing_issues = parse_closing_issues(args.closes)
    base = args.base.strip()
    if base in PROMOTION_BASE_BRANCHES:
        raise WorkflowError(
            f"Pull requests into {base!r} are promotions, not change pull requests. "
            "For dev into staging, use bin/workflow/promote_dev_to_staging.sh instead."
        )

    runner = CommandRunner(dry_run=args.dry_run)
    runner.read(["git", "rev-parse", "--git-dir"])
    runner.read(["gh", "auth", "status"])

    current = runner.read(["git", "branch", "--show-current"])
    if current != base:
        raise WorkflowError(f"Check out {base} first; the current branch is {current or '(detached HEAD)'}.")

    staged = runner.read(["git", "diff", "--cached", "--name-only"])
    if staged:
        raise WorkflowError("The index already holds staged changes; commit or unstage them first.")

    files = pending_paths(runner, paths)
    if not files:
        raise WorkflowError(f"No pending changes in {', '.join(paths)}.")

    message = commit_subject_line(args.commit_type, args.scope, args.subject)
    subject = message
    breakdown = CONVENTIONAL_SUBJECT_PATTERN.match(message)
    assert breakdown is not None  # validate_subject_line rejected anything else
    branch = args.branch or branch_name_for(breakdown.group("type"), breakdown.group("description"))
    if branch_exists(branch):
        raise WorkflowError(f"Branch {branch!r} already exists locally or on origin; pass --branch to choose another name.")

    body = render_body(
        summary=args.summary or subject,
        files=files,
        validation=compose_validation(args.validation),
        closing_issues=closing_issues,
    )
    return Plan(
        runner=runner,
        base=base,
        branch=branch,
        message=subject,
        subject=subject,
        files=files,
        paths=paths,
        body=body,
        merge_method=args.merge_method,
        merge=not args.no_merge,
        keep_branch=args.keep_branch,
        closing_issues=closing_issues,
    )


def print_plan(plan: Plan) -> None:
    """Print the steps the workflow would run."""
    print(f"Base branch : {plan.base}")
    print(f"New branch  : {plan.branch}")
    print(f"Commit      : {plan.message}")
    for line in render_closing_lines(plan.closing_issues).splitlines():
        print(f"  {line}")
    print(f"Files       : {len(plan.files)}")
    for name in plan.files:
        print(f"  {name}")
    print(f"Merge       : {plan.merge_method if plan.merge else 'no'}")
    print()
    print("Pull request body:")
    print("-" * 60)
    print(plan.body)
    print("-" * 60)
    print("Planned commands:")
    print(f"  git switch -c {plan.branch}")
    print(f"  git add -- {' '.join(plan.paths)}")
    print(f"  git commit -m {plan.message!r}" + (" -m 'Closes #...'" if plan.closing_issues else ""))
    print(f"  git push -u origin {plan.branch}")
    print(f"  gh pr create --base {plan.base} --head {plan.branch} --title {plan.subject!r}")
    if plan.merge:
        print(f"  gh pr merge <pr> --{plan.merge_method}" + ("" if plan.keep_branch else " --delete-branch"))
        for line in merge_followup(base=plan.base, branch=plan.branch, keep_branch=plan.keep_branch):
            print(f"  -> {line}")


def create_pull_request(plan: Plan) -> int:
    """Create the pull request and return its number."""
    temporary_directory = REPO_ROOT / "tmp"
    temporary_directory.mkdir(exist_ok=True)
    with tempfile.NamedTemporaryFile("w", suffix=".md", prefix="change-pr-", dir=temporary_directory, delete=False) as handle:
        handle.write(plan.body)
        body_path = Path(handle.name)
    try:
        url = plan.runner.change(
            [
                "gh",
                "pr",
                "create",
                "--base",
                plan.base,
                "--head",
                plan.branch,
                "--title",
                plan.subject,
                "--body-file",
                str(body_path),
            ]
        )
    finally:
        body_path.unlink(missing_ok=True)
    match = PR_URL_PATTERN.search(url)
    if match is None:
        raise WorkflowError(f"Could not read a pull request number from gh output: {url!r}")
    return int(match.group(1))


def merge_followup(*, base: str, branch: str, keep_branch: bool) -> list[str]:
    """Return the instructions that match the checkout state left after merging.

    ``gh pr merge --delete-branch`` switches the checkout to the pull request base branch,
    runs ``git pull --ff-only``, and deletes the local head branch. Without that flag the
    checkout stays on the head branch, so the caller has to switch back.
    """
    if keep_branch:
        return [
            f"Still on {branch}; gh did not switch branches because --keep-branch was used.",
            f"Next: git switch {base} && git pull --ff-only",
        ]
    return [f"gh switched to {base}, pulled with --ff-only, and deleted {branch}."]


def ensure_no_new_changes(plan: Plan) -> None:
    """Fail when the pending set changed after the plan was built.

    The pull request body lists the files that were pending during validation, so a file that
    appeared later, such as generated output, must not be committed behind a body that does
    not mention it. The check uses the same path scope as the plan.
    """
    planned = set(plan.files)
    current = set(pending_paths(plan.runner, plan.paths))
    if current == planned:
        return
    details: list[str] = []
    added = sorted(current - planned)
    removed = sorted(planned - current)
    if added:
        details.append("appeared: " + ", ".join(added))
    if removed:
        details.append("vanished: " + ", ".join(removed))
    raise WorkflowError("Pending changes differ from the reviewed plan (" + "; ".join(details) + "); rerun the command.")


def execute(plan: Plan) -> int:
    """Run the validated workflow and report the result."""
    runner = plan.runner
    ensure_no_new_changes(plan)
    runner.change(["git", "switch", "-c", plan.branch])
    runner.change(["git", "add", "--", *plan.paths])
    runner.change(commit_command(plan))
    runner.change(["git", "push", "-u", "origin", plan.branch])
    number = create_pull_request(plan)
    print(f"Opened pull request #{number} into {plan.base}.")

    if not plan.merge:
        print(f"Pull request #{number} left open: gh pr merge {number} --{plan.merge_method}")
        return 0

    merge_command = ["gh", "pr", "merge", str(number), f"--{plan.merge_method}"]
    if not plan.keep_branch:
        merge_command.append("--delete-branch")
    try:
        runner.change(merge_command)
    except WorkflowError as error:
        print(f"Could not merge pull request #{number} yet: {error}", file=sys.stderr)
        print(f"Merge it later with: gh pr merge {number} --{plan.merge_method}", file=sys.stderr)
        return 1

    print(f"Merged pull request #{number} into {plan.base}.")
    for line in merge_followup(base=plan.base, branch=plan.branch, keep_branch=plan.keep_branch):
        print(line)
    print("Promotion to staging stays a separate dev -> staging pull request.")
    return 0


def parse_args(argv: Sequence[str] | None = None) -> argparse.Namespace:
    """Return the parsed command line arguments."""
    parser = argparse.ArgumentParser(
        description="Create a branch, commit named paths, and open a pull request against dev.",
    )
    parser.add_argument(
        "--type",
        dest="commit_type",
        choices=sorted(COMMIT_TYPES),
        required=True,
        help="Conventional Commit type.",
    )
    parser.add_argument("--scope", help="Optional Conventional Commit scope, such as deps.")
    parser.add_argument(
        "--subject",
        required=True,
        help="Commit subject in lowercase imperative mood, with no trailing period.",
    )
    parser.add_argument(
        "--path",
        dest="paths",
        action="append",
        metavar="PATH",
        help="File or directory to stage; repeatable. At least one path is required.",
    )
    parser.add_argument("--branch", help="Branch name; defaults to <type>/<subject slug>.")
    parser.add_argument("--base", default=DEFAULT_BASE_BRANCH, help=f"Target branch (default: {DEFAULT_BASE_BRANCH}).")
    parser.add_argument("--summary", help="Summary paragraph for the pull request body; defaults to the commit subject.")
    parser.add_argument(
        "--closes",
        action="append",
        metavar="ISSUE",
        help="Issue this change resolves, as 695 or #695; repeatable. Added to the body and commit message.",
    )
    parser.add_argument("--validation", action="append", metavar="TEXT", help="Validation evidence line; repeatable.")
    parser.add_argument("--merge-method", choices=("merge", "squash", "rebase"), default="merge", help="Merge method (default: merge).")
    parser.add_argument("--no-merge", action="store_true", help="Open the pull request and stop.")
    parser.add_argument("--keep-branch", action="store_true", help="Keep the local and remote branch after merging.")
    parser.add_argument("--dry-run", action="store_true", help="Print the plan without changing anything.")
    return parser.parse_args(argv)


def main(argv: Sequence[str] | None = None) -> int:
    """Validate the request, then create and optionally merge the pull request."""
    args = parse_args(argv)
    try:
        plan = build_plan(args)
    except WorkflowError as error:
        print(f"error: {error}", file=sys.stderr)
        return 2

    if args.dry_run:
        print_plan(plan)
        return 0

    try:
        return execute(plan)
    except WorkflowError as error:
        print(f"error: {error}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
