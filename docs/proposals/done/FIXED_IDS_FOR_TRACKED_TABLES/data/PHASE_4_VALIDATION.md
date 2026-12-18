# Phase 4 record: final acceptance

Task plan: [FIXED_IDS_FOR_TRACKED_TABLES_PHASE_4_TASK_PLAN.md](../FIXED_IDS_FOR_TRACKED_TABLES_PHASE_4_TASK_PLAN.md). This record covers `P-AC-1` to `P-AC-7` on one final commit.

## Approvals (`T1.1`, recorded 2026-12-17, from the user's answer in the implementation session)

| Item | Approved |
| --- | --- |
| Scratch database | `sead_staging_fixed_ids_final`, port 9033, starting from `empty`, same server as the baseline. |
| Operator | The user runs `bin/deploy-staging` (`T1.3`). |
| Read-only checks | `SELECT`s and `\copy ... to` as the deploy user (`humlab_admin`), in read-only transactions (`default_transaction_read_only = on`), on `sead_staging_fixed_ids_final` and `sead_staging_fixed_ids_baseline`. |
| Repository actions | Commit the Phase 4 task plan and push the branch `fix/fixed-ids-phase-2-inserts` (this also pushed the Phase 3 commits `acc9182` and `84e5e55`). |
| Not approved | Any write by an agent to a database; any query or deploy on `sead_staging` or production. A rebuild. |

The approval was given before the commit `f9bdbf6` (14:03:12 local) and the build (14:04 to 14:09 local).

## Baseline (`PH4-AC-4`, `P-AC-6`)

| Item | Value |
| --- | --- |
| Baseline commit | `fbe28b5` (see the [Phase 1 record](./PHASE_1_BASELINE.md)) |
| Baseline database | `sead_staging_fixed_ids_baseline`, built from `empty` to `@2026.10` without `--sync-sequences`, 164 changes |
| Manifest | [tracked_tables_manifest.tsv](./tracked_tables_manifest.tsv), 75 tables, generated at Shape Shifter commit `8b8ccb4e6de54eb9bd2b778fce8117040e3debf1` (first line of the file) |
| Registry list | [baseline_registry.tsv](./baseline_registry.tsv), 164 rows |
| SHA-256 per table | [baseline_sha256.tsv](./baseline_sha256.tsv), 75 tables |

SHA-256 of the three baseline files, checked on the final commit:

| File | SHA-256 |
| --- | --- |
| `tracked_tables_manifest.tsv` | `b1dbc72da6efd1b3413e59f8c0970578097b75a2a424ce021730f073c4964506` |
| `baseline_registry.tsv` | `e29b4202dbfb4bd138cf27af10f10e10e5324ae38f08931e32b812a52b928ac0` |
| `baseline_sha256.tsv` | `d35a340c27bd0a3e8a7aeebcc4a1fb330a66f0d7280ff18f2d8e33002b30cf78` |

`git log` for the three files shows only `6cad8d5` and `96ede5d` (Phase 1), so none changed after the baseline was recorded.

## Final commit (`T1.2`)

- Final commit `C`: **`f9bdbf643f3fec49534e8ee07c2a9a81ddfbaf6e`** on branch `fix/fixed-ids-phase-2-inserts`, pushed to `origin` before the build. It is the baseline `fbe28b5` plus `dev` at `cd2afd3` plus the Phase 2 to 4 commits.
- `origin/dev` is at `cd2afd3`, so `git log HEAD..origin/dev` printed nothing: `dev` has not moved.
- `git status --porcelain -- '*/deploy' '*/verify' '*/revert' '*/sqitch.plan'` printed nothing.
- The deploy files differ from `cd2afd3` in 18 files outside `docs/`: 16 deploy SQL files and the two map files `bugs/deploy/20220916_DDL_RESULTS_CHRONOLOGY/dataset_ids.csv` and `entity_ids.csv`. No change was made to a deploy file in Phase 4.

## Build (`T1.3`, 2026-12-17)

- `HEAD` before the build: `f9bdbf6`. `HEAD` after the build: `f9bdbf6` (`git rev-parse HEAD` and the reflog show no entry after the commit).
- Command, run by the user from the repository root:

  ```bash
  ./bin/deploy-staging --create-database --source-type empty --target-db-name sead_staging_fixed_ids_final \
    --deploy-to-tag @2026.10 --on-conflict drop --port 9033 --ignore-git-tags --verbose \
    2>&1 | tee docs/proposals/FIXED_IDS_FOR_TRACKED_TABLES/logs/sead_staging_fixed_ids_final_build.log; echo "exit=${PIPESTATUS[0]}"
  ```

