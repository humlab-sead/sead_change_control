# Phase 2 record: fixed IDs in inserts

Task plan: [FIXED_IDS_FOR_TRACKED_TABLES_PHASE_2_TASK_PLAN.md](../FIXED_IDS_FOR_TRACKED_TABLES_PHASE_2_TASK_PLAN.md).

## Approvals (`T4.2`, recorded 2026-12-17, from the user's answers in the implementation session)

| Item | Approved |
| --- | --- |
| Scratch database | `sead_staging_fixed_ids_phase2`, port 9033, starting from `empty`, same server as the baseline. |
| Operator | The user runs `bin/deploy-staging` (`T4.3`). |
| Read-only checks on the scratch database | `SELECT`s and `\copy ... to` as the deploy user, in read-only transactions (`default_transaction_read_only = on`). |
| Read-only checks on the baseline database | The same reads on `sead_staging_fixed_ids_baseline`, for `T3.1` and `V-8`. |
| Not approved | Any write by an agent to a database; any query or deploy on `sead_staging` or production. |

## Search script (`T4.1`, `V-1`)

Script: `scripts/find_unfixed_inserts.py`. Command, from the repository root:

```bash
python3 docs/proposals/FIXED_IDS_FOR_TRACKED_TABLES/scripts/find_unfixed_inserts.py \
  --manifest docs/proposals/FIXED_IDS_FOR_TRACKED_TABLES/data/tracked_tables_manifest.tsv
```

### Before the edits (2026-12-17, commit `cd2afd3`, deploy files unpatched): exit 1

```text
adna/deploy/20260201_DML_ADNA_ACCESSION_LINK.sql:23: (a) insert into tbl_sample_group_description_types without sample_group_description_type_id
adna/deploy/20260201_DML_ADNA_ACCESSION_LINK.sql:60: (a) insert into tbl_sample_group_descriptions without sample_group_description_id
archaeobotany/deploy/20200315_DML_ECOCODE_ADD_SYSTEM_4.sql:127: (a) insert into tbl_ecocode_groups without ecocode_group_id
archaeobotany/deploy/20200315_DML_ECOCODE_ADD_SYSTEM_4.sql:146: (a) insert into tbl_ecocode_definitions without ecocode_definition_id
bugs/deploy/20190503_DML_DATINGLAB_ADD_UNKNOWN_LAB.sql:32: (a) insert into tbl_dating_labs without dating_lab_id
bugs/deploy/20190503_DML_METHOD_ADD_BUGS_METHODS.sql:39: (a) insert into tbl_methods without method_id
bugs/deploy/20190503_DML_TAXA_ADD_SPECIES_ASSOC_TYPES.sql:49: (a) insert into tbl_species_association_types without association_type_id
bugs/deploy/20220916_DDL_RESULTS_CHRONOLOGY_LOOKUPS.sql:22: (a) insert into tbl_project_stages without project_stage_id
bugs/deploy/20220916_DDL_RESULTS_CHRONOLOGY_LOOKUPS.sql:28: (a) insert into tbl_project_types without project_type_id
bugs/deploy/20220916_DDL_RESULTS_CHRONOLOGY_LOOKUPS.sql:34: (a) insert into tbl_methods without method_id
bugs/deploy/20220916_DDL_RESULTS_CHRONOLOGY_LOOKUPS.sql:44: (a) insert into tbl_projects without project_id
sead_model/deploy/20240924_DML_MEASURED_VALUES_LOOKUPS.sql:109: (b) row_number( in a file that inserts into a manifest table
sead_model/deploy/20260212_DDL_PROPERTY_VALUE_TABLES.sql:64: (a) insert into tbl_property_type_groups without property_type_group_id
sead_model/deploy/20260212_DDL_PROPERTY_VALUE_TABLES.sql:67: (a) insert into tbl_property_types without property_type_id
sead_model/deploy/20260830_DML_SUBMISSION_MODEL_MIGRATE.sql:336: (a) insert into tbl_submission_tasks without submission_task_id
utility/deploy/20241112_DDL_RESULTS_CHRONOLOGY_IMPORT_UDF.sql:157: (a) insert into tbl_datasets without dataset_id
utility/deploy/20241112_DDL_RESULTS_CHRONOLOGY_IMPORT_UDF.sql:227: (a) insert into tbl_analysis_entity_ages without analysis_entity_age_id
utility/deploy/20241112_DDL_RESULTS_CHRONOLOGY_IMPORT_UDF.sql:192: (b) max(analysis_entity_id) in a file that inserts into a manifest table
utility/deploy/20241112_DDL_RESULTS_CHRONOLOGY_IMPORT_UDF.sql:214: (b) max(analysis_entity_id) in a file that inserts into a manifest table
19 finding(s) in 10 file(s); 388 files and 75 tables checked
```

