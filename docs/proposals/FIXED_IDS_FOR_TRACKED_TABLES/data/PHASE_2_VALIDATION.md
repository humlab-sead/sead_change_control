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

## Build, export and compare (`T4.3`)

Not run yet. The checks `V-3` to `V-6` and `V-8` have no result.

## Deviations

None so far.
