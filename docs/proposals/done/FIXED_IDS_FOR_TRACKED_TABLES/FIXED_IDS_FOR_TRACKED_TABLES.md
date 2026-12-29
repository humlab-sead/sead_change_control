# Write Fixed IDs For Tracked Tables In All Sqitch Changes

## Status

- **Implemented** (branch `fix/fixed-ids-phase-2-inserts`; merged in [PR #492](https://github.com/humlab-sead/sead_change_control/pull/492), promoted to `staging` in #493 and to `main` in #494, released in v1.24.0). Approved on 2026-12-10, including the exception for patching old changes in place.
- Scope: how Sqitch changes in this repository give IDs to rows in tracked SEAD tables
- Goal: every tracked row gets an ID that is written in a change file, so a build from empty always gives the same tracked IDs
- Validation: a build from empty to `@2026.10` on commit `f9bdbf6` deployed the same 164 changes as the baseline, no tracked primary key has a default, and all 75 tracked tables equal the baseline export. Record: [PHASE_4_VALIDATION.md](./data/PHASE_4_VALIDATION.md).
- Remaining follow-up: 71 column comments still say the tracked IDs are automatically incremented ([#496](https://github.com/humlab-sead/sead_change_control/issues/496)). Nothing was deployed to `sead_staging` or production; existing databases get this state when rebuilt.
- Paths such as `docs/proposals/FIXED_IDS_FOR_TRACKED_TABLES/...` in the task plans and records name the folder as it was before it moved to `done/`.

Related: the SIMS identity cutover in Shape Shifter ([cutover plan](https://github.com/humlab-sead/sead_shape_shifter/blob/dev/docs/proposals/done/CUTOVER_AND_DEPLOYMENT/SEAD_IDENTITY_CUTOVER.md)) depends on this proposal. The [ID classification record](./SQITCH_CHANGE_ID_CLASSIFICATION.md) lists how each change gives IDs today. Issue [#486](https://github.com/humlab-sead/sead_change_control/issues/486) covers the change files to patch. Delivery: [phase plan](./FIXED_IDS_FOR_TRACKED_TABLES_PHASE_PLAN.md).

## Summary

Make the ID of every row in a tracked table a value written in a change file. Patch the few changes that still take IDs from a sequence or compute them, and remove the ID defaults from tracked tables where the tables are created. A build from empty to `@2026.10` then proves that no deployed change relies on a default, and a compare with a baseline build proves that no ID changed.

This is worth doing on its own: tracked IDs no longer depend on plan order or sequence state. It is also a prerequisite for the SIMS cutover, where SIMS becomes the only issuer of tracked IDs.

## Problem

- Eight changes insert rows into tracked tables without an ID, so the ID comes from the table sequence when the change runs. The values depend on the plan order and on what ran before.
- One more change, `bugs:20220916_DDL_RESULTS_CHRONOLOGY`, gets tracked IDs from sequences by calling a function that inserts the rows.
- One change computes tracked IDs with `row_number()` ordered by a text column. The order depends on the database collation, so the IDs can differ between environments.
- Builds already show that sequence-assigned IDs are fragile. On 2026-12-07 a build from empty with `--sync-sequences` let the dendrochronology migration take analysis value IDs 2–71959, and the aDNA submission then failed on its fixed ID 71959 (see the [realignment Phase 5 record](../REALIGN_BUGS_SITE_IDS/data/PHASE_5_VALIDATION.md)). Analysis values are not tracked, so this proposal does not fix that case.
- Nothing stops a new change from relying on a default again.

## Scope

- the tracked tables: the 75 tables of `tracked` or `reconciled` entities in the Shape Shifter standard target model, listed in a manifest (see Validation manifest)
- changes that insert rows into these tables when they deploy
- the ID defaults of these tables
- validation by a build to `@2026.10` and a data compare

## Non-Goals

- UUID columns. Their values are not compared, and their defaults stay.
- Tables that are not tracked, such as `tbl_analysis_*_values`. They keep their serial IDs, and the `--sync-sequences` collision above stays unresolved.
- Writers outside this repository. After this change they fail until they supply IDs. This is an accepted release constraint.
- Removing sequence objects. They may stay, but no tracked ID column uses them.
- Changes placed after the last tag of their project. They are outside the build to `@2026.10` (see Current Behavior).
- The SIMS backfill and cutover.

## Current Behavior

Checked in this repository on 2026-12-10:

- Tables in `sead_model/deploy/SEAD_DATABASE_MODEL/tables.sql` declare their IDs as `serial primary key`, for example `tbl_sites.site_id`.
- `general:20190411_DDL_ASSIGN_SEQUENCES` calls `sead_utility.set_as_serial` for four tables, two of them tracked (`tbl_species_association_types`, `tbl_project_stages`).
- A text scan of nine projects found eight changes that leave the ID out of an insert into a tracked table. They are listed in issue #486. One of them, the submission migration, does it inside a function that the change calls.
- `sead_model:20240924_DML_MEASURED_VALUES_LOOKUPS` gives `tbl_value_qualifier_symbols` IDs with `row_number() over (order by d."symbol")`.
- `sead_utility.import_pending_results_chronologies` in `utility:20241112_DDL_RESULTS_CHRONOLOGY_IMPORT_UDF` inserts datasets and analysis entity ages (tracked) and analysis entities (not tracked) without IDs when called. `bugs:20220916_DDL_RESULTS_CHRONOLOGY` calls it when it deploys, before `@2026.10`. In the baseline build the call created 1,387 datasets, 6,808 analysis entities and 6,808 ages. The first scan missed this; it was found on 2026-12-14. After that change is patched, the function is not expected to be used again.
- `tbl_property_types.uuid` is a UUID column with a random default. It is the only UUID column whose name does not end in `_uuid`.
- `bin/deploy-staging` deploys release tags in sorted order and stops at the target tag. It never deploys changes placed after a project's last tag. With `@2026.10` as the target, these changes are not deployed:
  - `dendrochronology`: `20250107_DML_SUBMISSION_LUND_ARCHAELOGICAL_DATA_20200630_COMMIT` and `20260101_DML_SUBMISSION_GBG_STH_LIVING_TREES_COMMIT` (no inserts). `20241213_DML_SUBMISSION_LUND_LIVING_TREES_COMMIT` (explicit IDs) was moved before `@2026.10` in the plan on 2026-12-10, so the build includes it.
  - `archaeobotany`: `20260901_DML_SUBMISSION_ARBODAT_PILOT_PROJECT_COMMIT` (no inserts)
  - `isotope`: the four placeholder commits, which the SIMS cutover removes before S

## Proposed Design

### Rule

A change that inserts a row into a tracked table writes the ID as a literal value, or copies full rows that include the ID. It never takes the ID from a sequence or a column default, and never computes it.

### Changes

1. Patch the eight changes in #486 so each insert writes the ID the row has in the baseline build.
2. Replace the `row_number()` IDs in `20240924_DML_MEASURED_VALUES_LOOKUPS` with the ID-to-symbol pairs from the baseline build.
3. Declare the ID columns of tracked tables as `integer` with no default, in the change that creates each table, and stop later changes from adding a default back (for example `set_as_serial` on a tracked table).
4. Remove or adjust any statement that now fails, such as a sequence reset on a tracked table that has no sequence.
5. Patch `bugs:20220916_DDL_RESULTS_CHRONOLOGY` to do its inserts itself instead of calling the function. It takes the dataset, analysis entity and age IDs from two ID map files, written from the baseline build and committed beside its source CSV files. Analysis entities are not tracked, but the ages refer to their IDs. (Decided on 2026-12-14.)
6. Make `sead_utility.import_pending_results_chronologies` raise an error when called, saying that the function is no longer valid and must be revised before it is used again.

Old changes are patched in place, because databases are built from scratch. This is an exception to the repository guidance that deployed changes are append-only history. Record it in the release notes, as was done for the Bugs site realignment. Editing files on `dev` does not change what existing git tags contain; it changes how the current branch rebuilds the old changes.

### Validation manifest

One versioned file lists, for each tracked table, the table name, the primary key column and the columns left out of the compare: every column of type `uuid` (which covers `tbl_property_types.uuid`) and `date_updated`. It is generated from the Shape Shifter standard target model and schema reference at a recorded Shape Shifter commit. The baseline and the new build use the same manifest.

## Alternatives Considered

- **Drop the defaults at the end of the plan:** simpler to write, but the build would no longer test anything, because every insert has already run.
- **Keep defaults and rely on plan order:** works today, but any reorder or sequence reset silently changes IDs.
- **Keep `row_number()` with a fixed collation:** keeps the computation, but the mapping then depends on a database setting instead of the file.

## Risks And Tradeoffs

- A tracked table missed in step 3 keeps its default, and the build still passes. The default check in Testing catches this.
- An explicit `nextval(...)` in an insert passes the build. A search for `nextval` in deploy files catches this; the scan found none in inserts into tracked tables.
- Changes after their project's last tag are not tested. None of those left contains inserts.
- External writers that rely on the defaults fail. The next full Bugs import is already blocked for other reasons.

## Testing And Validation

1. **Baseline.** Before any edit, build a database from empty with `bin/deploy-staging --create-database --source-type empty --deploy-to-tag @2026.10`, without `--sync-sequences`. Export every table in the manifest to CSV, sorted by primary key, leaving out the manifest's excluded columns. Record the git commit, the Sqitch registry's list of deployed changes, and a SHA-256 for each file. The CSV files are not kept: if a compare fails, the baseline is rebuilt from the recorded commit to see which rows differ.
2. **New build.** After the edits, build from empty with the same command. It must finish with no errors.
3. **Coverage.** The new database's Sqitch registry lists the same changes as the baseline.
4. **Defaults.** In the new database, no primary key column of a table in the manifest has a column default.
5. **Compare.** Export the same tables in the same way. Every file must be identical to the baseline.

A passing build with steps 3 and 4 proves that no deployed change relies on a default. An identical compare proves that no ID or other compared value changed.

## Acceptance Criteria

- `P-AC-1` A build from empty to `@2026.10` with `bin/deploy-staging` finishes with no errors.
- `P-AC-2` The Sqitch registry of that database lists the same changes as the baseline build.
- `P-AC-3` In that database, no primary key column of a table in the manifest has a column default.
- `P-AC-4` The CSV export of every table in the manifest equals the recorded baseline, leaving out the columns the manifest excludes.
- `P-AC-5` No deploy file inserts into a tracked table with an ID from `nextval` or from a computation such as `row_number()`.
- `P-AC-6` The baseline commit, the manifest with its Shape Shifter commit, the registry list and the SHA-256 of each baseline CSV are recorded.
- `P-AC-7` Calling `sead_utility.import_pending_results_chronologies` raises an error that says the function must be revised before use.

## Final Recommendation

Patch the eight changes, the results chronology change and the computed IDs, disable the results chronology import function, remove the ID defaults from tracked tables where they are created, and accept the result when a build from empty to `@2026.10` succeeds with the same deployed changes as the baseline, no tracked ID column has a default, and the tracked tables match the baseline export.
