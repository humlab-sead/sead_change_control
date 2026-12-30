# SEAD Change Lifecycle

This document describes the normal lifecycle of a database change in the SEAD Change Control System, from the initial issue through staging validation and release inclusion.

## Lifecycle Principles

* Treat tracked database changes as auditable work items, not as loose SQL edits.
* Each tracked change should have a GitHub issue.
* New change requests should normally be created with `bin/add-change-request`.
* Deployed history is append-only. If a change needs to be corrected later, create a new corrective change request rather than rewriting deployed history.
* Staging validation and release validation should go through `bin/deploy-staging`.

## End-to-End Flow

The normal lifecycle is:

1. Identify the change and create or confirm the GitHub issue.
2. Choose the Sqitch project that owns the change.
3. Create the change request with `bin/add-change-request`.
4. Implement the deploy, verify, and revert SQL as needed.
5. Review the change through a pull request into `dev`.
6. Validate the change on staging or another suitable test target.
7. Include the change in the appropriate release tag.
8. Validate the release boundary on staging.
9. Record release notes and any operational caveats.
10. If follow-up is needed after release, create a corrective change request instead of rewriting deployed history.

## Branch Review and Promotion

Use `bin/workflow/create_change_pr.py` to create a branch and pull request into `dev`. Pass specific `--path` values so unrelated work is not staged; use `--no-merge` when the pull request must remain open for review.

The Git `staging` branch is distinct from a staging database. It starts from `main` and receives reviewed changes through a `dev`-to-`staging` pull request. Use `bin/workflow/promote_dev_to_staging.sh prepare` to create a draft, validate the candidate with `bin/deploy-staging`, and record the command and result in the PR description. Run `publish <pull-request-number>` after validation, and merge only after review and required checks pass.

## 1. Issue Creation or Issue Linking

Start by creating or identifying the GitHub issue that will track the change.

The issue should make the database work easy to trace later. Include:

* The affected project.
* The intended change name, if known.
* A concise description of the database problem or requested change.
* The likely SQL surface or affected objects, if already known.

If an issue already exists, use that issue ID when creating the change request instead of creating duplicate tracking.

## 2. Project Selection

Choose the project based on ownership of the schema or data being changed, not based on convenience.

Use these routing rules as a quick guide:

* Shared schema or broadly reused data: usually `general`, or `sead_model` for foundational model changes.
* Roles, grants, or privileges: `security`.
* Reusable helper functions: `utility`.
* Domain-specific changes: the owning domain project, such as `bugs`, `mal`, `archaeobotany`, or `dendrochronology`.
* API-facing or subsystem-owned objects: `sead_api`, `subsystem`, or `facet`, as appropriate.

If a change spans shared structure and domain-specific data, split the work along ownership boundaries rather than forcing everything into one convenient project.

See [DEVELOPMENT.md](DEVELOPMENT.md) for the detailed project-selection table used by contributors.

## 3. Change Request Creation

Create the change request with `bin/add-change-request`.

Normal pattern:

```bash
bin/add-change-request \
  --project general \
  --change 20260528_DDL_EXAMPLE_CHANGE \
  --note "Explain the change briefly" \
  --create-issue
```

When the issue already exists:

```bash
bin/add-change-request \
  --project general \
  --change 20260528_DDL_EXAMPLE_CHANGE \
  --note "Explain the change briefly" \
  --issue-id 123
```

Use the established naming convention:

```text
YYYYMMDD_[DDL|DML]_ENTITY_DESCRIPTION
```

Use `DDL` for function changes as well. Do not introduce a separate `UDF` type in new change request names.

This keeps plan history, file layout, and issue linkage aligned with the repository workflow.

## 4. SQL Authoring

After creating the change request, implement the SQL in the owning project:

* `deploy/` for the main change logic.
* `verify/` for validation logic, where meaningful.
* `revert/` for limited rollback support, where maintained.

Keep the change narrow, readable, and consistent with the plan entry and issue description.

General expectations:

* Keep the deploy and verify logic aligned.
* Avoid hidden assumptions about deployment order beyond the repository history and [projects.txt](../projects.txt).
* Prefer small corrective follow-up change requests over rewriting old deployed files.

### Tracked Tables

SIMS issues the IDs and UUIDs of the tables listed in `tbl_tracked_entity_types`. `sead_model:20261226_DML_SET_TRACKED_IDENTITIES` sets these values for all rows that existed when it was written. It reads them from [tracked_identities.csv.gz](../sead_model/deploy/20261226_DML_SET_TRACKED_IDENTITIES/tracked_identities.csv.gz), and stops if the tracked rows of the database are not exactly the rows in that file.

A new change request that adds or refers to tracked rows must:

