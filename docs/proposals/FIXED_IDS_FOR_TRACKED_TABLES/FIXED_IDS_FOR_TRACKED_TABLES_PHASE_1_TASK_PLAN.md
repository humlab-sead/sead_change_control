# Fixed IDs For Tracked Tables: Phase 1 Task Plan — Manifest And Baseline

## Phase Summary

- **Phase:** 1, Manifest And Baseline, in the [phase plan](./FIXED_IDS_FOR_TRACKED_TABLES_PHASE_PLAN.md#phase-1-manifest-and-baseline). Source proposal: [FIXED_IDS_FOR_TRACKED_TABLES.md](./FIXED_IDS_FOR_TRACKED_TABLES.md).
- **Goal:** record the list of tracked tables and a baseline export of them from a build of the unchanged plan.
- **Readiness:** Validated. On 2026-12-10 the user approved the scratch database `sead_staging_fixed_ids_baseline`, with read-only queries and exports on it. `T2.1` copies this approval into the record.
- **Constraints:**
  - No change file, plan file or deploy script is edited in this phase.
  - The build runs from a commit with no uncommitted changes outside `docs/`.
  - The user runs `bin/deploy-staging`. An agent only reads the scratch database, in read-only transactions, and never writes to `sead_staging` or production.
  - The CSV exports are not committed. Only the manifest, the registry list, the hashes and the record are.
- **Dependencies:** the Shape Shifter repository at `/data/roger/source/sead_shape_shifter` with its `.venv`, and the user's approval of a scratch database.

Acceptance criteria:

1. `PH1-AC-1` (from `P-AC-6`) The manifest lists 75 tracked tables, each with its primary key column and excluded columns, and names the Shape Shifter commit it was generated from.
2. `PH1-AC-2` (from `P-AC-6`) The baseline build finished with no errors, and its commit, registry list and per-table SHA-256 values are recorded.
3. `PH1-AC-3` (from `P-AC-4`) Running the export twice on the baseline database gives the same SHA-256 for every table.

## Repository Findings

**Repository basis:** `sead_change_control` branch `dev` at `d984bc0a` and `sead_shape_shifter` branch `dev` at `8b8ccb4e`, both on 2026-12-10. The only uncommitted file in `sead_change_control` was the phase plan. Read-only checks were run as noted.

| Evidence | Finding | Planning implication |
| --- | --- | --- |
| `sead_shape_shifter/resources/target_models/sead_standard_model.yml` and `src/target_model/effective_identity.py::resolve_effective_identity` | Loading the model with `src.target_model.models.TargetModel` and keeping entities whose effective `identity_tracking` is `tracked` or `reconciled` gives 76 entities. Run during planning. | The generator uses the same resolver, so it stays in step with Shape Shifter. |
| `sead_shape_shifter/docs/sead/columns.csv` | 75 of the 76 tables are in the schema reference. `abundance_element_group` (classifier, `public_id: abundance_element_group_id`) has no table there, and `public.tbl_abundance_element_groups` does not exist in `sead_staging` (read-only check). For the other 75, `public_id` equals the single `is_pk = YES` column. | The generator drops entities with no table in `columns.csv` and lists them. 75 is the expected count. |
| `docs/sead/columns.csv` | 18 `uuid` columns in the 75 tables; only `tbl_property_types.uuid` does not end in `_uuid`. The file leaves out every `date_updated` column and some legacy table families (`sead_shape_shifter/docs/sead/README.md`). | Excluded columns are the `uuid` columns from `columns.csv` plus `date_updated`. The export takes the column list from the built database, not from `columns.csv`, and fails if it finds a `uuid` column the manifest does not exclude. |
| `bin/deploy-staging` options | `--create-database`, `--source-type empty`, `--target-db-name` (required), `--deploy-to-tag`, `--on-conflict [drop\|rename]`, `--port`, `--ignore-git-tags`, `--verbose`. `--sync-sequences` is off by default (`g_sync_sequences=NO`). | The baseline command leaves out `--sync-sequences`. |
| `git tag --list '@*'` against the `@` lines in `*/sqitch.plan` | Plan tags `@2000.00`, `@2024.12`, `@2025.01`, `@2025.02`, `@2025.04` and `@2026.02` have no git tag. | The build needs `--ignore-git-tags`, as in the Bugs Phase 5 build. |
| [REALIGN_BUGS_SITE_IDS/data/PHASE_5_VALIDATION.md](../REALIGN_BUGS_SITE_IDS/data/PHASE_5_VALIDATION.md) | Precedent: an approvals table, the exact `bin/deploy-staging` command with port 9033, logs kept locally, read-only checks with `default_transaction_read_only = on`. The `bugs:@2023.12` hooks rezip two payloads, so the worktree shows them as modified after a build. | Follow the same record layout. Expect and record the rezipped payloads; they are not edits. |
| `psql -U sead_ro ... sead_staging` | `sead_ro` cannot read schema `sqitch` (permission denied). Server 18.6, collation `en_US.utf8`. | The registry and the export are read as the deploy user with a read-only transaction, set through `PGOPTIONS`. |
| `bin/dump-table-data` | Writes every column of every table to CSV; no column exclusion or sort order. | Not usable for the compare. A new export script is needed. |
| `docs/proposals/REALIGN_BUGS_SITE_IDS/data/` | Validation records and data files for a proposal sit in a `data/` folder beside it. | Confirms the phase plan assumption: the manifest and record go in `FIXED_IDS_FOR_TRACKED_TABLES/data/`. |

## Scope

**In scope:**

- A manifest generator and the generated manifest.
- An export script that writes the sorted CSV files, their SHA-256 values and the Sqitch registry list.
- The baseline build at `@2026.10`, two exports of it, and the baseline record.

**Out of scope:** any edit to change files, plan files or `bin/` scripts; Phases 2 to 4; keeping the CSV files; deploying to `sead_staging` or production.

**Affected:** new files under `docs/proposals/FIXED_IDS_FOR_TRACKED_TABLES/scripts/` and `docs/proposals/FIXED_IDS_FOR_TRACKED_TABLES/data/`; one scratch database.

## Work Breakdown

### Area 1: Manifest Generator And Manifest

**Objective:** a versioned manifest of the 75 tracked tables, generated by a script that can be rerun.

**Affected code:** `scripts/generate_manifest.py` `NEW`, `data/tracked_tables_manifest.tsv` `NEW` (both under the proposal folder).

**Dependencies:** none.

**Tasks:**

* [x] `T1.1` **Change:** write the manifest generator.
  * **Target:** `docs/proposals/FIXED_IDS_FOR_TRACKED_TABLES/scripts/generate_manifest.py` `NEW`.
  * **Current → required:** no generator exists → a script that writes the manifest from a given Shape Shifter checkout.
  * **Implementation:** arguments `--shape-shifter PATH` and `--output FILE`. Add `PATH` to `sys.path`, load `resources/target_models/sead_standard_model.yml` into `src.target_model.models.TargetModel`, and keep entities where `resolve_effective_identity(spec).identity_tracking` is `tracked` or `reconciled`. Table name is `target_table` or the entity name. Read `docs/sead/columns.csv`: drop entities with no table there and print their names; fail if `public_id` is not the table's only `is_pk = YES` column. Excluded columns: the table's `uuid` columns from `columns.csv`, then `date_updated`. Write a first line `# shape_shifter_commit=<git rev-parse HEAD of PATH>` and then tab-separated `table_name`, `pk_column`, `excluded_columns` (comma-separated), sorted by table name. Run it with `/data/roger/source/sead_shape_shifter/.venv/bin/python`.
  * **Constraints:** reads only; writes only `--output`. Fails if the Shape Shifter checkout has uncommitted changes in the model or `columns.csv`, so the recorded commit matches the input.
  * **Validation:** `V-1`.
* [x] `T1.2` **Change:** generate and commit the manifest.
  * **Target:** `docs/proposals/FIXED_IDS_FOR_TRACKED_TABLES/data/tracked_tables_manifest.tsv` `NEW`.
  * **Current → required:** no manifest → 75 rows plus the commit line.
  * **Implementation:** run `T1.1`; keep the list of dropped entities for the record (`T3.2`).
  * **Validation:** `V-1`.

**Completion evidence:** the manifest has 75 rows, the dropped list is `abundance_element_group`, and `tbl_property_types` excludes `uuid` and `date_updated`.

### Area 2: Export Script

**Objective:** one command that exports the manifest tables and the registry of a database and hashes the files. Phases 2 to 4 reuse it.

**Affected code:** `scripts/export_tracked_tables.sh` `NEW`.

**Dependencies:** Area 1 (manifest format).

**Tasks:**

* [x] `T2.1` **Change:** get approval for the scratch database before any build.
  * **Target:** the approvals table in `data/PHASE_1_BASELINE.md` `NEW`.
  * **Current → required:** approval given in the planning session on 2026-12-10: database `sead_staging_fixed_ids_baseline`, with read-only `SELECT`s and `\copy ... to` on it as the deploy user. The user runs the `T3.1` build. Copy this into the approvals table of the record, with the date.
  * **Constraints:** stop and report if approval is not given. Do not reuse an approval from another proposal.
  * **Validation:** `V-6`.
* [ ] `T2.2` **Change:** write the export script.
  * **Target:** `docs/proposals/FIXED_IDS_FOR_TRACKED_TABLES/scripts/export_tracked_tables.sh` `NEW`.
  * **Current → required:** no export with exclusions and sort order → `export_tracked_tables.sh DBNAME MANIFEST OUTDIR`.
  * **Implementation:** `#!/bin/bash` with `set -euo pipefail` (shell-tooling rule). Connection from the standard `PGHOST`, `PGPORT` and `PGUSER` variables and `~/.pgpass`; no connection strings in the file. Set `PGOPTIONS='-c default_transaction_read_only=on'`. Skip `#` lines in the manifest. For each table: read its columns from `information_schema.columns` in `ordinal_position` order, drop the excluded columns, and fail if a remaining column has `data_type = 'uuid'` or the table or PK column is missing. Run `\copy (select <columns> from public.<table> order by <pk>) to 'OUTDIR/tables/<table>.csv' with (format csv, header)`. Write `OUTDIR/sha256.tsv` (table, row count, SHA-256 of the file) and `OUTDIR/registry.tsv` from `select project, change, change_id, script_hash from sqitch.changes order by project, change`.
  * **Constraints:** writes only under `OUTDIR`, which must be outside the repository (the CSV files are not kept); refuses an `OUTDIR` that already has files.
  * **Validation:** `V-3`, `V-4`, `V-5`.

**Completion evidence:** two runs on the same database give equal `sha256.tsv` files and 75 CSV files each.

### Area 3: Baseline Build And Record

**Objective:** the recorded baseline that later phases compare against.

**Affected code:** `data/PHASE_1_BASELINE.md` `NEW`, `data/baseline_sha256.tsv` `NEW`, `data/baseline_registry.tsv` `NEW`.

**Dependencies:** Areas 1 and 2, `T2.1` approval.

**Tasks:**

* [ ] `T3.1` **Change:** build the baseline database.
  * **Target:** the approved scratch database.
  * **Current → required:** none → a build from empty to `@2026.10` of the unchanged plan.
  * **Implementation:** commit the phase plan, this task plan and Areas 1 and 2 first, so the worktree has no uncommitted changes. Record `git rev-parse HEAD`. The user runs, from the repository root:

    ```bash
    ./bin/deploy-staging --create-database --source-type empty --target-db-name sead_staging_fixed_ids_baseline \
      --deploy-to-tag @2026.10 --on-conflict drop --port 9033 --ignore-git-tags --verbose
    ```

    Keep the log locally.
  * **Constraints:** no `--sync-sequences`. After the build, `git status` may show only the two `bugs:@2023.12` payloads rezipped by the hooks; record them. Any other change stops the phase.
  * **Validation:** `V-2`.
* [ ] `T3.2` **Change:** export twice and write the record.
  * **Target:** `data/PHASE_1_BASELINE.md`, `data/baseline_sha256.tsv`, `data/baseline_registry.tsv`, all `NEW`.
  * **Implementation:** run `T2.2` twice into two new folders under the session scratch area, compare the two `sha256.tsv` and `registry.tsv` files, then copy the first run's files to `data/`. The record holds: approvals; the `sead_change_control` commit; the Shape Shifter commit; the build command and its result; the list of dropped entities; the number of registry rows; the payload note from `T3.1`; the two export runs and whether they matched.
  * **Validation:** `V-4`, `V-6`.

**Completion evidence:** the record and both TSV files are committed, and the two exports match.

## Acceptance-Criteria Coverage

| Criterion | Task IDs | Validation IDs | Expected evidence |
| --- | --- | --- | --- |
| `PH1-AC-1` | `T1.1`, `T1.2` | `V-1` | Manifest with commit line and 75 rows; dropped list recorded |
| `PH1-AC-2` | `T2.1`, `T2.2`, `T3.1`, `T3.2` | `V-2`, `V-3`, `V-5`, `V-6` | Build log without errors; record with commit, `baseline_registry.tsv`, `baseline_sha256.tsv` |
| `PH1-AC-3` | `T2.2`, `T3.2` | `V-4` | Two export runs with identical `sha256.tsv` |

## Validation And Testing

| ID | Check and target | Command or method | Covers | Expected result | Baseline |
| --- | --- | --- | --- | --- | --- |
| `V-1` | Manifest content | Run `T1.1`; `grep -vc '^#' data/tracked_tables_manifest.tsv`; check the `tbl_property_types` row; check that the dropped list printed by the script is `abundance_element_group` | `PH1-AC-1` | 75; `uuid,date_updated` excluded; one dropped entity; commit line present | Pass for the table count (76 entities, 75 tables) in a read-only check during planning; script not yet written |
| `V-2` | Baseline build | User runs the `T3.1` command; check exit status 0 and search the log for `ERROR` and `FAILED` | `PH1-AC-2` | Exit 0; no matches | Not run: build not started |
| `V-3` | Registry list | `wc -l` on `registry.tsv`; check that it holds changes from every deployed project | `PH1-AC-2` | One row per deployed change; record the count | Not run: no baseline database |
| `V-4` | Export repeatability | Run `T2.2` twice; `diff` the two `sha256.tsv` and the two `registry.tsv` files | `PH1-AC-3` | No differences; 75 tables in each | Not run: no baseline database |
| `V-5` | Negative check of exclusions | In the export run, the script's `uuid` check passes on all 75 tables. Separately, run the script with a copy of the manifest that leaves `tbl_property_types.uuid` out of the excluded list | `PH1-AC-2` | Real manifest: no failure. Edited copy: the script stops with an error naming `tbl_property_types.uuid` | Not run |
| `V-6` | Record review | Read `data/PHASE_1_BASELINE.md` against the field list in `T3.2` | `PH1-AC-2` | Every field filled; approvals recorded before the build date | Not run |

## Deliverables

| Deliverable | Target | Task IDs | Completion evidence |
| --- | --- | --- | --- |
| Manifest generator | `docs/proposals/FIXED_IDS_FOR_TRACKED_TABLES/scripts/generate_manifest.py` `NEW` | `T1.1` | `V-1` passes |
| Manifest | `docs/proposals/FIXED_IDS_FOR_TRACKED_TABLES/data/tracked_tables_manifest.tsv` `NEW` | `T1.2` | 75 rows and commit line |
| Export script | `docs/proposals/FIXED_IDS_FOR_TRACKED_TABLES/scripts/export_tracked_tables.sh` `NEW` | `T2.2` | `V-4`, `V-5` pass |
| Baseline record | `docs/proposals/FIXED_IDS_FOR_TRACKED_TABLES/data/PHASE_1_BASELINE.md` `NEW` | `T2.1`, `T3.1`, `T3.2` | `V-6` passes |
| Baseline hashes | `docs/proposals/FIXED_IDS_FOR_TRACKED_TABLES/data/baseline_sha256.tsv` `NEW` | `T3.2` | Equals both export runs |
| Baseline registry | `docs/proposals/FIXED_IDS_FOR_TRACKED_TABLES/data/baseline_registry.tsv` `NEW` | `T3.2` | Equals both export runs |

## Progress Tracker

| Area | Status | Dependencies | Notes |
| --- | --- | --- | --- |
| Area 1: Manifest | Done | None | 2026-12-10: `V-1` passed (75 rows, `tbl_property_types` excludes `uuid,date_updated`, dropped `abundance_element_group`, commit line `8b8ccb4e`). |
| Area 2: Export script | In progress | Area 1 | 2026-12-10: `T2.1` approval recorded; `T2.2` script written, passes `bash -n`, `shellcheck` and the argument checks (OUTDIR inside the repository, OUTDIR not empty). `V-4` and `V-5` need the baseline database. |
| Area 3: Baseline | Not started | Areas 1 and 2, `T2.1` | |

## Definition Of Done

* [ ] `PH1-AC-1` to `PH1-AC-3` have the evidence in the coverage table.
* [ ] All six deliverables are committed; no CSV export is committed.
* [ ] `V-1` to `V-6` pass and their results are in the record.
* [ ] No change file, plan file or `bin/` script changed.
* [ ] The phase plan progress for Phase 1 is updated.
* [ ] Deviations, such as a different table count or extra files changed by the build, are recorded.

## Risks And Open Questions

- **The plan changes after the baseline.** Any plan or change-file commit on `dev` before Phase 2 is finished makes the baseline stale. Rebuild the baseline from the new commit (phase plan cross-phase rule).
- **Shape Shifter model changes.** A later model change can change the list of tracked tables. The manifest is fixed at its recorded commit for this proposal; a different list later is a new decision, not an update in place.
- **Text output of some types.** The compare assumes the same server and settings give the same CSV text for floats and timestamps. `V-4` checks this within one database; Phases 2 to 4 must use the same server.
- If repository state differs from these findings during execution, stop and report it instead of changing the design.
