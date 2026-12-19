---
description: "Use only for deployment or release workflow questions: running bin/deploy-staging, checking Sqitch status, listing or adding release tags, or planning the monthly release flow. Not for ordinary SQL or change-request editing."
---
# Deployment And Release Workflow

- Treat deployment work as operationally sensitive. `bin/deploy-staging` is the default and authoritative SEAD deployment entry point for staging and release validation, so prefer it over improvised command sequences.
- Validate on staging. Do not suggest direct production deployment.
- Use `projects.txt` as the source of truth for deployment order.

## Common Tasks

### Check status

`sqitch.conf` defines no named targets. Pass the connection as arguments; the password comes from `~/.pgpass`. `host` defaults to the machine running `make`.

```bash
make status port=<port> database=<database> user=<user> [host=<host>] [projects=general]
sqitch status --target db:pg://<user>@<host>:<port>/<database> -C general
```

### Deploy to staging

```bash
./bin/deploy-staging \
  --create-database \
  --source-type empty \
  --target-db-name sead_staging_test \
  --deploy-to-tag latest-release
```

`latest-release` is the newest release tag in the plan files. Changes added after that tag are pending: they are not released, and are not deployed until they are given a release tag.

## Promote dev to the staging branch

The Git `staging` branch is separate from a staging database. The branch starts from `main`; a promotion PR carries reviewed changes from `dev` into `staging`.

1. Run `bin/workflow/promote_dev_to_staging.sh prepare` to create a draft promotion PR.
2. Deploy and validate the candidate using `bin/deploy-staging`; record the exact command and result in the PR description.
3. Run `bin/workflow/promote_dev_to_staging.sh publish <pull-request-number>` to mark the PR ready.
4. Merge only after review and required checks pass.

### Tag a release

```bash
bin/tag-projects --tag "@2026.05" --note "May 2026 release" --ignore-git
```

`tag-projects` adds the Sqitch tag at the end of each `sqitch.plan`. If a change is not ready for release, move the tag line above it.

It does not create a git tag, and `bin/deploy-staging` requires a git tag with the same name. Commit the plan files, get them into `dev` through a pull request, then create and push the git tag:

```bash
git switch dev && git pull
git tag @2026.05
git push origin @2026.05
```

## Monthly Release Checklist

1. Confirm the target release tag.
2. Tag the relevant projects.
3. Create a fresh staging database.
4. Deploy pending changes to the target tag.
5. Run acceptance and smoke checks.
6. Record release notes and noteworthy caveats.

## Guardrails

- `bin/deploy-staging` is the central deployment surface and is complex. Keep edits to it narrow and verify behavior after changes.
- If a deployment question does not clearly require lower-level `sqitch` commands, recommend `bin/deploy-staging` first and consult `bin/deploy-staging.md` before suggesting alternatives.
- Release tags use the `@YYYY.MM` format.
- If a tag or deployment step looks inconsistent with repository history, inspect the local project plan before changing commands or metadata.