This is the 16 inserts without an ID in 9 files and the `row_number()` in `20240924_DML_MEASURED_VALUES_LOOKUPS` that the plan expects. The two `max(analysis_entity_id)` lines are in the utility function, which is one of the 9 files.

### After the edits (2026-12-17, worktree edits not yet committed): exit 0

```text
0 finding(s) in 0 file(s); 388 files and 75 tables checked
```

Repeat this run on the commit that is built (`T4.3`).

## Map files (`T3.1`, `V-2`, 2026-12-17)

Written with `\copy ... to` from `sead_staging_fixed_ids_baseline` as the deploy user in read-only transactions (`default_transaction_read_only = on`), ordered by dataset ID and analysis entity ID.

| File | Rows | Distinct values per column |
| --- | --- | --- |
| `bugs/deploy/20220916_DDL_RESULTS_CHRONOLOGY/dataset_ids.csv` | 1,387 | `count_sheet_code` 1,387; `dataset_id` 1,387 |
| `bugs/deploy/20220916_DDL_RESULTS_CHRONOLOGY/entity_ids.csv` | 6,808 | `physical_sample_id` 6,808; `analysis_entity_id` 6,808; `analysis_entity_age_id` 6,808 |

Cross-checks on the baseline database (read-only):

- Every distinct `count_sheet_code` in `bugs_import.results_chronology_import` has a `simpledate_<code>` dataset (0 missing). No code is empty or NULL.
- Every staging row with an `analysis_entity_id` has the same `physical_sample_id` and `dataset_id` in `tbl_analysis_entities` (0 differences).
- `tbl_analysis_entity_ages` has 6,808 rows, and all 6,808 join to a staging row.
- No accepted `physical_sample_id` occurs twice.
- `tbl_dataset_submissions.date_submitted` is a `text` column. The new block writes `now()` as text for type 8 and the text `2021-10-28` for type 3, as the function did.

## Build, export and compare (`T4.3`, 2026-12-17)

### Build

- Commit: `e2d8c59` on branch `fix/fixed-ids-phase-2-inserts`, pushed with an upstream. Committed 13:10 local; the database was created at 13:11 local.
- Command, run by the user from the repository root:

  ```bash
  ./bin/deploy-staging --create-database --source-type empty --target-db-name sead_staging_fixed_ids_phase2 \
    --deploy-to-tag @2026.10 --on-conflict drop --port 9033 --ignore-git-tags --verbose
  ```

- `HEAD` before and after: `e2d8c59` both times. The reflog shows no change to `HEAD` after the commit.
- Deploy files: no uncommitted change under any `*/deploy`, `*/verify`, `*/revert` folder or `sqitch.plan`.
- The deploy time is 12:11:50 to 12:16:19 UTC in `sqitch.events`.

### Checks (read-only, as the deploy user, `default_transaction_read_only = on`)

