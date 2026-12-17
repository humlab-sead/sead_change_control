# Fixed IDs For Tracked Tables: Phase Plan

Source proposal: [Write Fixed IDs For Tracked Tables In All Sqitch Changes](./FIXED_IDS_FOR_TRACKED_TABLES.md). Background: [ID classification record](./SQITCH_CHANGE_ID_CLASSIFICATION.md) and issue [#486](https://github.com/humlab-sead/sead_change_control/issues/486).

## Summary

This plan orders the work in the proposal into four phases. First, record a baseline build and the manifest of tracked tables before any change file is edited. Next, write fixed IDs into the changes that take IDs from a sequence or compute them, and disable the results chronology import function, while the ID defaults are still in place. Then remove the ID defaults from tracked tables. Last, check every acceptance criterion against one final commit and write the release note.

Fixed IDs go in before the defaults are removed. A wrong ID then shows up as a compare difference, and a missed insert shows up as a build failure, so the two kinds of error are found in different phases.

## Problem

Eight changes insert tracked rows without an ID, one more does so by calling the results chronology import function, and one computes IDs with `row_number()`. Every tracked table still has an ID default, so nothing stops a change from relying on it. The proposal gives the target state and the checks. This plan fixes the order: the baseline must exist before any edit, and the compare must show that the new IDs are the same as before.

## Scope

Covered:

- the validation manifest and the baseline build at `@2026.10`
- the eight changes in #486 and the qualifier symbol IDs in `sead_model:20240924_DML_MEASURED_VALUES_LOOKUPS`
- fixed IDs in `bugs:20220916_DDL_RESULTS_CHRONOLOGY`, which calls `sead_utility.import_pending_results_chronologies` when it deploys
- disabling that function
- removing ID defaults from tracked tables, and fixing statements that then fail
- the final acceptance run, the evidence record and the release note

Not covered: everything in the proposal's Non-Goals, including UUID columns, tables that are not tracked, writers outside this repository, changes after their project's last tag, and the SIMS backfill and cutover. This plan also does not cover deploying to staging or production.

## Current Position

- Tracked tables declare their IDs as `serial primary key` in `sead_model/deploy/SEAD_DATABASE_MODEL/tables.sql`. `general:20190411_DDL_ASSIGN_SEQUENCES` calls `set_as_serial` for two tracked tables.
- The eight changes and the `row_number()` change are listed in #486 and in the classification record. That scan matched text patterns. It did not inspect statements built as strings and run with `execute`.
- Several deploy files call `setval`, `sync_sequences` or `set_as_serial` (for example lookups in `ceramics`, `dendrochronology`, `isotope`, `mal` and `general`). Which of these touch tracked tables has not been checked.
- `bin/deploy-staging` supports `--create-database --source-type empty --deploy-to-tag`, the build the proposal uses.
- On 2026-12-10, `dendrochronology:20241213_DML_SUBMISSION_LUND_LIVING_TREES_COMMIT` was moved before `@2026.10`. The baseline must include that plan change.
- The manifest and baseline record from Phase 1 are in [data/](./data/PHASE_1_BASELINE.md). The release note for this work is in [docs/RELEASE-NOTES.md](../../../RELEASE-NOTES.md), under "Fixed IDs for tracked tables".
- Assumption: the manifest and the baseline record go in a `data/` folder beside this plan, as in [REALIGN_BUGS_SITE_IDS](../../REALIGN_BUGS_SITE_IDS/data/), and the release note goes in [docs/RELEASE-NOTES.md](../../../RELEASE-NOTES.md). The Phase 1 task plan confirms these locations.

## Phase Plan

### Phase 1: Manifest And Baseline

**Status:** done on 2026-12-13, baseline commit `fbe28b5`. See the [baseline record](./data/PHASE_1_BASELINE.md).

**Goal**

Record the list of tracked tables and a baseline export of them from a build of the unchanged plan.

**Focus**

- Generate the manifest from the Shape Shifter standard target model and schema reference at a recorded Shape Shifter commit: table, primary key column and excluded columns (every `uuid` column and `date_updated`) for each of the 75 tables.
- Build from empty to `@2026.10` with `bin/deploy-staging`, without `--sync-sequences`, from a recorded commit with no edits under this proposal.
- Export every manifest table to CSV sorted by primary key, without the excluded columns, and record a SHA-256 for each file.
- Record the commit and the Sqitch registry list of deployed changes.

**Depends On**

- An approved scratch database name for the build (see Cross-Phase Rules).

**Outputs**

- The versioned manifest, with its Shape Shifter commit.
- The baseline record: commit, registry list and SHA-256 per table.
- A repeatable way to export and hash the manifest tables, used again in Phases 2 to 4.

**Acceptance Criteria**

- `PH1-AC-1` (from `P-AC-6`) The manifest lists 75 tracked tables, each with its primary key column and excluded columns, and names the Shape Shifter commit it was generated from.
- `PH1-AC-2` (from `P-AC-6`) The baseline build finished with no errors, and its commit, registry list and per-table SHA-256 values are recorded.
- `PH1-AC-3` (from `P-AC-4`) Running the export twice on the baseline database gives the same SHA-256 for every table.

**Validation Milestones**

- `VM-1` The manifest is checked against the classification record's list of tracked tables. Covers `PH1-AC-1`.
- `VM-2` The baseline build log has no errors, and the record has all fields. Covers `PH1-AC-2`.
- `VM-3` Exporting twice gives the same hashes. Covers `PH1-AC-3`.

**Task-Plan Handoff**

- Source criteria: `P-AC-4`, `P-AC-6`.
- Fixed: the baseline uses the unedited plan, `@2026.10`, no `--sync-sequences`. The CSV files are not kept; a failed compare is investigated by rebuilding from the recorded commit.
- The task plan decides how the manifest is generated and how the export is run, and confirms where the record is stored.
- Constraint: the build may write only to the approved scratch database.

**Readiness**

Ready for a task plan.

### Phase 2: Fixed IDs In Inserts

**Status:** done on 2026-12-17, built and checked on commit `e2d8c59` (branch `fix/fixed-ids-phase-2-inserts`, not yet merged into `dev`). See the [Phase 2 record](./data/PHASE_2_VALIDATION.md).

**Goal**

Make every insert into a tracked table write its ID, with the values from the baseline, while the defaults are still in place.

**Focus**

- Patch the eight changes in #486 so each insert lists the ID column and writes the baseline ID. This includes the `tbl_submission_tasks` insert inside `fn_migrate_submission`.
- Replace the `row_number()` IDs in `20240924_DML_MEASURED_VALUES_LOOKUPS` with the baseline ID-to-symbol pairs.
- Patch `bugs:20220916_DDL_RESULTS_CHRONOLOGY` to do its inserts itself, with IDs from two map files written from the baseline, instead of calling `sead_utility.import_pending_results_chronologies`. Do this before or together with disabling the function, because the build runs this change.
- Make `sead_utility.import_pending_results_chronologies` raise an error that says it must be revised before use.
- Search deploy files for `nextval` and computed IDs in inserts into manifest tables.

**Depends On**

- Phase 1 baseline record and export.

**Outputs**

- Patched change files with fixed tracked IDs.
- The disabled results chronology import function.
- A build from empty that matches the baseline with the defaults still in place.

**Acceptance Criteria**

- `PH2-AC-1` (from `P-AC-1`) A build from empty to `@2026.10` finishes with no errors.
- `PH2-AC-2` (from `P-AC-2`) Its registry lists the same changes as the baseline.
- `PH2-AC-3` (from `P-AC-4`) Its export of every manifest table equals the baseline.
- `PH2-AC-4` (from `P-AC-5`) No deploy file inserts into a manifest table with an ID from `nextval` or from a computation such as `row_number()`, and none of the ten changes leaves the ID out.
- `PH2-AC-5` (from `P-AC-7`) Calling `sead_utility.import_pending_results_chronologies` raises an error saying the function must be revised before use.

**Validation Milestones**

- `VM-4` Build, registry compare and export compare against the baseline. Covers `PH2-AC-1`, `PH2-AC-2`, `PH2-AC-3`.
- `VM-5` Search of deploy files, with the result recorded. Covers `PH2-AC-4`.
- `VM-6` The function is called in the scratch database and the error text is recorded. Covers `PH2-AC-5`.

**Task-Plan Handoff**

- Source criteria: `P-AC-1`, `P-AC-2`, `P-AC-4`, `P-AC-5`, `P-AC-7`.
- Fixed: old changes are patched in place; IDs come from the baseline build, not from staging or production.
- Constraint: no ID default is removed in this phase. A difference in the compare means a wrong ID in a patched file.
- The changes are listed in #486, including `bugs:20220916_DDL_RESULTS_CHRONOLOGY`, which was added on 2026-12-14; the task plan reads each one to find its inserts, including any inside functions.

**Readiness**

Ready for a task plan.

### Phase 3: Remove ID Defaults From Tracked Tables

**Status:** done on 2026-12-17, built and checked on commit `acc9182` (branch `fix/fixed-ids-phase-2-inserts`, not yet merged into `dev`). See the [Phase 3 record](./data/PHASE_3_VALIDATION.md).

**Goal**

Declare every tracked ID column as `integer` with no default where its table is created, so that a build fails if any change still relies on a default.

**Focus**

- Change the ID columns of manifest tables to `integer` with no default in the change that creates each table, including `tables.sql` and tracked tables created in later changes.
- Stop later changes from adding a default back, such as `set_as_serial` in `general:20190411_DDL_ASSIGN_SEQUENCES`.
- Remove or adjust statements that then fail, such as `setval` or sequence resets on tracked tables.
- Patch any insert the scan missed that this build exposes, with its baseline ID.

**Depends On**

- Phase 2: every known insert writes its ID, and the build matches the baseline.

**Outputs**

- Tracked tables without ID defaults in a build from empty.
- A list of the statements changed because a sequence no longer exists, and of any insert found only by this build.

**Acceptance Criteria**

- `PH3-AC-1` (from `P-AC-1`) A build from empty to `@2026.10` finishes with no errors.
- `PH3-AC-2` (from `P-AC-2`) Its registry lists the same changes as the baseline.
- `PH3-AC-3` (from `P-AC-3`) No primary key column of a manifest table has a column default.
- `PH3-AC-4` (from `P-AC-4`) Its export of every manifest table equals the baseline.

**Validation Milestones**

- `VM-7` Build and registry compare. Covers `PH3-AC-1`, `PH3-AC-2`.
- `VM-8` Catalog check of primary key defaults for every manifest table. Covers `PH3-AC-3`.
- `VM-9` Export compare against the baseline. Covers `PH3-AC-4`.

**Task-Plan Handoff**

- Source criteria: `P-AC-1` to `P-AC-4`.
- Fixed: defaults are removed where each table is created, not at the end of the plan. Sequence objects may stay. UUID defaults stay.
- Constraint: a build failure caused by a missing ID is fixed in the inserting change with the baseline ID, following the Phase 2 rule, and recorded.
- Open for the task plan: which of the deploy files that call `setval`, `sync_sequences` or `set_as_serial` touch tracked tables, and how `--sync-sequences` behaves on a table with no default. Neither changes the phase design.

**Readiness**

Ready for a task plan.

### Phase 4: Final Acceptance And Release Note

**Status:** done on 2026-12-17, built and checked on commit `f9bdbf6` (branch `fix/fixed-ids-phase-2-inserts`, not yet merged into `dev`). See the [Phase 4 record](./data/PHASE_4_VALIDATION.md) and the release note in [docs/RELEASE-NOTES.md](../../../RELEASE-NOTES.md).

**Goal**

Show that all proposal criteria hold on one final commit, and record the result.

**Focus**

- Run the full check (build, registry, defaults, compare, `nextval` and computed ID search, function call) on the final commit.
- Record the evidence beside the baseline record.
- Add a release note that names the patched changes as an exception to append-only history, as done for the Bugs site realignment.
- Update #486 with the result.

**Depends On**

- Phases 2 and 3 complete on the same branch.

**Outputs**

- One evidence record that covers `P-AC-1` to `P-AC-7`.
- The release note entry.

**Acceptance Criteria**

- `PH4-AC-1` (from `P-AC-1`, `P-AC-2`, `P-AC-3`, `P-AC-4`) On the final commit, the build finishes with no errors, the registry matches the baseline, no manifest primary key has a default, and every export equals the baseline.
- `PH4-AC-2` (from `P-AC-5`) The search for `nextval` and computed IDs in inserts into manifest tables finds none on the final commit.
- `PH4-AC-3` (from `P-AC-7`) The function call raises the expected error on the final build.
- `PH4-AC-4` (from `P-AC-6`) The record holds the baseline commit, manifest and Shape Shifter commit, registry list, baseline SHA-256 values and the final commit.
- `PH4-AC-5` The release notes record the patched changes as an exception to append-only history.

**Validation Milestones**

- `VM-10` Full check run on the final commit, results recorded. Covers `PH4-AC-1`, `PH4-AC-2`, `PH4-AC-3`.
- `VM-11` Record and release note reviewed for completeness. Covers `PH4-AC-4`, `PH4-AC-5`.

**Task-Plan Handoff**

- Source criteria: `P-AC-1` to `P-AC-7`.
- Fixed: the check runs on the commit that will be merged, not on earlier phase commits.
- Constraint: no staging or production deploy is part of this phase.

**Readiness**

Ready for a task plan.

## Cross-Phase Rules

- Build the baseline before any edit under this proposal, and do not change it later. If the plan changes for other reasons after Phase 1, rebuild the baseline from the new commit before continuing.
- Run every build with the same `bin/deploy-staging` options and on the same database server, so collation and server settings match the baseline.
- Write only to a scratch database that the user has named and approved. Each build needs its own approval. Never write to `sead_staging` or production.
- Every tracked ID written in a change file comes from the baseline build.
- Any difference in a compare stops the phase until it is explained and fixed.

## Validation Strategy

Every phase after Phase 1 uses the same three checks against the baseline: the build from empty finishes, the registry lists the same changes, and the export of each manifest table has the same SHA-256. Phase 3 adds the check that no manifest primary key has a default. Phase 2 adds the deploy-file search and the function call. Phase 4 runs all checks on the final commit. Exact commands, queries and scripts belong in the phase task plans.

## Final Recommendation

Start with the Phase 1 task plan, and get approval for a scratch database name before the baseline build.