- Exit status of the command: **0**, reported by the user. Log, kept locally and not committed (`logs` is git-ignored): `logs/sead_staging_fixed_ids_final_build.log`, 773 lines.
- `sqitch.events` shows the deploy from 13:04:43 to 13:09:03 UTC (14:04 to 14:09 local).

## Checks (read-only, as `humlab_admin`, `default_transaction_read_only = on`)

Paths for `scripts/` and `data/` are in `docs/proposals/FIXED_IDS_FOR_TRACKED_TABLES/`. Output folders are outside the repository and not committed.

| Check | Command or method | Result |
| --- | --- | --- |
| `V-1` | `find_unfixed_inserts.py --manifest data/tracked_tables_manifest.tsv` on `f9bdbf6` | Exit 0, `0 finding(s) in 0 file(s); 388 files and 75 tables checked` |
| `V-2` | `find_default_id_declarations.py --manifest data/tracked_tables_manifest.tsv` on `f9bdbf6` | Exit 0, `0 finding(s) in 0 file(s); 224 files and 75 tables checked` |
| `V-3` | `grep -n -i -E "ERROR\|FATAL\|FAILED"` on the log; `sqitch.changes` and `sqitch.events` in the database | Pass: 0 matches in 773 lines; 164 `+ <change>` lines, the last `20261002_DML_ANALYSIS_ENTITY_AGES_PLAIN_BP @2026.10 .. ok`; `sqitch.changes` has 164 rows; `sqitch.events` has 164 `deploy` events and 0 `fail` events; exit status 0 |
| `V-4` | `export_tracked_tables.sh sead_staging_fixed_ids_final data/tracked_tables_manifest.tsv <out>` (75 tables, 164 registry rows), then `diff <(cut -f1-3 data/baseline_registry.tsv) <(cut -f1-3 <out>/registry.tsv)` | No difference. 164 rows. |
| `V-4`, second part | Rows whose `script_hash` differs | 15 changes, the same as in Phase 3: `adna:20260201_DML_ADNA_ACCESSION_LINK`, `archaeobotany:20200315_DML_ECOCODE_ADD_SYSTEM_4`, `bugs:20190503_DML_DATINGLAB_ADD_UNKNOWN_LAB`, `bugs:20190503_DML_METHOD_ADD_BUGS_METHODS`, `bugs:20190503_DML_TAXA_ADD_SPECIES_ASSOC_TYPES`, `bugs:20220916_DDL_RESULTS_CHRONOLOGY`, `bugs:20220916_DDL_RESULTS_CHRONOLOGY_LOOKUPS`, `dendrochronology:20231120_DML_DENDRO_MODEL`, `general:20190411_DDL_ASSIGN_SEQUENCES`, `sead_model:20240924_DML_MEASURED_VALUES_LOOKUPS`, `sead_model:20251120_DDL_SITE_TYPES`, `sead_model:20260212_DDL_PROPERTY_VALUE_TABLES`, `sead_model:20260830_DDL_SUBMISSION_MODEL_REFACTOR`, `sead_model:20260830_DML_SUBMISSION_MODEL_MIGRATE`, `utility:20241112_DDL_RESULTS_CHRONOLOGY_IMPORT_UDF`. `sead_model:SEAD_DATABASE_MODEL` keeps its hash (see deviation 1). |
| `V-5` | `check_pk_defaults.sh sead_staging_fixed_ids_final data/tracked_tables_manifest.tsv` | Exit 0, `checked 75 tables, 0 with a default or sequence` |
| `V-6` | `diff data/baseline_sha256.tsv <out>/sha256.tsv` | No difference, 75 tables |
| `V-7` | `select sead_utility.import_pending_results_chronologies('test')` | `ERROR:  sead_utility.import_pending_results_chronologies is no longer valid and must be revised before it is used` (psql exit 1) |
| `V-8` | The four `\copy ... to` exports of the [Phase 2 plan](../FIXED_IDS_FOR_TRACKED_TABLES_PHASE_2_TASK_PLAN.md#validation-and-testing) on the baseline and final databases, then `diff -r` | No difference in `analysis_entities.csv` (163,311 lines), `dataset_submissions.csv` (143,906), `dataset_contacts.csv` (46,327) or `ecocodes.csv` (41,997) |
| `V-9` | `git diff --name-only f9bdbf6..HEAD \| grep -v '^docs/'` | Pass on 2026-12-17: after the docs commit `8dcd26c`, no file outside `docs/` differs between `f9bdbf6` and `HEAD` (only `RELEASE-NOTES.md`, the phase plan, the task plan and this record). Repeated on the last commit before the push, with the same result. |
| `V-10` | Review of this record and `sha256sum data/*.tsv` | Pass on 2026-12-17: `git log` for the three baseline files lists only `6cad8d5` and `96ede5d`; the three SHA-256 values in this record equal `sha256sum data/*.tsv`; the approval is dated before the commit `f9bdbf6` and the build; `V-1` to `V-9` have results |
| `V-11` | Review of the release note | Pass on 2026-12-17: `git diff` of `docs/RELEASE-NOTES.md` adds 8 lines and removes none; they name 16 changes (`project:change`), the function, the approval date 2026-12-10 and the exception; the link to this record resolves |

`T2.3` (the guarded block in `dendrochronology:20231120_DML_DENDRO_MODEL`) and the `tbl_submission_tasks` insert in `fn_migrate_submission` are not run by a build from empty. As in Phases 2 and 3, they are covered only by `V-1`, `V-2` and review.

## Deviations

1. **`sead_model:SEAD_DATABASE_MODEL` has the same `script_hash` as in the baseline.** Sqitch hashes only the file named in the plan, `sead_model/deploy/SEAD_DATABASE_MODEL.sql`, which loads the edited `SEAD_DATABASE_MODEL/tables.sql` with `\i`. The edit is shown by `V-2` and `V-5`, not by the hash. This is the same as Phase 3 deviation 1.
2. **The working tree was not clean.** These files were uncommitted during the build and are unrelated to it: `bin/create-docs/README.md`, `bin/create-docs/comments_catalog.py`, `bin/create-docs/tests/test_comments_catalog.py`, `resources/excludes.txt`, `src/site_name_normalize.sql`, and the untracked `src/result_export.xlsx`, `src/sead_comments.sql`, `src/sead_sites.csv`, `src/site_raa_reconciliation.xlsx`. None is a deploy file or `sqitch.plan`, and none is read by the build.
3. **The record, release note and plan edits are committed after `f9bdbf6`.** They are under `docs/` and are not read by the build. `V-9` checks that no later commit touches a file outside `docs/`.
4. **Read-only checks used `humlab_admin` on `humlabsead.srv.its.umu.se:9033`**, the deploy user and server named in the build log, as in the earlier phases. Every session set `default_transaction_read_only = on`.

## Acceptance criteria

| Criterion | Source | Evidence |
| --- | --- | --- |
| `PH4-AC-1` | `P-AC-1` to `P-AC-4` | `V-3` (build, exit 0, no errors, 164 changes); `V-4` (registry equals baseline); `V-2` and `V-5` (no default: files and database); `V-6` (all 75 tables equal the baseline) |
| `PH4-AC-2` | `P-AC-5` | `V-1`: 0 findings on `f9bdbf6` |
| `PH4-AC-3` | `P-AC-7` | `V-7`: the expected error on the final database |
| `PH4-AC-4` | `P-AC-6` | The Baseline and Final commit sections above, and `V-10` |
| `PH4-AC-5` | none | `V-11`: the release note in [RELEASE-NOTES.md](../../../../RELEASE-NOTES.md) |

| Proposal criterion | Phase 4 criterion | Result |
| --- | --- | --- |
| `P-AC-1` build finishes with no errors | `PH4-AC-1` | Pass |
| `P-AC-2` registry equals baseline | `PH4-AC-1` | Pass |
| `P-AC-3` no primary key default | `PH4-AC-1` | Pass |
| `P-AC-4` export equals baseline | `PH4-AC-1` | Pass |
| `P-AC-5` no `nextval` or computed ID in inserts | `PH4-AC-2` | Pass |
| `P-AC-6` baseline and manifest recorded | `PH4-AC-4` | Pass |
| `P-AC-7` function raises the error | `PH4-AC-3` | Pass |

The Phase 2 and 3 results still hold: `V-8` shows no difference in the four tables outside the manifest.

## Issue #486 (`T4.1`, 2026-12-17)

After the user approved the text, one comment was posted on [#486](https://github.com/humlab-sead/sead_change_control/issues/486#issuecomment-7807447402). It states the result, names `f9bdbf6` and links this record at commit `7394499`. The issue stays open; it closes when the branch is merged into `dev`.
