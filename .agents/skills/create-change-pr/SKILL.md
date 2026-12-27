---
name: create-change-pr
description: Commit uncommitted work in the SEAD change control repository to a new branch and merge it into dev through a pull request, using bin/workflow/create_change_pr.py. Use when change requests, scripts, or documentation in this repository must reach dev through review, or when a direct commit to dev would block promotion to staging. Do not use for promotion pull requests (dev into staging or staging into main), for deploying to a staging database, or for reviewing pull requests.
---

# Create A Change Pull Request

Move uncommitted work onto a branch and merge it into `dev` through a pull
request. `bin/workflow/create_change_pr.py` runs the mechanical steps; this skill
covers the decisions that the script cannot make for you.

This script is simpler than the ones in Shape Shifter and the Authority Service.
It has no `--all`, `--release-note`, `--upgrade-notes`, or `--default-validation`.

Every change needs a pull request here, including documentation.
`bin/workflow/promote_dev_to_staging.sh` stops when any commit reached `dev`
without one, whichever files it touched.

## Before You Start

The script stops unless both of these are true, so check them first:

- **The checkout is on `dev`.** The script creates the new branch itself. If you
  are on another branch and only the uncommitted work belongs in the pull
  request, run `git switch dev`, which keeps uncommitted changes or refuses when
  they conflict. If the work continues that branch, do not use this script:
  commit and push there, and open the pull request with `gh pr create`.
- **Nothing is staged.** Unstage with `git restore --staged <path>`. This keeps
  the changes in the working tree.

## Steps

1. Read the working tree once, then choose the paths.
2. Choose the commit type and subject.
3. Decide whether to merge now. The script merges by default; pass `--no-merge`
   when the pull request needs review first.
4. Run the script with `--dry-run`, and read the printed file list and pull
   request body.
5. Run it again without `--dry-run`, then report the pull request number.

```bash
python3 bin/workflow/create_change_pr.py \
  --type fix \
  --scope bin \
  --subject "harden deploy-staging tag validation" \
  --path bin/deploy-staging \
  --path tests/test_deploy_staging.py \
  --summary "Stop before deployment when the release tag does not exist." \
  --validation "python3 -m unittest discover -s tests: passed" \
  --closes 438 \
  --dry-run
```

## Choosing Paths

- Pass one `--path` per file or directory. Name a directory only when every
  pending file under it belongs to the change.
- A change request is several files. Include its `deploy` file, its `verify` and
  `revert` files when they changed, and the project's `sqitch.plan`. A deploy
  file without its plan entry is never deployed, and a plan entry without its
  file breaks deployment.
- Leave unrelated modified files out, and mention them in the handoff.

## Choosing Type And Subject

- Use the Sqitch project as the scope for a change request, for example
  `feat(general): add site lookup table`. Use `bin` for scripts.
- Write the subject in lowercase imperative mood with no trailing period. The
  full line, including `type(scope): `, must fit in 72 characters. The script
  rejects violations instead of rewriting them.

## Validation And Issues

- Pass one `--validation` per check that you actually ran, with its result. The
  script records these lines and never runs the checks. For a database change,
  name the database that you tested against.
- A tracked database change needs a GitHub issue. Pass one `--closes <number>`
  per issue that the change resolves completely.
- The issue stays open after the merge into `dev`. It closes when the commit
  reaches `main`, the default branch, through promotion. Do not close it by hand
  after the merge into `dev`, unless the user asks.

## Merge

- By default the script merges with a merge commit. GitHub's command line tool
  then switches to `dev`, pulls, and deletes the branch.
- With `--no-merge` or `--keep-branch`, the checkout stays on the new branch.
- If the merge fails, the script prints the pull request number and the command
  to retry. Do not rewrite history or force-push to recover.

## Limits

- Merging into the Git `dev` or `staging` branch does not deploy anything to a
  database. Use `bin/deploy-staging` for that.
- Never commit credentials, `.env` files, or connection strings.
- Do not claim a merge or a passing check without the command output that shows
  it.