* Require that change: pass `-r sead_model:20261226_DML_SET_TRACKED_IDENTITIES` to `bin/add-change-request`.
* Supply both the ID and the UUID of every tracked row that it adds. The columns have no default, so the insert fails without them. [Get them with `bin/sims-allocate`](#get-ids-and-uuids-for-tracked-rows); never make them up or copy them by hand.
* [Check in its verify script](#check-the-rows-in-the-verify-script) that every tracked row that it adds is in the database with its ID and UUID.

These rules apply when you edit a change request that comes before `20261226_DML_SET_TRACKED_IDENTITIES`:

* Never change an ID or UUID in the file, use it again, or move it to another row. The change cannot detect that an ID has moved to another row, so reviewers must check this.
* Do not add tracked rows. Add them in a new change request.
* Tracked rows may be removed, for example when a data provider withdraws a dataset:
  1. In the same commit, remove the line of every removed row from the file. For a dataset, this includes its submission tasks, and any samples, sample groups and sites that only it uses. If a line is missed, the build stops and names the row.
  2. Correct every later change that uses the removed rows.
  3. Rebuild the databases that are already deployed, or delete the rows there with a new change request.
* Rows in `tbl_dataset_submissions` follow the same rules, because they become rows in the tracked table `tbl_submission_tasks`.
* Text corrections, and edits that only affect other tables, are allowed. Databases that are already deployed do not get them.

#### Get IDs and UUIDs for tracked rows

[`bin/sims-allocate`](../bin/sims-allocate) gets the ID and UUID of every tracked row that a change request adds or refers to. It keeps them in one CSV file for each entity type, `deploy/<change>/sims_<entity type>.csv`, and the deploy script loads these files. Deployments read only the files and never contact SIMS.

> **New IDs are not available yet (2026-12-30).** The shared SIMS refuses this command until its own caller, `sims-allocate-1`, is enabled in the running service. That needs [sead_authority_service#194](https://github.com/humlab-sead/sead_authority_service/pull/194), a deployment, and a token for each author. Until then, the command can only find rows that are already in SEAD, and be tried out with [`--rehearsal`](ACCESS.md#access-to-sims).

Create the change request first, and set up [access to SIMS](ACCESS.md#access-to-sims).

1. List all tracked rows that the change request needs, new and existing, in a CSV file. It has a column `entity_type` and the key columns of all types in the file. Leave the cells of other types empty:

   ```text
   entity_type,type_name,unit_name
   sample_type,Dating sample,
   unit,,metres
   unit,,pH
   ```

2. Check that no pending change from another source, for example a Shape Shifter delivery, adds the same rows. The command finds rows that are in `sead_staging`, and rows that were requested with this command. It cannot find others, and would get a second ID for them. It also compares the key values exactly, so another spelling is another row.
3. Run the command. It shows which rows are already in SEAD and which need a new ID, and stops with exit code 1 if any row needs one:

   ```bash
   bin/sims-allocate <project>:<change> rows.csv
   ```

4. Check the listed rows and the database that was used. An ID that has been issued cannot be taken back. Then let SIMS issue the IDs:

   ```bash
   bin/sims-allocate <project>:<change> rows.csv --yes
   ```

5. Commit the result files together with the change request, and [check the rows in its verify script](#check-the-rows-in-the-verify-script).

The command can be run again at any time. Rows in the result files keep their values, so after adding rows to the list only those rows get new IDs. If a run is interrupted, repeat it with the same rows before you change the list. The command finishes one entity type before the next, so the files of some types can already be complete. Keep them.

A script that generates a change request can call the same operation in Python. Run it from the repository root with `PYTHONPATH=src`:

```python
from sims_allocate import Row, allocate

ids = allocate("<project>:<change>", [Row("unit", unit_name="metres"), Row("unit", unit_name="pH")], approve=True)
unit = ids["unit", "pH"]  # unit.id, unit.uuid and unit.status
```

If a key contains the ID of another new row, call `allocate` for that row first.

The status of a row tells the change request what to do with it:

| Status | Source of the values | Change request |
| --- | --- | --- |
| `insert` | Issued by SIMS for this change | Inserts the row |
| `existing` | Found in SEAD | Refers to the row and must not insert it |

Load a file inside the transaction of the deploy script. The columns are the key columns, followed by the same four columns for every type:

```sql
create temporary table sims_unit (unit_name text, id int, uuid uuid, status text, binding_set_uuid uuid) on commit drop;
\copy sims_unit from 'deploy/<change>/sims_unit.csv' with (format csv, header match)

insert into tbl_units (unit_id, unit_uuid, unit_name)
select id, uuid, unit_name from sims_unit where status = 'insert';
```

#### Check the rows in the verify script

The verify script of the change request must fail when a row with the status `insert` is not in the database with its ID and UUID. The [coverage check](OPERATIONS.md#check-the-tracked-identities) cannot find such a row: SIMS also has IDs for changes that are not deployed yet, so it only reports the row as `sims_only` and ends with exit code 0.

Load the files in the same way as the deploy script, also when the deploy script contains generated SQL:

```sql
begin;

create temporary table sims_unit (unit_name text, id int, uuid uuid, status text, binding_set_uuid uuid) on commit drop;
\copy sims_unit from 'deploy/<change>/sims_unit.csv' with (format csv, header match)

do $$
declare
    v_missing text;
begin
    select string_agg(format('%s (ID %s)', s.unit_name, s.id), ', ' order by s.id) into v_missing
    from sims_unit s
    where s.status = 'insert'
      and not exists (select 1 from tbl_units t where t.unit_id = s.id and t.unit_uuid = s.uuid);

    if v_missing is not null then
        raise exception 'units in the result file that are not in the database: %', v_missing;
    end if;
end $$;

rollback;
```

`bin/deploy-staging` does not run verify scripts. Run the script after you deploy the change to a test database, as described in [Check the tracked identities](OPERATIONS.md#check-the-tracked-identities). The release procedure runs it again.

#### Rules for the result files

* Never edit a file, and never delete one after it is committed. SIMS remembers the rows, so the command would stop with an error for every row that is missing from the files.
* `bin/rename-cr` changes the path in the SQL files, but does not rename the folder. Rename `deploy/<change>/` yourself. `bin/mv-cr` and `bin/rm-cr` move the folder.

#### Add an entity type to the key list

The command accepts only the entity types in [key_list.csv](../src/sims_allocate/key_list.csv). The file has one line for each key column, in key order. Add a type when a change request needs it:

1. Start with the first unique column set of the type in Shape Shifter's [target model](https://github.com/humlab-sead/sead_shape_shifter/blob/dev/resources/target_models/sead_standard_model.yml).
2. Confirm that the key identifies the real entity, and that it is unique and always filled in, in `sead_staging`. A key that is too general treats two entities as one, for example two sites with the same name.
3. Add the lines. The value type is `number` for a numeric column in SEAD, and `string` for a text column.
4. Have the key reviewed in the pull request. After it has been used, do not change its columns, their order or their value types: SIMS would treat the same row as a new one.

## 5. Review and Validation

Before treating the change as ready:

1. Confirm that the change request is in the correct project.
2. Confirm that the issue, change name, and SQL intent match.
3. Review the deploy and verify SQL together.
4. Validate the change on staging or another safe test target.
5. Capture any operational caveats for release notes or reviewers.

For most meaningful changes, a successful staging deployment is the strongest sign that the change is safe to carry forward.

See [TESTING.md](TESTING.md) for validation expectations.

## 6. Tagging and Release Inclusion

When the change is ready to be included in a release, use the repository tagging workflow rather than informal notes.

Typical release tagging:

```bash
bin/tag-projects --tag "@2026.05" --note "May 2026 release"
```

Release tags should follow the `@YYYY.MM` format.

At this point, the change becomes part of a release boundary that should be validated on staging.

## 7. Release Validation on Staging

Release validation should go through `bin/deploy-staging`.

Typical release-boundary validation:

```bash
./bin/deploy-staging \
  --create-database \
  --source-type empty \
  --target-db-name sead_staging_202605 \
  --deploy-to-tag @2026.05
```

Normal release validation means:

1. Confirm the intended tag.
2. Create a fresh or controlled staging target.
3. Deploy to the release tag.
4. Run smoke and acceptance checks.
5. Preserve logs and note any caveats.

See [OPERATIONS.md](OPERATIONS.md) for the standard operator workflow.

## 8. Release Notes Update

When a change materially affects release behavior, schema, or data interpretation, record it in [RELEASE-NOTES.md](RELEASE-NOTES.md).

Typical release-note content includes:

* Notable change requests.
* Important operational caveats.
* Acceptance concerns or deferred work.
* Any release-specific context that later operators will need.

This is where the technical change becomes part of the repository’s operational history.

## 9. Post-Release Follow-Up and Corrective Changes

If a problem is found after a change has been tagged or deployed:

* Do not casually rewrite deployed history. [Tracked Tables](#tracked-tables) lists the edits of old changes that are allowed.
* Create a new corrective change request in the appropriate project.
* Link or update the issue trail so the relationship remains clear.
* Add release-note context when the correction matters operationally.

The goal is to preserve auditability and reproducibility while still allowing the system to evolve safely.

## Quick Checklist

1. Issue exists or is linked.
2. Correct project chosen.
3. Change request created with `bin/add-change-request`.
4. SQL implemented in the owning project.
5. Validation completed on staging or another suitable test target.
6. Release tag applied when appropriate.
7. Release validated through `bin/deploy-staging`.
8. Release notes updated when needed.
9. Follow-up handled through a corrective change request, not a history rewrite.

## Related Documents

* [DEVELOPMENT.md](DEVELOPMENT.md): contributor workflow and project selection.
* [TESTING.md](TESTING.md): validation expectations.
* [OPERATIONS.md](OPERATIONS.md): staging deployment and release-validation workflow.
* [RELEASE-NOTES.md](RELEASE-NOTES.md): release history and checklist.
* [README.md](../README.md): repository entry point.