| Check | Command or method | Result |
| --- | --- | --- |
| `V-1` | `find_unfixed_inserts.py` on the built commit (see above) | Exit 0, `0 finding(s) in 0 file(s); 388 files and 75 tables checked` |
| `V-2` | See the map files section | Pass |
| `V-3` | `grep -n -i -E "ERROR|FATAL|FAILED" logs/build_log_201217.log`; the log is kept locally and not committed (`logs` is git-ignored). Also in the database: `sqitch.changes` has 164 rows, the last is `20261002_DML_ANALYSIS_ENTITY_AGES_PLAIN_BP`; `sqitch.events` has 164 `deploy` events and no `fail` event | Pass: 0 matches in 764 lines; 164 `+ <change> .. ok` lines; `bugs:20220916_DDL_RESULTS_CHRONOLOGY` and `utility:20241112_DDL_RESULTS_CHRONOLOGY_IMPORT_UDF` report `ok`. The exit status of the command was not recorded, as in the baseline run. |
| `V-4` | `diff <(cut -f1-3 data/baseline_registry.tsv) <(cut -f1-3 <out>/registry.tsv)` | No difference. 164 rows. |
| `V-4`, second part | Rows whose `script_hash` differs | Exactly 11: `adna:20260201_DML_ADNA_ACCESSION_LINK`, `archaeobotany:20200315_DML_ECOCODE_ADD_SYSTEM_4`, `bugs:20190503_DML_DATINGLAB_ADD_UNKNOWN_LAB`, `bugs:20190503_DML_METHOD_ADD_BUGS_METHODS`, `bugs:20190503_DML_TAXA_ADD_SPECIES_ASSOC_TYPES`, `bugs:20220916_DDL_RESULTS_CHRONOLOGY`, `bugs:20220916_DDL_RESULTS_CHRONOLOGY_LOOKUPS`, `sead_model:20240924_DML_MEASURED_VALUES_LOOKUPS`, `sead_model:20260212_DDL_PROPERTY_VALUE_TABLES`, `sead_model:20260830_DML_SUBMISSION_MODEL_MIGRATE`, `utility:20241112_DDL_RESULTS_CHRONOLOGY_IMPORT_UDF` |
| `V-5` | `scripts/export_tracked_tables.sh sead_staging_fixed_ids_phase2 data/tracked_tables_manifest.tsv <out>` (75 tables, 164 registry rows), then `diff data/baseline_sha256.tsv <out>/sha256.tsv` | No difference, 75 tables |
| `V-6` | `select sead_utility.import_pending_results_chronologies('test')` | `ERROR:  sead_utility.import_pending_results_chronologies is no longer valid and must be revised before it is used` (psql exit 1) |
| `V-7` | Review of this record | Pass on 2026-12-17: the approvals are dated before the build (the record was committed at 13:10 and the database created at 13:11), and every check `V-1` to `V-8` has a result |
| `V-8` | The four `\copy ... to` exports in the task plan on both databases, then `diff -r` | No difference in `analysis_entities.csv`, `dataset_submissions.csv`, `dataset_contacts.csv` or `ecocodes.csv` |

Other read-only observation: after the build, the sequences of `tbl_datasets`, `tbl_analysis_entities` and `tbl_analysis_entity_ages` equal their maximum IDs (92065, 223570 and 6809), so the final `sync_sequences` call in the chronology change worked.

`T2.4` (`fn_migrate_submission`) is not run by the build. It is checked only by review, `V-1` and the function being created.

## Deviations

1. **The exit status of the build command was not recorded.** The log shows no errors and the last change reports `ok`; `sqitch.events` has 164 deploys and no failure. The baseline run had the same gap and was accepted.
2. **The working tree was not clean.** These files were uncommitted during the build and are unrelated to it: `bin/create-docs/README.md`, `bin/create-docs/comments_catalog.py`, `bin/create-docs/tests/test_comments_catalog.py`, `resources/excludes.txt`, `src/site_name_normalize.sql`, and the untracked `src/result_export.xlsx`, `src/sead_comments.sql`, `src/sead_sites.csv`, `src/site_raa_reconciliation.xlsx`. None is a deploy file, and the build ran without `--sync-comments`.

## Acceptance criteria

| Criterion | Evidence |
| --- | --- |
| `PH2-AC-1` | `V-3` |
| `PH2-AC-2` | `V-4`: same `project`, `change`, `change_id` rows as the baseline |
| `PH2-AC-3` | `V-2`, `V-5`, `V-8` |
| `PH2-AC-4` | `V-1`: 16 inserts in 9 files plus one `row_number()` found before the edits, 0 findings after |
| `PH2-AC-5` | `V-6`: recorded error text |
