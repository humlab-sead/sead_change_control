# SEAD Operations Guide

This document describes the standard operating path for staging deployment and release validation in the SEAD Change Control System.

## Operating Principles

* Treat deployment work as operationally sensitive.
* Use staging for validation. Do not use this repository as instructions for direct production deployment.
* Use `bin/deploy-staging` as the default deployment entry point for staging and release validation.
* Use [projects.txt](../projects.txt) as the source of truth for deployment order.
* If a deployed change needs to be corrected, create a new corrective change request instead of rewriting release history. The exceptions are listed under [Tracked Tables](CHANGE-LIFECYCLE.md#tracked-tables).

## Standard Deployment Path

For normal deployment and release-validation work, the path is:

1. Confirm the intended tag or deployment scope.
2. Review the relevant project plans and release notes.
3. Create or refresh a staging database.
4. Run `bin/deploy-staging` with the appropriate source and tag options.
5. Inspect deployment logs and errors.
6. [Check the tracked identities](#check-the-tracked-identities).
7. Run smoke checks and acceptance checks.
8. Record release notes or follow-up actions.

If a deployment question does not clearly require lower-level commands, start with `bin/deploy-staging` and consult [bin/deploy-staging.md](../bin/deploy-staging.md) before proposing alternatives.

## Common Operator Tasks

### Check release state

Use narrow status checks when you need to understand the current state before deployment:

`make status` takes the connection as arguments and reads the password from `~/.pgpass`. It checks every project in [projects.txt](../projects.txt):

```bash
make status port=<port> database=<database> user=<user>
```

| Argument | Required | Meaning |
| --- | --- | --- |
| `port`, `database`, `user` | Yes | The database to check. |
| `host` | No | Defaults to the full domain name of the machine you run `make` on. Give it when the database is elsewhere. |
| `projects` | No | One or more projects, for example `projects="general bugs"`. Defaults to all. |

For a single project you can also call Sqitch directly. The repository's `sqitch.conf` defines no named targets, so give the database as a connection URI, without a password:

```bash
sqitch status --target db:pg://<user>@<host>:<port>/<database> -C general
```

Run `make help` for the other recipes.

Use the project-local `sqitch.plan` history when tags or expected state look inconsistent.

### Create a fresh staging database and deploy the latest release

```bash
./bin/deploy-staging \
  --create-database \
  --source-type empty \
  --target-db-name sead_staging_test \
  --deploy-to-tag latest-release
```

`latest-release` is the newest release tag in the plan files. Changes added after that tag are pending: they are not released, and are not deployed until they are given a release tag.

This is the default pattern when you need a clean validation target.

### Deploy to a specific release tag

```bash
./bin/deploy-staging \
  --create-database \
  --source-type empty \
  --target-db-name sead_staging_202605 \
  --deploy-to-tag @2026.05
```

Use tagged deployment when validating a release boundary rather than the current head.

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

Release tags should follow the `@YYYY.MM` format.

### Deploy the tracked identities

`sead_model:20261226_DML_SET_TRACKED_IDENTITIES` sets the IDs and UUIDs of all tracked rows to those that SIMS uses. See [Tracked Tables](CHANGE-LIFECYCLE.md#tracked-tables) for the rules that follow from it.

* It stops with `the tracked rows differ from the snapshot`, and names the rows, when the database has other tracked rows than its file. The database is not changed. Find the earlier change that added or removed the rows, and correct that change or the file. Do not edit rows in the database to get past the check.
* It locks the tracked tables while it runs, about 5 seconds in the rehearsal. Tell the users of the database first.
* Do not use `--sync-sequences` on a database that includes it. The option makes the sequence of an empty table return 2 instead of 1.
* To see if a database includes it, look for the change in `sqitch.changes`. The tag `@2027.01` is not enough: a deployment to `@2026.12` can record that tag too.

### Check the tracked identities

After a deployment to staging, do both checks. They apply to databases that include `sead_model:20261226_DML_SET_TRACKED_IDENTITIES`.

**1. Every allocated row is in the database.** `bin/deploy-staging` deploys with `--no-verify`, so run the verify scripts of the changes that have SIMS result files. First list these files, and see if the verify script of the change loads them:

```bash
ls */deploy/*/sims_*.csv | while read -r file; do
  change=$(basename "$(dirname "$file")")
  grep -qsF "${file#*/}" "${file%%/*}/verify/$change.sql" && echo "loaded      $file" || echo "NOT LOADED  $file"
done
```

Then run the verify script of each listed change that is part of the release:

```bash
sqitch -C <project> verify --target db:pg://<user>@<staging host>:<port>/<deployed database> --from <change> --to <change>
```

The scripts create temporary tables and roll back. Use a database user that may create them. Stop the release if the command fails: the change does not add all rows that it has IDs for, or adds them with other values. Correct the change. Also stop if a file of the release is `NOT LOADED`: its rows are not checked, but `sqitch verify` still ends with exit code 0. This happens when the verify script is missing, or is still the empty one that `bin/add-change-request` created. [Check the rows in the verify script](CHANGE-LIFECYCLE.md#check-the-rows-in-the-verify-script) shows what the script must contain.

**2. Every tracked ID and UUID in the database is the one in SIMS.** The coverage check in the [Authority Service](https://github.com/humlab-sead/sead_authority_service) compares them, and writes to neither database.

Put the two connections in a file outside the repositories, with mode `600`:

```text
SEAD_AUTHORITY_OPTIONS_DATABASE_HOST=<staging host>
SEAD_AUTHORITY_OPTIONS_DATABASE_PORT=<staging port>
SEAD_AUTHORITY_OPTIONS_DATABASE_DBNAME=<deployed database>
SEAD_AUTHORITY_OPTIONS_DATABASE_USER=<read-only user>
SEAD_AUTHORITY_OPTIONS_DATABASE_PASSWORD=
SEAD_AUTHORITY_OPTIONS_IDENTITY_DATABASE_HOST=<identity host>
SEAD_AUTHORITY_OPTIONS_IDENTITY_DATABASE_PORT=<identity port>
SEAD_AUTHORITY_OPTIONS_IDENTITY_DATABASE_DBNAME=<identity database>
SEAD_AUTHORITY_OPTIONS_IDENTITY_DATABASE_USER=<read-only user>
SEAD_AUTHORITY_OPTIONS_IDENTITY_DATABASE_PASSWORD=
```

An empty password makes the check use `~/.pgpass`. Then run the check from a checkout of `sead_authority_service`:

```bash
CONFIG_FILE=config/config.yml ENV_FILE=<connection file> uv run python -m src.scripts.check_identity_coverage
```

It first prints both connections. Confirm that they are the intended databases.

| Exit code | Meaning | Action |
| --- | --- | --- |
| 0 | No differences. | Continue. |
| 1 | An ID or UUID in the database differs from SIMS, or is unknown there. | Stop the release. Find the change that added the rows named in the output, and correct it. |
| 2 | The check could not run. | Stop the release. Fix the cause and run the check again. |

Lines with `sims_only` do not change the exit code. They list IDs that SIMS has issued but that are not in the database, which is normal for changes that are not deployed yet. A row that a deployed change should have added gives the same line, which is why the verify scripts are run first. [Backfill and Coverage Check](https://github.com/humlab-sead/sead_authority_service/blob/dev/docs/SIMS/OPERATIONS.md#backfill-and-coverage-check) explains the other codes.

This check also finds IDs from a rehearsal copy of SIMS that were committed by mistake.

## When to Use Lower-Level Commands

Do not replace routine staging deployments with ad hoc per-project `sqitch deploy` sequences.

Lower-level commands are appropriate only when:

* You are debugging `bin/deploy-staging` itself.
* You are inspecting the state of a single project during diagnosis.
* You are working on tooling or verifying a narrow behavior that the higher-level script hides.

Even in those cases, treat `bin/deploy-staging` as the reference path that the system is expected to support.

## Bugs Full Imports

A full (non-incremental) BugsCEP import finds existing SEAD sites through `bugs_import.bugs_trace`. With a missing or wrong ledger it can create duplicate sites or use the wrong site. The rest of the import procedure is in [issue #162](https://github.com/humlab-sead/sead_change_control/issues/162).

### Before the next full import

Both conditions must hold. If one does not, do not start the import.

1. **The importer's site lookup is fixed.** [sead_bugs_import#67](https://github.com/humlab-sead/sead_bugs_import/issues/67) is resolved, or `sead_bugs_import` is replaced by an import that selects site links on both `bugs_table = 'TSite'` and `sead_table = 'tbl_sites'`.
2. **The ledger check passes** on the temporary import database, after the ledger restore and before the importer.

### Restore the ledger, then check it

**Warning: the restore deletes the existing ledger.** The snapshot starts with `TRUNCATE TABLE bugs_import.bugs_trace RESTART IDENTITY`. Run it only on the temporary import copy (`sead_staging_bugs` in issue #162), never on `sead_staging` or production.

From the repository root, with credentials in `~/.pgpass` (add `--host`, `--port`, and `--username` as needed):

```bash
gzip -dc bugs/deploy/20261030_DML_REALIGN_BUGS_SITE_IDS/bugs_trace_ledger.sql.gz | \
  psql -w --set ON_ERROR_STOP=1 --dbname=sead_staging_bugs

python3 bin/check_bugs_ledger.py --dbname sead_staging_bugs
```

| Exit status | Meaning | Action |
| --- | --- | --- |
| 0 | The ledger has the approved site links. | Continue, if condition 1 also holds. |
| 1 | A link is missing or has another site ID, or a site row is not the oldest `TSite` row for its code. | Do not start the import. The output names the affected codes. |
| 2 | The database or the crosswalk could not be read. | Do not start the import. Fix the cause and run the check again. |

The check is read-only. The importer does not run it, so it protects only an import that follows this procedure. It checks the ledger, not whether the rest of the import database is the right starting point. The approved IDs come from [`site_id_map.tsv`](proposals/done/REALIGN_BUGS_SITE_IDS/data/site_id_map.tsv).

## Logs and Operational Evidence

During or after deployment, inspect:

* `logs/` for timestamped deployment logs.
* Terminal output from `bin/deploy-staging`.
* The affected project’s `sqitch.plan` for expected tags and change-request ordering.
* [docs/RELEASE-NOTES.md](RELEASE-NOTES.md) for release checklist and release-specific context.

If a deployment result is surprising, capture the target database name, tag, source type, and relevant log path before changing anything else.

## Standard Validation Expectations

After a staging deployment:

1. Confirm that the deploy command completed without unresolved errors.
2. Confirm that the expected tag or change-request set was applied.
3. Run any project-specific smoke checks needed for the release.
4. Review the acceptance criteria for the release.
5. Record caveats in [docs/RELEASE-NOTES.md](RELEASE-NOTES.md) when they matter for later operators.

See [TESTING.md](TESTING.md) for a more detailed validation checklist.

## Recovery Guidance

If a staging deployment fails:

1. Stop and preserve the failing command, target database name, and logs.
2. Determine whether the failure is related to tag history, project ordering, target database state, or SQL behavior.
3. Inspect the relevant project plan before modifying deployment commands.
4. Prefer creating a fresh validation database over manually repairing a broken staging state, unless the task is specifically incident analysis.
5. Use targeted lower-level commands only after the normal path has been understood.

The goal is to preserve reproducibility. Avoid one-off manual repairs that cannot be repeated.

## Monthly Release Flow

The normal monthly release-validation flow is:

1. Confirm the release tag.
2. Tag the relevant projects.
3. Create a fresh staging database.
4. Deploy pending changes to the target tag.
5. [Check the tracked identities](#check-the-tracked-identities).
6. Run acceptance and smoke checks.
7. Update release notes with notable change requests and caveats.

The release checklist in [docs/RELEASE-NOTES.md](RELEASE-NOTES.md) remains the release-facing companion to this operations guide.

## Related Documents

* [bin/deploy-staging.md](../bin/deploy-staging.md): detailed command reference.
* [ACCESS.md](ACCESS.md): local access and credential setup.
* [TESTING.md](TESTING.md): validation expectations and known gaps.
* [TROUBLESHOOTING.md](TROUBLESHOOTING.md): symptom-driven deployment diagnosis.
* [RELEASE-NOTES.md](RELEASE-NOTES.md): release history and checklist.
