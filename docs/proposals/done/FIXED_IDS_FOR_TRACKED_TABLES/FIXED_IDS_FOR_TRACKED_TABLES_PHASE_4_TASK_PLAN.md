# Fixed IDs For Tracked Tables: Phase 4 Task Plan — Final Acceptance And Release Note

## Phase Summary

- **Phase:** 4, Final Acceptance And Release Note, in the [phase plan](./FIXED_IDS_FOR_TRACKED_TABLES_PHASE_PLAN.md#phase-4-final-acceptance-and-release-note). Source proposal: [FIXED_IDS_FOR_TRACKED_TABLES.md](./FIXED_IDS_FOR_TRACKED_TABLES.md). Earlier task plans: [Phase 1](./FIXED_IDS_FOR_TRACKED_TABLES_PHASE_1_TASK_PLAN.md), [Phase 2](./FIXED_IDS_FOR_TRACKED_TABLES_PHASE_2_TASK_PLAN.md), [Phase 3](./FIXED_IDS_FOR_TRACKED_TABLES_PHASE_3_TASK_PLAN.md).
- **Goal:** show that all proposal criteria `P-AC-1` to `P-AC-7` hold on one final commit, record the result in one place, add the release note, and report the result on issue [#486](https://github.com/humlab-sead/sead_change_control/issues/486).
- **Readiness:** **Validated**. The phase plan marks Phase 4 ready. Every check reuses a script or command that Phases 1 to 3 ran and recorded. No design decision is open. Two approvals are gates inside the plan, not open decisions: the scratch database for the final build (`T1.1`) and posting the comment on #486 (`T4.1`).
- **Constraints:**
  - The check runs on the commit that will be merged, not on an earlier phase commit (phase plan, fixed). This plan builds a new database from that commit; the Phase 3 database does not count.
  - No change to any `*/deploy`, `*/verify`, `*/revert` file or `sqitch.plan` in this phase. If a check fails, stop and report; a fix belongs to Phase 2 or 3 and needs a new final run.
  - The user runs `bin/deploy-staging`. An agent writes to no database. Each build needs its own approval. No staging or production deploy.
  - Do not rebuild or change the baseline, the manifest or the files in `data/` from Phase 1.
  - Posting on #486 is visible to others: show the text to the user and post only after the user approves it.
- **Dependencies:** Phases 2 and 3 are done on branch `fix/fixed-ids-phase-2-inserts` ([Phase 2 record](./data/PHASE_2_VALIDATION.md), [Phase 3 record](./data/PHASE_3_VALIDATION.md)); the Phase 1 files `data/tracked_tables_manifest.tsv`, `data/baseline_registry.tsv`, `data/baseline_sha256.tsv`; the scripts in `scripts/`; the baseline database `sead_staging_fixed_ids_baseline` (for `V-8`).
- **Order:** Area 1, then Area 2, then Area 3, then Area 4.

Acceptance criteria:

1. `PH4-AC-1` (from `P-AC-1`, `P-AC-2`, `P-AC-3`, `P-AC-4`) On the final commit, the build finishes with no errors, the registry matches the baseline, no manifest primary key has a default, and every export equals the baseline.
2. `PH4-AC-2` (from `P-AC-5`) The search for `nextval` and computed IDs in inserts into manifest tables finds none on the final commit.
3. `PH4-AC-3` (from `P-AC-7`) The function call raises the expected error on the final build.
4. `PH4-AC-4` (from `P-AC-6`) The record holds the baseline commit, manifest and Shape Shifter commit, registry list, baseline SHA-256 values and the final commit.
5. `PH4-AC-5` The release notes record the patched changes as an exception to append-only history.

## Repository Findings

**Repository basis:** branch `fix/fixed-ids-phase-2-inserts` at `84e5e55`, 2 commits ahead of `origin/fix/fixed-ids-phase-2-inserts` (`acc9182`, `84e5e55` are not pushed). `dev` and `origin/dev` are both at `cd2afd3`, the parent of the first Phase 2 commit `e2d8c59`, so the branch is `dev` plus six commits. Planning date 2026-12-17. Uncommitted files were considered: the same nine unrelated files that the Phase 2 and 3 records list as deviations; none is under a `*/deploy`, `*/verify`, `*/revert` folder or a `sqitch.plan`. There is no `graphify-out/graph.json` in this repository, so files were read directly. One read-only query on `sead_staging` as `sead_ro` listed the scratch databases: `sead_staging_fixed_ids_baseline`, `_phase2`, `_phase3` exist; `sead_staging_fixed_ids_final` does not.

| Evidence | Finding | Planning implication |
| --- | --- | --- |
| `git diff --name-only cd2afd3..HEAD`, outside `docs/` | 18 files: 16 deploy SQL files and the two new map files `bugs/deploy/20220916_DDL_RESULTS_CHRONOLOGY/dataset_ids.csv`, `entity_ids.csv`. | The release note names these 16 changes and the two map files (`T3.2`). |
| `git diff --name-only acc9182..HEAD` | Only three files under `docs/proposals/FIXED_IDS_FOR_TRACKED_TABLES/`. | The deploy files are the ones Phase 3 built. Phase 4 changes no deploy file, so the expected results equal Phase 3's. |
| [Phase 3 record](./data/PHASE_3_VALIDATION.md), `V-4` | 15 changes have a `script_hash` different from the baseline. `sead_model:SEAD_DATABASE_MODEL` keeps its hash because Sqitch hashes only `SEAD_DATABASE_MODEL.sql`, which loads the edited `tables.sql` with `\i`. | `V-4` expects the same 15 changes. The release note still names `sead_model:SEAD_DATABASE_MODEL` (through `tables.sql`), so it lists 16 changes. |
| `git diff --name-only fbe28b5..cd2afd3` | One deploy change was added after the baseline: `utility:20261214_DML_NATIONAL_HERITAGE_SITE_REGISTER`. In `utility/sqitch.plan` it comes after `@2026.10`. | It is not deployed by the build to `@2026.10`; Phases 2 and 3 registry compares confirm it (164 rows). The baseline stays valid. |
| `scripts/find_unfixed_inserts.py` | Reports (a) inserts and `copy` on manifest tables without the ID column, and (b) `nextval`, `row_number(` or `max(<name>_id)` in a file that inserts into a manifest table. Read-only. | This is the search for `PH4-AC-2` (`V-1`). Run on the current tree: exit 0, `0 finding(s) in 0 file(s); 388 files and 75 tables checked`. |
| `scripts/find_default_id_declarations.py` | Reports tracked ID columns declared with `serial`, `bigserial`, `default` or `generated`, `set_as_serial` calls and `alter table ... set default` on manifest tables. | `V-2`. Run on the current tree: exit 0, `0 finding(s) in 0 file(s); 224 files and 75 tables checked`. |
| `scripts/check_pk_defaults.sh`, `scripts/export_tracked_tables.sh` | Read-only database checks (`default_transaction_read_only=on`). The export writes `tables/`, `sha256.tsv` and `registry.tsv` to a new folder. | `V-5`, `V-4`, `V-6`. `shellcheck` on both: exit 0. |
| [Phase 1 record](./data/PHASE_1_BASELINE.md) | Baseline commit `fbe28b5`; Shape Shifter commit `8b8ccb4e6de54eb9bd2b778fce8117040e3debf1`; 164 registry rows; 75 tables; build command and options. | The Phase 4 record links these facts and states the SHA-256 of the three baseline files (`T3.1`). |
| `git log -- data/*.tsv` | The three baseline files were last changed in `96ede5d` (Phase 1 record). SHA-256 now: `tracked_tables_manifest.tsv` `b1dbc72d…`, `baseline_registry.tsv` `e29b4202…`, `baseline_sha256.tsv` `d35a340c…`. | `V-10` checks that they did not change after Phase 1. |
| `docs/RELEASE-NOTES.md` | One document, `# Release Notes December 2023`. The Bugs exception was added there as two bullets that start "Repository correction (not a deployment), approved on 2026-12-06 as an exception to the rule that released change requests are not edited" and "Validation of that correction (…, not a production deployment)", under "Changes to BugsCEP data". | This exception touches eight projects, so its bullets go under `### Changes to CR Projects and Existing CRs`, in the same wording pattern (`T3.2`). |
| `AGENTS.md`, "Core Rules" | Already names this exception and links the proposal. | No change to `AGENTS.md`. |
| `bin/deploy-staging` | Runs `git pull` before the deploy and needs an upstream; options `--create-database`, `--source-type empty`, `--deploy-to-tag`, `--ignore-git-tags`, `--sync-sequences`. | Push the branch before the build (`T1.2`). Same options as Phases 1 to 3, no `--sync-sequences`. |
| `.gitignore` line 111 (`logs`) | `docs/proposals/FIXED_IDS_FOR_TRACKED_TABLES/logs/` is ignored. | Keep the build log there or in `logs/`; do not commit it. |
| `docs/proposals/README.md` | Lists this proposal as `Approved`. The completed Bugs realignment also stays `Approved`. | No change to the index or the proposal status in this phase. |
| Issue #486 (`gh issue view`, read-only) | Open, no comments. Lists the ten changes. | `T4.1` adds one comment. Closing the issue is left to the pull request into `dev` (`create_change_pr.py --closes 486`), which is out of scope. |

## Scope

**In scope:** one build from empty on the final commit; the checks `V-1` to `V-11`; the record `data/PHASE_4_VALIDATION.md`; the release-note bullets in `docs/RELEASE-NOTES.md`; the Phase 4 status in the phase plan; one comment on #486.

**Out of scope:** any edit to deploy, verify or revert files or `sqitch.plan`; the pull request and merge into `dev`; changing the proposal status or the proposals index; the 142 "Primary key (automatically incremented)" comments (mentioned in the release note as a known gap, see Risks); deploying to `sead_staging` or production; the SIMS backfill and cutover.

## Work Breakdown

### Area 1: Final Build

**Objective:** a database built from empty to `@2026.10` from the final commit, with the commit, `HEAD` and exit status recorded.

**Affected code:** none in the repository. The approved scratch database.

**Dependencies:** Phases 2 and 3 done (they are).

**Tasks:**

* [x] `T1.1` **Change:** get approval for the final build.
  * **Target:** approvals table in `data/PHASE_4_VALIDATION.md` `NEW`.
  * **Current → required:** no approval for Phase 4 → a dated approval from the user for: the scratch database `sead_staging_fixed_ids_final` (or another name the user gives; use that name everywhere below) on port 9033, the same server as the baseline, starting from `empty`; read-only `SELECT`s and `\copy ... to` as the deploy user (`default_transaction_read_only = on`) on that database and on `sead_staging_fixed_ids_baseline`.
  * **Constraints:** earlier approvals do not carry over. Stop if not approved. A rebuild needs a new approval.
  * **Validation:** `V-10`.
* [x] `T1.2` **Change:** fix the final commit and check it before the build.
  * **Target:** branch `fix/fixed-ids-phase-2-inserts`.
  * **Implementation:**
    1. Commit this task plan (docs only). The commit then at `HEAD` is the final commit `C`. Do not commit anything else before the build.
    2. `git fetch origin` and confirm `git log --oneline HEAD..origin/dev` prints nothing. If `dev` has moved, stop and report: the phase plan's cross-phase rule may require a new baseline.
    3. Confirm `git status --porcelain -- '*/deploy' '*/verify' '*/revert' '*/sqitch.plan'` prints nothing.
    4. `git push` so `C` is on `origin` (the record and the #486 comment link to it).
    5. Run `V-1` and `V-2` on `C`.
  * **Constraints:** if `V-1` or `V-2` reports anything, stop; do not edit deploy files in this phase.
  * **Validation:** `V-1`, `V-2`.
* [x] `T1.3` **Change:** build the final database.
  * **Target:** the approved database.
  * **Implementation:** record `git rev-parse HEAD` before. The user runs, from the repository root:

    ```bash
    ./bin/deploy-staging --create-database --source-type empty --target-db-name sead_staging_fixed_ids_final \
      --deploy-to-tag @2026.10 --on-conflict drop --port 9033 --ignore-git-tags --verbose \
      2>&1 | tee docs/proposals/FIXED_IDS_FOR_TRACKED_TABLES/logs/sead_staging_fixed_ids_final_build.log; echo "exit=${PIPESTATUS[0]}"
    ```

    Record the printed exit status (the baseline and Phase 2 runs did not record it). Record `HEAD` after; if it differs from `C`, the build does not count.
  * **Constraints:** no `--sync-sequences`. The log stays local.
  * **Validation:** `V-3`.

**Completion evidence:** `V-1`, `V-2` and `V-3` pass on `C`, and `HEAD` is `C` before and after the build.

### Area 2: Full Check On The Final Database

**Objective:** every database check of the proposal, run on the final database.

**Affected code:** none. Output folders outside the repository.

**Dependencies:** Area 1.

**Tasks:**

* [x] `T2.1` **Change:** run the database checks.
  * **Target:** `sead_staging_fixed_ids_final`; `sead_staging_fixed_ids_baseline` for `V-8`.
  * **Implementation:** run `V-4` to `V-8` as listed in Validation And Testing, with `PGHOST`, `PGPORT` and `PGUSER` set for the deploy user. Export into new folders outside the repository. Do not commit CSV files.
  * **Constraints:** any difference stops the phase until it is explained. To see which rows differ, export the baseline database in the same way and `diff` the CSV files. Do not fix anything in this phase.
  * **Validation:** `V-4`, `V-5`, `V-6`, `V-7`, `V-8`.

**Completion evidence:** `V-4` to `V-8` give the expected results.

### Area 3: Record, Release Note And Phase Plan

**Objective:** one record that covers `P-AC-1` to `P-AC-7`, a release note for the exception, and the phase plan marked done.

**Affected code:** `docs/proposals/FIXED_IDS_FOR_TRACKED_TABLES/data/PHASE_4_VALIDATION.md` `NEW`; `docs/RELEASE-NOTES.md`; `FIXED_IDS_FOR_TRACKED_TABLES_PHASE_PLAN.md`; this task plan.

**Dependencies:** Area 2.

**Tasks:**

* [x] `T3.1` **Change:** write the Phase 4 record.
  * **Target:** `data/PHASE_4_VALIDATION.md` `NEW`. Follow the layout of `data/PHASE_3_VALIDATION.md`: task-plan link, approvals, build, checks table, deviations, acceptance criteria.
  * **Implementation:** add a section **Baseline** with: baseline commit `fbe28b5` and a link to the [Phase 1 record](./data/PHASE_1_BASELINE.md); the manifest path, its Shape Shifter commit `8b8ccb4e6de54eb9bd2b778fce8117040e3debf1` (the first line of the manifest) and 75 tables; the registry list `data/baseline_registry.tsv` (164 rows); the per-table SHA-256 values `data/baseline_sha256.tsv`; and the SHA-256 of each of those three files (`sha256sum data/*.tsv`). Add a section **Final commit** with `C`, its push, the `HEAD` checks and the `origin/dev` check from `T1.2`. Add the result of every check `V-1` to `V-9`. End with a table that maps `P-AC-1` to `P-AC-7` and `PH4-AC-1` to `PH4-AC-5` to their checks. List deviations, including the unrelated uncommitted files.
  * **Validation:** `V-10`.
* [x] `T3.2` **Change:** add the release-note bullets.
  * **Target:** `docs/RELEASE-NOTES.md`, section `### Changes to CR Projects and Existing CRs`, as a new group after "Mostly house cleaning changes", headed `Fixed IDs for tracked tables ([#486](https://github.com/humlab-sead/sead_change_control/issues/486))`.
  * **Current → required:** no entry → bullets that say:
    1. Repository correction (not a deployment), approved on 2026-12-10 as an exception to the rule that released change requests are not edited: these changes were patched in place so that every insert into a tracked table writes its ID — `adna:20260201_DML_ADNA_ACCESSION_LINK`, `archaeobotany:20200315_DML_ECOCODE_ADD_SYSTEM_4`, `bugs:20190503_DML_DATINGLAB_ADD_UNKNOWN_LAB`, `bugs:20190503_DML_METHOD_ADD_BUGS_METHODS`, `bugs:20190503_DML_TAXA_ADD_SPECIES_ASSOC_TYPES`, `bugs:20220916_DDL_RESULTS_CHRONOLOGY` (with the new map files `dataset_ids.csv`, `entity_ids.csv`), `bugs:20220916_DDL_RESULTS_CHRONOLOGY_LOOKUPS`, `sead_model:20240924_DML_MEASURED_VALUES_LOOKUPS`, `sead_model:20260212_DDL_PROPERTY_VALUE_TABLES`, `sead_model:20260830_DML_SUBMISSION_MODEL_MIGRATE`.
    2. The ID columns of the 75 tracked tables are declared `integer primary key` with no default where each table is created: `sead_model:SEAD_DATABASE_MODEL` (`tables.sql`), `sead_model:20251120_DDL_SITE_TYPES`, `sead_model:20260212_DDL_PROPERTY_VALUE_TABLES`, `sead_model:20260830_DDL_SUBMISSION_MODEL_REFACTOR`, `dendrochronology:20231120_DML_DENDRO_MODEL`; `general:20190411_DDL_ASSIGN_SEQUENCES` no longer calls `set_as_serial` on two tracked tables.
    3. `sead_utility.import_pending_results_chronologies` (`utility:20241112_DDL_RESULTS_CHRONOLOGY_IMPORT_UDF`) now raises an error saying it must be revised before use.
    4. Effect: a database built from these files has no ID default on tracked tables. Any writer outside this repository must supply tracked IDs. Existing databases are not changed; they get this state when rebuilt. Column comments that say "Primary key (automatically incremented)" are not yet updated for tracked tables.
    5. Validation (date, not a production deployment): a build from `empty` to `@2026.10` on commit `C` deploys the same 164 changes as the baseline (`fbe28b5`), no tracked ID column has a default, and all 75 tracked tables equal the baseline export. Details: link to `proposals/FIXED_IDS_FOR_TRACKED_TABLES/data/PHASE_4_VALIDATION.md`.
  * **Constraints:** leave the rest of the file unchanged. Use relative links from `docs/`, as the Bugs bullets do.
  * **Validation:** `V-11`.
* [x] `T3.3` **Change:** mark Phase 4 done.
  * **Target:** `FIXED_IDS_FOR_TRACKED_TABLES_PHASE_PLAN.md`: a `**Status:**` line under `### Phase 4`, in the form of Phases 2 and 3 (date, commit `C`, branch, link to the record); and in "Current Position", replace "No release note for this work exists yet." with a sentence that names the release note. This task plan: tick tasks, fill the progress tracker and the Definition Of Done.
  * **Validation:** `V-10`.
* [x] `T3.4` **Change:** commit Area 3 and check the commits after `C`.
  * **Implementation:** commit the files of `T3.1` to `T3.3` only (not the unrelated uncommitted files) and push. Run `V-9`.
  * **Validation:** `V-9`.

**Completion evidence:** `V-9`, `V-10` and `V-11` pass; the commits are pushed.

### Area 4: Report On Issue #486

**Objective:** #486 states the result and links the record.

**Affected code:** none. GitHub issue #486.

**Dependencies:** Area 3 pushed.

**Tasks:**

* [x] `T4.1` **Change:** post one comment on #486.
  * **Target:** `https://github.com/humlab-sead/sead_change_control/issues/486`.
  * **Implementation:** draft a short comment: the ten changes are patched, ID defaults are removed from the 75 tracked tables, the import function is disabled, the final build on `C` matches the baseline, a link to `data/PHASE_4_VALIDATION.md` on the branch at the pushed commit, and that the issue closes when the branch is merged into `dev`. Show the text to the user. After approval: `gh issue comment 486 --body-file - <<'EOF' … EOF`. Do not close the issue.
  * **Constraints:** no post without the user's approval.
  * **Validation:** `gh issue view 486 --json comments --jq '.comments[-1].body'` shows the posted text; add the comment URL to the record in a docs-only commit (still covered by `V-9`).

**Completion evidence:** the comment is on #486 and its URL is in the record.

## Acceptance-Criteria Coverage

| Criterion | Task IDs | Validation IDs | Expected evidence |
| --- | --- | --- | --- |
| `PH4-AC-1` | `T1.2`, `T1.3`, `T2.1` | `V-2`, `V-3`, `V-4`, `V-5`, `V-6` | Build exit 0, no errors, 164 changes; registry same as baseline; 0 of 75 tables with a default; `sha256.tsv` equal to the baseline |
| `PH4-AC-2` | `T1.2` | `V-1` | `0 finding(s)` on `C` |
| `PH4-AC-3` | `T2.1` | `V-7` | Error text "no longer valid and must be revised" |
| `PH4-AC-4` | `T3.1`, `T3.3` | `V-10` | The record names `fbe28b5`, the manifest and `8b8ccb4e…`, the registry file, the baseline SHA-256 file, their file hashes, and `C` |
| `PH4-AC-5` | `T3.2` | `V-11` | Bullets under `### Changes to CR Projects and Existing CRs` naming the 16 changes and the exception |

`V-8` checks rows outside the manifest that Phase 2 wrote; `V-9` checks the fixed decision that the merged commit has the checked deploy files. Neither is a new criterion.

## Validation And Testing

Paths for `scripts/` and `data/` are in `docs/proposals/FIXED_IDS_FOR_TRACKED_TABLES/`; run the commands from that folder unless stated. `<db>` is the approved final database; `<out>` is a new folder outside the repository.

| ID | Check and target | Command or method | Covers | Expected result | Baseline |
| --- | --- | --- | --- | --- | --- |
| `V-1` | `nextval`, computed IDs and missing IDs in deploy files | `python3 scripts/find_unfixed_inserts.py --manifest data/tracked_tables_manifest.tsv` on `C` | `PH4-AC-2` | Exit 0, `0 finding(s) in 0 file(s); 388 files and 75 tables checked` | Pass on `84e5e55`, 2026-12-17 |
| `V-2` | ID defaults in deploy files | `python3 scripts/find_default_id_declarations.py --manifest data/tracked_tables_manifest.tsv` on `C` | `PH4-AC-1` (`P-AC-3`, file side) | Exit 0, `0 finding(s) in 0 file(s); 224 files and 75 tables checked` | Pass on `84e5e55`, 2026-12-17 |
| `V-3` | Build from empty | `T1.3` command; `grep -n -i -E "ERROR\|FATAL\|FAILED" <log>`; on `<db>`: `select count(*) from sqitch.changes`, `select count(*) from sqitch.events where event = 'fail'` | `PH4-AC-1` (`P-AC-1`) | Exit 0; no matches; 164; 0 | Not run: needs `T1.1`. Phase 3 build on `acc9182` passed |
| `V-4` | Registry | `scripts/export_tracked_tables.sh <db> data/tracked_tables_manifest.tsv <out>`; `diff <(cut -f1-3 data/baseline_registry.tsv) <(cut -f1-3 <out>/registry.tsv)`; then list rows whose `script_hash` differs | `PH4-AC-1` (`P-AC-2`) | No difference; the same 15 changed hashes as Phase 3 `V-4` | Not run |
| `V-5` | Defaults in the database | `scripts/check_pk_defaults.sh <db> data/tracked_tables_manifest.tsv` | `PH4-AC-1` (`P-AC-3`) | Exit 0, `checked 75 tables, 0 with a default or sequence` | Not run |
| `V-6` | Tracked tables | `diff data/baseline_sha256.tsv <out>/sha256.tsv` (export from `V-4`) | `PH4-AC-1` (`P-AC-4`) | No difference, 75 tables | Not run |
| `V-7` | Disabled function | `PGOPTIONS='-c default_transaction_read_only=on' psql -X -d <db> -c "select sead_utility.import_pending_results_chronologies('test')"` | `PH4-AC-3` | psql exit 1 with `ERROR:  sead_utility.import_pending_results_chronologies is no longer valid and must be revised before it is used` | Not run |
| `V-8` | Rows outside the manifest | The four `\copy` exports and `diff -r` from Phase 2 `V-8` ([commands](./FIXED_IDS_FOR_TRACKED_TABLES_PHASE_2_TASK_PLAN.md#validation-and-testing)), with `<db>` in place of `sead_staging_fixed_ids_phase2` | Existing behavior | No difference in `analysis_entities.csv`, `dataset_submissions.csv`, `dataset_contacts.csv`, `ecocodes.csv` | Not run |
| `V-9` | Only docs change after `C` | From the repository root: `git diff --name-only <C>..HEAD \| grep -v '^docs/'` | Fixed decision: check on the merged commit | No output | Not run: `C` does not exist yet |
| `V-10` | Record review | Read `data/PHASE_4_VALIDATION.md`; `git log --oneline <C> -- data/tracked_tables_manifest.tsv data/baseline_registry.tsv data/baseline_sha256.tsv` lists only `6cad8d5` and `96ede5d`; `sha256sum data/*.tsv` equals the values in the record | `PH4-AC-4` | Every item of `PH4-AC-4` present; approval dated before the build; `V-1` to `V-9` recorded; file hashes match | Not run |
| `V-11` | Release note review | Read the new bullets in `docs/RELEASE-NOTES.md`; from `docs/`: `test -f proposals/FIXED_IDS_FOR_TRACKED_TABLES/data/PHASE_4_VALIDATION.md`; `git diff --stat` shows only additions in that file | `PH4-AC-5` | The 16 changes, the function, the approval date and the exception are named; the link resolves | Not run |

`fn_migrate_submission` and the guarded block in `dendrochronology:20231120_DML_DENDRO_MODEL` do not run in a build from empty. As in Phases 2 and 3, they are covered only by `V-1`, `V-2` and review.

## Deliverables

| Deliverable | Target | Task IDs | Completion evidence |
| --- | --- | --- | --- |
| Final database (not committed) | `sead_staging_fixed_ids_final` or the approved name | `T1.1`–`T1.3` | `V-3` |
| Phase 4 record | `docs/proposals/FIXED_IDS_FOR_TRACKED_TABLES/data/PHASE_4_VALIDATION.md` `NEW` | `T1.1`, `T3.1`, `T4.1` | `V-10` |
| Release note | `docs/RELEASE-NOTES.md`, `### Changes to CR Projects and Existing CRs` | `T3.2` | `V-11` |
| Phase plan status | `docs/proposals/FIXED_IDS_FOR_TRACKED_TABLES/FIXED_IDS_FOR_TRACKED_TABLES_PHASE_PLAN.md` (Phase 4, Current Position) | `T3.3` | Status line with `C` |
| This task plan, ticked | `docs/proposals/FIXED_IDS_FOR_TRACKED_TABLES/FIXED_IDS_FOR_TRACKED_TABLES_PHASE_4_TASK_PLAN.md` | `T3.3` | Tracker and Definition Of Done filled |
| Issue comment | #486 | `T4.1` | Comment URL in the record |

## Progress Tracker

| Area | Status | Dependencies | Notes |
| --- | --- | --- | --- |
| Area 1: Final build | Done | None | Approved and built 2026-12-17 on `f9bdbf6`, exit 0. `V-1` to `V-3` pass. |
| Area 2: Full check | Done | Area 1 | `V-4` to `V-8` pass 2026-12-17. 15 changed hashes, as in Phase 3. |
| Area 3: Record, release note, phase plan | Done | Area 2 | Committed `8dcd26c` 2026-12-17; `V-9` to `V-11` pass. |
| Area 4: Issue #486 | Done | Area 3 | Comment posted 2026-12-17 after approval: [comment](https://github.com/humlab-sead/sead_change_control/issues/486#issuecomment-7807447402). |

## Definition Of Done

* [x] `PH4-AC-1` to `PH4-AC-5` have the evidence in the coverage table, recorded in `data/PHASE_4_VALIDATION.md`.
* [x] `V-1` to `V-11` pass, all on the same final commit `C` (`V-9` for the later docs commits).
* [x] The record covers `P-AC-1` to `P-AC-7` in one table.
* [x] No deploy, verify or revert file, `sqitch.plan`, `bin/` script or baseline file changed in this phase; no CSV export or build log is committed.
* [x] The release note names the patched changes as an exception to append-only history.
* [x] The phase plan shows Phase 4 as done, and this tracker is updated.
* [x] #486 has the result comment, posted after the user's approval.
* [x] Deviations are recorded.
* [x] No unresolved question affects correctness or validation.

## Risks And Open Questions

- **`dev` may move before the merge.** If another change lands on `dev` and is placed before `@2026.10`, or edits a deployed change, the baseline is stale and the final check no longer applies to the merged result. `T1.2` checks this before the build. If it happens after the build, re-run this phase on the rebased branch; if the plan before `@2026.10` changed, rebuild the baseline first (phase plan cross-phase rule).
- **Docs commits after `C`.** The record and release note can only be committed after the build. `V-9` limits those commits to `docs/`, which the build does not read. Any later change outside `docs/` voids the final check.
- **Column comments are now wrong for tracked tables.** 142 comments say "Primary key (automatically incremented)". The phase plan does not include editing them, so this phase only states the gap in the release note. Recommendation: open a separate issue after this phase; ask the user before creating it.
- **Writers outside this repository fail** once they meet a database built from these files. The proposal accepts this; the release note states it.
- **Unrelated uncommitted files** are in the working tree (see Repository Findings). Commit only this phase's files and record them as a deviation, as Phases 2 and 3 did.
- If repository or database state differs from these findings during execution, stop and report the evidence instead of changing the design or broadening scope.
