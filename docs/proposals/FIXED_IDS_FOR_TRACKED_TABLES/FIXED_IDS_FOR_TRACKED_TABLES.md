# Write Fixed IDs For Tracked Tables In All Sqitch Changes

## Status

- Proposed change request — draft for review
- Scope: how Sqitch changes in this repository give IDs to rows in tracked SEAD tables
- Goal: every tracked row gets an ID that is written in a change file, so a build from empty always gives the same IDs

Related: the SIMS identity cutover in Shape Shifter ([cutover plan](https://github.com/humlab-sead/sead_shape_shifter/blob/dev/docs/proposals/CUTOVER_AND_DEPLOYMENT/SEAD_IDENTITY_CUTOVER.md)) depends on this proposal. The [ID classification record](./SQITCH_CHANGE_ID_CLASSIFICATION.md) lists how each change gives IDs today. Issue [#486](https://github.com/humlab-sead/sead_change_control/issues/486) covers the change files to patch.

## Summary

Make the ID of every row in a tracked table a value written in a change file. Patch the few changes that still take IDs from a sequence, and remove the ID defaults from tracked tables where the tables are created. A full build from empty then proves that no change relies on a default, and a compare with a baseline build proves that no ID changed.

This is worth doing on its own: builds become independent of plan order and of sequence state. It is also a prerequisite for the SIMS cutover, where SIMS becomes the only issuer of tracked IDs.

## Problem

- Eight changes insert rows into tracked tables without an ID, so the ID comes from the table sequence when the change runs. The values depend on the plan order and on what ran before.
- A build that changes sequence state changes these IDs, or fails. On 2026-12-07 a build from empty with `--sync-sequences` let the dendrochronology migration take IDs 2–71959, and the aDNA submission then failed on its fixed ID 71959 (see the [realignment Phase 5 record](../REALIGN_BUGS_SITE_IDS/data/PHASE_5_VALIDATION.md)).
- Nothing stops a new change from relying on a default again.

## Scope

- the tracked tables: the 75 tables of `tracked` or `reconciled` entities in the Shape Shifter standard target model (2026-12-09)
- change files in the Sqitch plans that insert rows into these tables when they deploy
- the ID defaults of these tables
- validation by a full build and a data compare

## Non-Goals

- UUID columns. Their values are not compared, and their defaults stay.
- Tables that are not tracked, such as `tbl_analysis_*_values`. They keep their serial IDs.
- Functions that insert tracked rows only when someone calls them, such as `sead_utility.import_pending_results_chronologies`, and writers outside this repository. After this change they fail until they supply IDs.
- Removing sequence objects. They may stay, but no tracked ID column uses them.
- The SIMS backfill and cutover.

## Current Behavior

Checked in this repository on 2026-12-09:

- Tables in `sead_model/deploy/SEAD_DATABASE_MODEL/tables.sql` declare their IDs as `serial primary key`, for example `tbl_sites.site_id`.
- `general:20190411_DDL_ASSIGN_SEQUENCES` calls `sead_utility.set_as_serial` for four tables, two of them tracked (`tbl_species_association_types`, `tbl_project_stages`).
- A text scan of nine projects found eight changes that leave the ID out of an insert into a tracked table. They are listed in issue #486. One of them, the submission migration, does it inside a function that the change calls.
- All other data changes write explicit IDs, or copy full rows that include the IDs.

## Proposed Design

### Rule

A change that inserts a row into a tracked table writes the ID. The value is a literal, comes from a full-row copy, or is computed only from data in the change itself (for example `row_number()` over listed values). It never comes from a sequence or a column default.

### Changes

1. Patch the eight changes in #486 so each insert writes the ID the row has in the baseline build.
2. Declare the ID columns of tracked tables as `integer` with no default, in the change that creates each table, and stop later changes from adding a default back (for example `set_as_serial` on a tracked table).
3. Remove or adjust any statement that now fails, such as a sequence reset on a tracked table that has no sequence.

Old changes are patched in place, because databases are built from scratch.

## Alternatives Considered

- **Drop the defaults at the end of the plan:** simpler to write, but the build would no longer test anything, because every insert has already run.
- **Keep defaults and rely on plan order:** works today, but any reorder or sequence reset silently changes IDs.

## Risks And Tradeoffs

- A tracked table missed in step 2 keeps its default, and the build still passes. The default check in Testing catches this.
- An explicit `nextval(...)` in an insert passes the build. A search for `nextval` in deploy files catches this; the scan found none in inserts into tracked tables.
- External writers that rely on the defaults fail. The next full Bugs import is already blocked for other reasons.
- Patching old changes means older tags no longer reproduce the same files. This matches how the repository is used.

## Testing And Validation

1. **Baseline.** Before any edit, build a database from empty to the latest plan state with `bin/deploy-staging`. Export every tracked table to CSV, sorted by primary key, without the `*_uuid` and `date_updated` columns. Record the git commit and a SHA-256 for each file.
2. **New build.** After the edits, build from empty with the same command. It must finish with no errors.
3. **Defaults.** In the new database, no primary key column of a tracked table has a column default.
4. **Compare.** Export the tracked tables from the new database in the same way. Every file must be identical to the baseline.

A passing build with step 3 proves that no change relies on a default. An identical compare proves that no ID or other value changed.

## Acceptance Criteria

- `P-AC-1` A build from empty to the latest plan state with `bin/deploy-staging` finishes with no errors.
- `P-AC-2` In that database, no primary key column of a tracked table has a column default.
- `P-AC-3` The CSV export of every tracked table equals the recorded baseline, excluding `*_uuid` and `date_updated` columns.
- `P-AC-4` No deploy file in the Sqitch plans inserts into a tracked table with an ID from `nextval`.
- `P-AC-5` The baseline commit and the SHA-256 of each baseline CSV are recorded.

## Open Questions

- Are the baseline CSVs committed (about 182,000 rows), or kept outside git with only their hashes committed?
- Is the list of 75 tracked tables copied into this repository, or read from the Shape Shifter target model when validating?
- What happens to `sead_utility.import_pending_results_chronologies`: fixed to take IDs, or retired?

## Final Recommendation

Patch the eight changes, remove the ID defaults from tracked tables where they are created, and accept the result when a build from empty succeeds, no tracked ID column has a default, and the tracked tables match the baseline export.
