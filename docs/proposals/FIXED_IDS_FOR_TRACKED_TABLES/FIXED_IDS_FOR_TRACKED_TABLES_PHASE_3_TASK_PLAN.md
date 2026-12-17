# Fixed IDs For Tracked Tables: Phase 3 Task Plan — Remove ID Defaults From Tracked Tables

## Phase Summary

- **Phase:** 3, Remove ID Defaults From Tracked Tables, in the [phase plan](./FIXED_IDS_FOR_TRACKED_TABLES_PHASE_PLAN.md#phase-3-remove-id-defaults-from-tracked-tables). Source proposal: [FIXED_IDS_FOR_TRACKED_TABLES.md](./FIXED_IDS_FOR_TRACKED_TABLES.md).
- **Goal:** declare every tracked ID column as `integer` with no default where its table is created, so that a build from empty fails if any change still relies on a default.
- **Readiness:** **Validated**. The edits are known and checked by reading. On 2026-12-17 the user approved the scratch database `sead_staging_fixed_ids_phase3` and the branch `fix/fixed-ids-phase-2-inserts` (see `T3.1`). That approval covers the first build; a rebuild after a `T3.4` fix needs a new one.
- **Constraints:**
  - Old changes are patched in place (documented exception in `AGENTS.md`, which names "removes ID defaults from tracked tables where they are created").
  - Defaults are removed where each table is created, not at the end of the plan. Sequence objects of other tables stay. UUID defaults stay.
  - A tracked ID that a build exposes as missing is written with its baseline ID, as in Phase 2.
  - The user runs `bin/deploy-staging`. An agent never writes to `sead_staging` or production.
  - Do not rebuild or change the baseline. Do not change the `sqitch.plan` files, `bin/`, or the files in `data/` from Phase 1.
- **Dependencies:** Phase 2 is done on branch `fix/fixed-ids-phase-2-inserts` ([Phase 2 record](./data/PHASE_2_VALIDATION.md)); the baseline files `data/tracked_tables_manifest.tsv`, `data/baseline_sha256.tsv`, `data/baseline_registry.tsv`; `scripts/export_tracked_tables.sh` and `scripts/find_unfixed_inserts.py`; approval of a scratch database (`T3.1`).
- **Order:** do Area 1 first, so that its first run shows what is still to change. Area 2 follows. Area 3 needs Areas 1 and 2 committed.

Acceptance criteria:

1. `PH3-AC-1` (from `P-AC-1`) A build from empty to `@2026.10` finishes with no errors.
2. `PH3-AC-2` (from `P-AC-2`) Its registry lists the same changes as the baseline.
3. `PH3-AC-3` (from `P-AC-3`) No primary key column of a manifest table has a column default.
4. `PH3-AC-4` (from `P-AC-4`) Its export of every manifest table equals the baseline.

## Repository Findings

**Repository basis:** branch `fix/fixed-ids-phase-2-inserts` at `18f3f79` (upstream `origin/fix/fixed-ids-phase-2-inserts`), 2026-12-17. This branch holds the Phase 2 edits (`e2d8c59`) and is not merged into `dev`. Nine files are uncommitted; none is under a `*/deploy`, `*/verify`, `*/revert` folder, a `sqitch.plan` or `docs/` (modified: `bin/create-docs/README.md`, `bin/create-docs/comments_catalog.py`, `bin/create-docs/tests/test_comments_catalog.py`, `resources/excludes.txt`, `src/site_name_normalize.sql`; untracked: files in `src/`). There is no `graphify-out/graph.json` and no `.venv/bin/graphify` in this repository, so files were read and searched directly. Database facts come from one read-only catalog query on `sead_staging` as `sead_ro` (AGENTS.md allows this). No scratch database was queried.

| Evidence | Finding | Planning implication |
| --- | --- | --- |
| `sead_model/deploy/SEAD_DATABASE_MODEL.sql` | It loads `SEAD_DATABASE_MODEL/tables.sql`, `foreignkeys.sql`, `indexes.sql` and `grants.sql`. `SEAD_DATABASE_MODEL/archive/sequences.sql` is not loaded. | Only `tables.sql` creates the older tables. |
| `sead_model/deploy/SEAD_DATABASE_MODEL/tables.sql` | 62 of the 75 manifest tables are created here, each with `"<pk>" serial primary key`. None uses `bigserial`. `serial` gives `integer not null`, a sequence, a default and `owned by`. | `T2.1`: replace `serial primary key` with `integer primary key` on these 62 lines. The column type stays `integer`, so the exports do not change. |
| `sead_model/deploy/20251120_DDL_SITE_TYPES.sql`, `20260212_DDL_PROPERTY_VALUE_TABLES.sql`, `20260830_DDL_SUBMISSION_MODEL_REFACTOR.sql` | Six more manifest tables use `serial primary key`: `tbl_site_type_groups`, `tbl_site_types`, `tbl_property_type_groups`, `tbl_property_types`, `tbl_submissions`, `tbl_submission_tasks`. The other seven later tables (`tbl_value_*`, `tbl_data_providers`, `tbl_submission_states`, `tbl_submission_task_types`) already use `integer`/`int primary key`. | `T2.2`: six edits. 62 + 6 = 68 tables have a default today; 7 have none. |
| `dendrochronology/deploy/20231120_DML_DENDRO_MODEL.sql` | It creates `tbl_dendro_lookup` and `tbl_age_types` with `serial primary key`. Both are also in `tables.sql`. A guard at the top (`sead_utility.table_exists('public','tbl_dendro_lookup')` raises `GUARD`) stops the whole block, so it does not run in a build from empty. | `T2.3`: patch for consistency. The build cannot test this edit; the static check `V-1` does. |
| `general/deploy/20190411_DDL_ASSIGN_SEQUENCES.sql` | It calls `sead_utility.set_as_serial` for four tables. Two are tracked: `tbl_species_association_types` and `tbl_project_stages`. `set_as_serial` (`utility/deploy/20190401_DDL_UTILITY_SCHEMA.sql`) creates a sequence and sets the default when the column has none. | Without a change, this brings the default back on two tracked tables and fails `PH3-AC-3`. `T2.4`: remove those two calls and keep the other two (`tbl_sample_coordinates`, `tbl_sample_location_type_sampling_contexts` are not in the manifest). |
| `utility/deploy/20190407_DDL_UTILITY_SYNC_ALL_SEQUENCES.sql` | `sync_sequences(schema, table, column)` loops over `sead_utility.column_sequences`, which lists only columns that own a sequence, so a table without one is skipped. `sync_sequence(schema, table, column)` calls `pg_get_serial_sequence`, and raises a notice when it returns NULL. Neither fails. | The `sync_sequence` and `sync_sequences` calls on tracked tables in deploy files (`bugs`, `general`, `archaeobotany`, `ceramics`, `dendrochronology`, `isotope`, `mal`, `sead_model`) become no-ops. Leave them. `bin/deploy-staging --sync-sequences` calls `sync_sequences()` and is also safe. |
| `sead_model/deploy/20260830_DML_SUBMISSION_MODEL_MIGRATE.sql::fn_reset_sequence` | It calls `setval(pg_get_serial_sequence(...), ...)`. With no sequence the first argument is NULL. `setval` is strict (`pg_proc.proisstrict = t`, read-only query), so the call returns NULL and does not fail. It is called once, for `tbl_submissions`. | Leave it. It becomes a no-op. |
| `subsystem/deploy/20191217_DDL_CLEARINGHOUSE_TRANSPORT_SYSTEM.sql::clearing_house_commit.reset_public_sequence_ids` | It joins `pg_get_serial_sequence` for each table, so tables without a sequence drop out. Called by four commit changes (`adna`, `ceramics`, two in `dendrochronology`). The commit procedures insert with transported IDs (`insert into public.#TABLE# (#COLUMNS#)`). | Leave it. The build checks that these inserts supply IDs. |
| `subsystem/deploy/20191217_DDL_CLEARINGHOUSE_SYSTEM.sql` (lines 390, 1375) | The functions that copy the public schema into `clearing_house` tables carry `column_default` over only when it is not empty. | A column without a default gets none there. Not a failure. |
| `find_unfixed_inserts.py` on the current tree (read-only) | `0 finding(s) in 0 file(s); 388 files and 75 tables checked`. | Phase 2 left no known insert without an ID. Hidden ones show up as a `not-null` error in the build. |
| Search of `*/deploy` (excluding `archive/`) for `create table` of manifest tables, `set_as_serial`, `alter table ... set default`, `nextval` and `create sequence` | Besides the files above, only `utility/deploy/20190401_DDL_UTILITY_SCHEMA.sql` (the `set_as_serial` function) and `utility/deploy/20241112_DDL_RESULTS_CHRONOLOGY_IMPORT_UDF.sql` (a staging table, not tracked) create sequences. `facet` and `subsystem` serial columns are in the `facet` and `clearing_house` schemas. No `alter table` sets a default on a manifest table. | The patch list is complete: 72 statements in 6 files (62 + 6 + 2 + 2). A prototype of the static check found exactly these. |
| `bugs/deploy/20220916_DDL_RESULTS_CHRONOLOGY.sql` (line 302) | The comment "The fixed IDs do not move the sequences of the tracked tables" is wrong once tracked tables have no sequences. The `sync_sequences('public')` call under it still syncs the untracked tables. | `T2.5`: change the comment only. |
| `sead_model/deploy/SEAD_MODEL_COMMENTS/comments.sql` and the DDL files above | 142 comments say "Primary key (automatically incremented)", on tracked and untracked tables. | Not changed in this phase (see Risks). |
| `bin/deploy-staging`, `git pull &> /dev/null` before the deploy | The script runs under `set -e`; with no upstream the pull fails with no message. | The branch must be pushed with an upstream before the build (`T3.2`); record `HEAD` before and after. |
| `data/baseline_registry.tsv` | `script_hash` differs for every patched file. | Compare only `project`, `change`, `change_id` (`V-4`), then list the changed hashes. |

## Scope

**In scope:** the 70 declarations of tracked ID columns in 5 files (`T2.1` to `T2.3`); the two `set_as_serial` calls (`T2.4`); one comment (`T2.5`); two check scripts; one build, export and compare; the Phase 3 record.

**Out of scope:** `sead_model` comment text; sequences of tables that are not tracked; UUID defaults; `sync_sequence(s)` calls and `fn_reset_sequence` (no-ops, left as they are); the release note and issue #486 comment (Phase 4); changes after their project's last tag; `sqitch.plan` files, `bin/` scripts and the baseline files.

## Work Breakdown

Rule for every edit: change only the declaration of the ID column. Keep the column type `integer`, the `primary key` and every other column. Do not add `not null` or `generated`: `primary key` already implies `not null`.

### Area 1: Check Scripts

**Objective:** two checks that show what still has a default: one on the files, one on a database.

**Affected code:** `scripts/find_default_id_declarations.py` `NEW`, `scripts/check_pk_defaults.sh` `NEW`.

**Dependencies:** none. Run before Area 2.

**Tasks:**

* [x] `T1.1` **Change:** write the file check.
  * **Target:** `docs/proposals/FIXED_IDS_FOR_TRACKED_TABLES/scripts/find_default_id_declarations.py` `NEW`. Follow the layout of `scripts/find_unfixed_inserts.py` (argument `--manifest FILE`, comment blanking, `file:line: (x) text` output, exit 1 when anything is reported, read-only).
  * **Current → required:** no check exists for ID defaults → a script that reports (a) a `create table [if not exists] [public.]<manifest table>` whose primary key column line has `serial`, `bigserial`, `default` or `generated`; (b) a call of `set_as_serial(` for a manifest table; (c) an `alter table <manifest table> ... set default` or `... add generated`. Scan `*/deploy/**/*.sql` and skip any path with an `archive` folder.
  * **Implementation:** reuse `read_manifest` and the comment blanking from `find_unfixed_inserts.py` by copying the few lines, not by importing, so each script runs alone. Find the end of the `create table` column list by matching parentheses. Print the totals as `N finding(s) in M file(s); K files and T tables checked`. Run it on the current tree first and save the output for the record: it must report 72 findings in 6 files (62 in `tables.sql`; 2 each in `20251120_DDL_SITE_TYPES.sql`, `20260212_DDL_PROPERTY_VALUE_TABLES.sql`, `20260830_DDL_SUBMISSION_MODEL_REFACTOR.sql`, `20190411_DDL_ASSIGN_SEQUENCES.sql` and `20231120_DML_DENDRO_MODEL.sql`).
  * **Constraints:** do not match the non-tracked tables: `tbl_analysis_*_values`, `tbl_dataset_submissions` and others keep `serial`.
  * **Validation:** `V-1`, `V-9`.
* [x] `T1.2` **Change:** write the database check.
  * **Target:** `docs/proposals/FIXED_IDS_FOR_TRACKED_TABLES/scripts/check_pk_defaults.sh` `NEW`. Follow `scripts/export_tracked_tables.sh`: usage line, `set -euo pipefail`, `PGOPTIONS='-c default_transaction_read_only=on'`, `PGDATABASE` from the argument, plain-identifier check on manifest names.
  * **Current → required:** → `check_pk_defaults.sh DBNAME MANIFEST` reads each manifest table and prints one line for every table whose primary key column has a `column_default` in `information_schema.columns`, is an identity column (`is_identity = 'YES'`), or owns a sequence (`pg_get_serial_sequence('public.<table>', '<pk>') is not null`). Exit 1 if any line is printed or a table or column is missing; exit 0 otherwise. Print `checked N tables, M with a default or sequence` to stderr.
  * **Implementation:** one `psql -X -q -At -v ON_ERROR_STOP=1 -c` query per table, as in the export script. Read only.
  * **Validation:** `V-5`, `V-9`.

**Completion evidence:** `V-1` on the unpatched tree reports 72 findings; both scripts pass `V-9`.

### Area 2: Remove The Defaults

**Objective:** no change file declares a default on a tracked ID column or adds one back.

**Affected code:** `sead_model/deploy/SEAD_DATABASE_MODEL/tables.sql`, `sead_model/deploy/20251120_DDL_SITE_TYPES.sql`, `sead_model/deploy/20260212_DDL_PROPERTY_VALUE_TABLES.sql`, `sead_model/deploy/20260830_DDL_SUBMISSION_MODEL_REFACTOR.sql`, `dendrochronology/deploy/20231120_DML_DENDRO_MODEL.sql`, `general/deploy/20190411_DDL_ASSIGN_SEQUENCES.sql`, `bugs/deploy/20220916_DDL_RESULTS_CHRONOLOGY.sql`.

**Dependencies:** `T1.1` (its list of lines).

**Tasks:**

* [x] `T2.1` **Change:** declare the 62 tracked ID columns of `tables.sql` as `integer primary key`.
  * **Target:** `sead_model/deploy/SEAD_DATABASE_MODEL/tables.sql`, the 62 lines that `T1.1` reports for this file.
  * **Current → required:** `"<pk>" serial primary key,` → `"<pk>" integer primary key,`.
  * **Implementation:** edit only the reported lines, for example with `sed -i '<line>s/serial primary key/integer primary key/'` for each line. Check with `git diff --stat` (62 lines changed, 62 inserted) and by reading the diff: only the type word changes.
  * **Constraints:** leave the other 80 `serial` and `bigserial` lines (untracked tables) as they are.
  * **Validation:** `V-1`, `V-3`, `V-5`, `V-6`.
* [x] `T2.2` **Change:** declare the six later tracked ID columns as `integer primary key`.
  * **Target:** `20251120_DDL_SITE_TYPES.sql` (`site_type_group_id`, `site_type_id`; keep the aligned spacing of the column block), `20260212_DDL_PROPERTY_VALUE_TABLES.sql` (`property_type_group_id`, `property_type_id`), `20260830_DDL_SUBMISSION_MODEL_REFACTOR.sql` (`submission_id`, `submission_task_id`).
  * **Current → required:** `serial primary key` → `integer primary key` on these six lines. Leave `site_site_type_id`, `site_property_id`, `abundance_property_id` and `feature_property_id` (not tracked).
  * **Constraints:** the `20260212` change was patched in Phase 2 (`T2.5`: property type inserts); keep those edits.
  * **Validation:** `V-1`, `V-3`, `V-5`, `V-6`.
* [x] `T2.3` **Change:** declare the two ID columns in the dendrochronology model as `integer primary key`.
  * **Target:** `dendrochronology/deploy/20231120_DML_DENDRO_MODEL.sql`: `dendro_lookup_id` in `create table if not exists tbl_dendro_lookup` and `age_type_id` in `create table if not exists tbl_age_types`.
  * **Current → required:** `serial primary key` → `integer primary key`. Leave `dendro_id`, `dendro_date_id` and `dendro_date_note_id`.
  * **Constraints:** the build does not run this block (guard on `tbl_dendro_lookup`), so only `V-1` checks it.
  * **Validation:** `V-1`.
* [x] `T2.4` **Change:** stop `set_as_serial` from adding a default to two tracked tables.
  * **Target:** `general/deploy/20190411_DDL_ASSIGN_SEQUENCES.sql`.
  * **Current → required:** four `perform sead_utility.set_as_serial(...)` lines → remove the two for `tbl_species_association_types` and `tbl_project_stages`; keep the two for `tbl_sample_coordinates` and `tbl_sample_location_type_sampling_contexts`.
  * **Constraints:** keep the `do $$` block, the `GUARD` handler and the header. Do not edit `utility`. Add one line in the header `Notes` saying the two tracked tables are left out because tracked IDs have no default (issue #486).
  * **Validation:** `V-1`, `V-5`.
* [x] `T2.5` **Change:** correct the comment above the last `sync_sequences` call.
  * **Target:** `bugs/deploy/20220916_DDL_RESULTS_CHRONOLOGY.sql`, the comment `/* The fixed IDs do not move the sequences of the tracked tables */`.
  * **Current → required:** the comment → `/* Tracked tables have no sequences. This call only syncs the sequences of tables that are not tracked. */`. The call stays.
  * **Validation:** `V-4` (this change is among the changed hashes).

**Completion evidence:** `V-1` exits 0 and `V-2` still exits 0 on the edited tree.

### Area 3: Build, Compare And Record

**Objective:** show that the build from empty works without defaults and matches the baseline.

**Affected code:** `data/PHASE_3_VALIDATION.md` `NEW`; the phase plan status for Phase 3.

**Dependencies:** Areas 1 and 2 committed. `T3.1` before `T3.2`.

**Tasks:**

* [x] `T3.1` **Change:** get approval for the scratch database.
  * **Target:** approvals table in `data/PHASE_3_VALIDATION.md` `NEW`.
  * **Approved on 2026-12-17** (user's reply in the planning session): the scratch database `sead_staging_fixed_ids_phase3` for the first build, and work on the current branch `fix/fixed-ids-phase-2-inserts`. The reply named no read access to `sead_staging_fixed_ids_baseline`. Copy this into the record, and ask for that read access (the second sentence below) before `V-5`'s negative control, `V-7` and any `T3.4` fix.
  * **Implementation:** ask for `sead_staging_fixed_ids_phase3` on port 9033, the same server as the baseline, with `SELECT`s and `\copy ... to` as the deploy user, in read-only transactions (`default_transaction_read_only = on`). Ask for the same reads on `sead_staging_fixed_ids_baseline` (the negative control in `V-5`, the comparison in `V-7`, and baseline IDs for `T3.4`). Each rebuild after a fix needs its own approval. Stop if not approved. Earlier approvals do not carry over.
  * **Validation:** `V-8`.
* [x] `T3.2` **Change:** build from the committed edits.
  * **Target:** the approved database.
  * **Implementation:** commit Areas 1 and 2 on `fix/fixed-ids-phase-2-inserts` (or a branch made from it) so the build runs from clean deploy folders; push it with an upstream. Run `T1.1`'s check and `find_unfixed_inserts.py` on that commit (`V-1`, `V-2`). Record `HEAD` before and after the build; if they differ, the build does not count. The user runs, from the repository root:

    ```bash
    ./bin/deploy-staging --create-database --source-type empty --target-db-name sead_staging_fixed_ids_phase3 \
      --deploy-to-tag @2026.10 --on-conflict drop --port 9033 --ignore-git-tags --verbose
    ```

  * **Constraints:** no `--sync-sequences`. Keep the log locally (`logs/` is git-ignored).
  * **Validation:** `V-3`.
* [x] `T3.3` **Change:** run the database checks and compare with the baseline.
  * **Target:** `data/PHASE_3_VALIDATION.md`.
  * **Implementation:** run `V-4` to `V-7` as listed below. Export into a new folder outside the repository. Do not commit the CSV files.
  * **Constraints:** any difference stops the phase until it is explained and fixed. To see which rows differ, export the baseline database in the same way and `diff` the two CSV files.
  * **Validation:** `V-4`, `V-5`, `V-6`, `V-7`.
* [x] `T3.4` **Change (only if the build fails):** *Not needed: the build passed with no fix (2026-12-17).* write the ID in an insert that the build exposes.
  * **Target:** the change named in the error.
  * **Current → required:** an insert, `\copy` or function that leaves out a tracked ID, which fails with `null value in column "<pk>" ... violates not-null constraint` → the insert writes the ID the row has in the baseline database.
  * **Implementation:** find the row with a read-only query on `sead_staging_fixed_ids_baseline`; follow the Phase 2 rule (a `left join` or list that fails on a missing ID, never an inner join). Add the file to the list of expected changed hashes in `V-4` and to the record. Then repeat `V-1`, `V-2` and the build with a new approval.
  * **Constraints:** do not add a default back and do not change a table's ID declaration to make the build pass. If the fix would change any exported value, stop and report.
  * **Validation:** `V-1` to `V-7`.
* [x] `T3.5` **Change:** write the record and update the phase plan.
  * **Target:** `data/PHASE_3_VALIDATION.md` `NEW`; `FIXED_IDS_FOR_TRACKED_TABLES_PHASE_PLAN.md` (Phase 3 status line, as Phase 2 has).
  * **Implementation:** record approvals, commit, `HEAD` before and after, the build command, the `V-1` output before and after the edits, every check result, the list of changed hashes, any `T3.4` fix, and deviations (such as the uncommitted unrelated files and the build exit status if not captured). Add the Phase 3 status line with the build commit. Tick the tasks and the progress tracker here.
  * **Validation:** `V-8`.

**Completion evidence:** the committed record shows `V-1` to `V-9` passing on one commit.

## Acceptance-Criteria Coverage

| Criterion | Task IDs | Validation IDs | Expected evidence |
| --- | --- | --- | --- |
| `PH3-AC-1` | `T2.1`–`T2.4`, `T3.2`, `T3.4` | `V-3` | Build log with no errors; 164 deploys and no failure in the database |
| `PH3-AC-2` | `T3.2`, `T3.3` | `V-4` | Same `project`, `change`, `change_id` rows as the baseline |
| `PH3-AC-3` | `T1.1`, `T1.2`, `T2.1`–`T2.4`, `T3.3` | `V-1`, `V-5` | The file check exits 0; the database check reports 75 tables, none with a default or sequence; the baseline database reports 68 |
| `PH3-AC-4` | `T2.1`–`T2.4`, `T3.3` | `V-6` | `sha256.tsv` equal to `baseline_sha256.tsv`, 75 tables |

`V-2` and `V-7` show that the Phase 2 results still hold; they are not new criteria.

## Validation And Testing

All paths for `scripts/` and `data/` are in `docs/proposals/FIXED_IDS_FOR_TRACKED_TABLES/`. Run `V-1` and `V-2` from the repository root.

| ID | Check and target | Command or method | Covers | Expected result | Baseline |
| --- | --- | --- | --- | --- | --- |
| `V-1` | Declarations and `set_as_serial` in deploy files | `python3 scripts/find_default_id_declarations.py --manifest data/tracked_tables_manifest.tsv` | `PH3-AC-3` | Exit 0, no findings | Fail, as expected: a prototype in planning found 72 findings in 6 files; the script does not exist yet |
| `V-2` | Phase 2 search still passes | `python3 scripts/find_unfixed_inserts.py --manifest data/tracked_tables_manifest.tsv` | Existing behavior | Exit 0, `0 finding(s)` | Pass on 2026-12-17: 388 files, 75 tables |
| `V-3` | Build from empty | `T3.2` command; `grep -n -i -E "ERROR\|FATAL\|FAILED" <log>`; in the database `select count(*) from sqitch.changes` and `select count(*) from sqitch.events where event = 'fail'` | `PH3-AC-1` | No matches; 164 changes; 0 `fail` events | Not run: needs approval (`T3.1`) |
| `V-4` | Registry | `diff <(cut -f1-3 data/baseline_registry.tsv) <(cut -f1-3 <out>/registry.tsv)`; then list the rows whose `script_hash` differs | `PH3-AC-2` | No difference in the first. Exactly 16 changes in the second: the 11 from Phase 2 plus `sead_model:SEAD_DATABASE_MODEL`, `sead_model:20251120_DDL_SITE_TYPES`, `sead_model:20260830_DDL_SUBMISSION_MODEL_REFACTOR`, `general:20190411_DDL_ASSIGN_SEQUENCES`, `dendrochronology:20231120_DML_DENDRO_MODEL`, plus any change fixed in `T3.4` | Not run |
| `V-5` | No default on a tracked ID column | `scripts/check_pk_defaults.sh sead_staging_fixed_ids_phase3 data/tracked_tables_manifest.tsv`; negative control: the same on `sead_staging_fixed_ids_baseline` | `PH3-AC-3` | Phase 3 database: exit 0, `checked 75 tables, 0 with a default or sequence`. Baseline database: exit 1, 68 tables listed | Not run: script and database do not exist yet |
| `V-6` | Tracked tables | `scripts/export_tracked_tables.sh sead_staging_fixed_ids_phase3 data/tracked_tables_manifest.tsv <new folder outside the repository>`; then `diff data/baseline_sha256.tsv <out>/sha256.tsv` | `PH3-AC-4` | No difference, 75 tables | Not run |
| `V-7` | Phase 2 results still hold | Read-only: `select sead_utility.import_pending_results_chronologies('test')` on the Phase 3 database; and the four `\copy` exports and `diff -r` of `V-8` in the [Phase 2 plan](./FIXED_IDS_FOR_TRACKED_TABLES_PHASE_2_TASK_PLAN.md#validation-and-testing), with `sead_staging_fixed_ids_phase3` in place of `sead_staging_fixed_ids_phase2` | Existing behavior | Error text "no longer valid and must be revised"; no difference in the four files | Pass on `sead_staging_fixed_ids_phase2` on 2026-12-17 (Phase 2 record) |
| `V-8` | Record review | Read `data/PHASE_3_VALIDATION.md` | `PH3-AC-1`–`PH3-AC-4` | Approvals dated before the build; every check recorded; `HEAD` the same before and after | Not run |
| `V-9` | Script quality | `shellcheck scripts/check_pk_defaults.sh`; `python3 -m py_compile scripts/find_default_id_declarations.py` | `PH3-AC-3` | No output, exit 0 | `shellcheck` passes on `scripts/export_tracked_tables.sh`; new scripts do not exist yet |

**Result note for `V-4` (2026-12-17):** the second part found 15 changed hashes, not 16. `sead_model:SEAD_DATABASE_MODEL` keeps its hash because its file only loads `tables.sql` with `\i`, and Sqitch hashes only the named file. See deviation 1 in the [record](./data/PHASE_3_VALIDATION.md).

Planned tests and their inputs:

- `V-1` positive case: the edited tree. Negative case: the unedited tree (72 findings), run before `T2.1`. A manual extra case: restore one `serial primary key` line in a scratch copy and confirm the script reports it. Do not do this in the working tree.
- `V-5` positive case: the Phase 3 database. Negative case: the baseline database, which has defaults on 68 of 75 tables (the seven without are `tbl_data_providers`, `tbl_submission_states`, `tbl_submission_task_types`, `tbl_value_classes`, `tbl_value_qualifier_symbols`, `tbl_value_qualifiers`, `tbl_value_types`).

The build does not run `fn_migrate_submission` or the guarded dendrochronology model block, so `T2.3` and the task-insert path are checked only by `V-1` and review.

## Deliverables

| Deliverable | Target | Task IDs | Completion evidence |
| --- | --- | --- | --- |
| File check | `docs/proposals/FIXED_IDS_FOR_TRACKED_TABLES/scripts/find_default_id_declarations.py` `NEW` | `T1.1` | `V-1`, `V-9` |
| Database check | `docs/proposals/FIXED_IDS_FOR_TRACKED_TABLES/scripts/check_pk_defaults.sh` `NEW` | `T1.2` | `V-5`, `V-9` |
| Tracked tables without defaults | `sead_model/deploy/SEAD_DATABASE_MODEL/tables.sql`; `sead_model/deploy/20251120_DDL_SITE_TYPES.sql`, `20260212_DDL_PROPERTY_VALUE_TABLES.sql`, `20260830_DDL_SUBMISSION_MODEL_REFACTOR.sql`; `dendrochronology/deploy/20231120_DML_DENDRO_MODEL.sql` | `T2.1`–`T2.3` | `V-1`, `V-5`, `V-6` |
| `set_as_serial` calls removed | `general/deploy/20190411_DDL_ASSIGN_SEQUENCES.sql` | `T2.4` | `V-1`, `V-5` |
| Corrected comment | `bugs/deploy/20220916_DDL_RESULTS_CHRONOLOGY.sql` | `T2.5` | `V-4` |
| Fixes for inserts found by the build, if any | the changes named in the record | `T3.4` | `V-3`, `V-6` |
| Phase 3 record | `docs/proposals/FIXED_IDS_FOR_TRACKED_TABLES/data/PHASE_3_VALIDATION.md` `NEW` | `T3.1`–`T3.5` | `V-8` |
| Phase plan status | `docs/proposals/FIXED_IDS_FOR_TRACKED_TABLES/FIXED_IDS_FOR_TRACKED_TABLES_PHASE_PLAN.md` (Phase 3) | `T3.5` | Status line with the build commit |

## Progress Tracker

| Area | Status | Dependencies | Notes |
| --- | --- | --- | --- |
| Area 1: Check scripts | Done | None | `T1.1`, `T1.2` pass `V-9` (2026-12-17). `V-1` on the unpatched tree: 72 findings in 6 files, as planned. |
| Area 2: Remove the defaults | Done | `T1.1` | `T2.1` to `T2.5` done 2026-12-17 (commit `acc9182`): 70 declarations in 5 files, two calls in a sixth, one comment. `V-1` to `V-6` pass. |
| Area 3: Build, compare, record | Done | Areas 1 and 2, `T3.1` | Built, exported and compared 2026-12-17 on `acc9182`: `V-1` to `V-9` pass. `T3.4` was not needed. Record: [PHASE_3_VALIDATION.md](./data/PHASE_3_VALIDATION.md). |

## Definition Of Done

* [x] `PH3-AC-1` to `PH3-AC-4` have the evidence in the coverage table.
* [x] `V-1` to `V-9` pass and their results are in the record.
* [x] `V-1` was run on the unpatched tree and its output (72 findings) is in the record.
* [x] No `sqitch.plan`, `bin/` script or baseline file changed; no ID default was added anywhere; no CSV export is committed. (The uncommitted `bin/create-docs` edits predate this phase; see deviation 2 in the record.)
* [x] The Phase 2 results still hold (`V-2`, `V-7`).
* [x] Every change fixed under `T3.4`, if any, is named in the record with its baseline ID source.
* [x] The phase plan status for Phase 3 and this tracker are updated.
* [x] Deviations are recorded.
* [x] No unresolved question affects implementation, correctness or validation.

## Risks And Open Questions

- **The build cannot test two edits.** `T2.3` is in a block that a guard skips in a build from empty. `T2.1` is tested by the build, but the build does not run `fn_migrate_submission`. `V-1` covers the first; review covers the second.
- **A missed insert can still pass the build.** An insert that leaves out an ID now fails with a `not-null` error, so a build that passes shows that every executed insert supplies its ID. Code that never runs in a build (functions called later, changes after a project's last tag, the guarded dendro block) is checked only by `V-1` and `V-2`. The proposal accepts this.
- **Other writers fail.** Anything outside this repository that relies on the defaults fails after this phase. The proposal accepts this as a release constraint.
- **Comment text is now wrong for tracked tables.** 142 comments say "Primary key (automatically incremented)", in `SEAD_MODEL_COMMENTS/comments.sql` and the DDL files, on tracked and untracked tables alike. Editing them changes `comment on` statements for many tables and the shared generated documentation. Recommendation: leave them, and raise a separate issue or handle it in Phase 4 with the release note. This does not change any acceptance criterion.
- **The phase works on an unmerged branch.** `fix/fixed-ids-phase-2-inserts` is not merged into `dev`. The user confirmed on 2026-12-17 to continue on it, because Phase 4 needs Phases 2 and 3 on one branch and `bin/deploy-staging` needs an upstream. If the user wants Phase 2 merged first, rebase and rebuild first; do not change the plan.
- **The working tree has unrelated uncommitted files** (see Repository Findings). Phase 2 recorded this as a deviation. Commit only the files of this phase and record the state again.
- **The plan may change before the build.** Any change or plan edit on `dev` outside this phase makes the baseline stale; rebuild it first (phase plan cross-phase rule).
- If repository state differs from these findings during execution, stop and report the evidence instead of changing the design or broadening scope.
