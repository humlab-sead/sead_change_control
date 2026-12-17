# Phase 3 record: remove ID defaults from tracked tables

Task plan: [FIXED_IDS_FOR_TRACKED_TABLES_PHASE_3_TASK_PLAN.md](../FIXED_IDS_FOR_TRACKED_TABLES_PHASE_3_TASK_PLAN.md).

## Approvals (`T3.1`, recorded 2026-12-17, from the user's replies in the planning and implementation sessions)

| Item | Approved |
| --- | --- |
| Scratch database | `sead_staging_fixed_ids_phase3`, port 9033, starting from `empty`, same server as the baseline. For the first build. |
| Branch | `fix/fixed-ids-phase-2-inserts` (the current branch). |
| Operator | The user runs `bin/deploy-staging` (`T3.2`). |
| Read-only checks on the scratch database | Not stated separately in the reply. To be confirmed by the user before `T3.3`: `SELECT`s and `\copy ... to` as the deploy user, in read-only transactions (`default_transaction_read_only = on`). |
| Read-only checks on the baseline database | Not approved yet. Needed for the negative control of `V-5`, for `V-7`, and for baseline IDs in `T3.4`. |
| Not approved | Any write by an agent to a database; any query or deploy on `sead_staging` or production (except the read-only catalog query recorded in the task plan). A rebuild after a `T3.4` fix. |

## File checks (`T1.1`, `T2.1` to `T2.5`)

Script: `scripts/find_default_id_declarations.py`. Command, from the repository root:

```bash
python3 docs/proposals/FIXED_IDS_FOR_TRACKED_TABLES/scripts/find_default_id_declarations.py \
  --manifest docs/proposals/FIXED_IDS_FOR_TRACKED_TABLES/data/tracked_tables_manifest.tsv
```

### Before the edits (2026-12-17, commit `18f3f79`, deploy files unpatched): exit 1

`72 finding(s) in 6 file(s); 224 files and 75 tables checked`. By file:

| File | Findings |
| --- | --- |
| `sead_model/deploy/SEAD_DATABASE_MODEL/tables.sql` | 62 `(a)` |
| `sead_model/deploy/20251120_DDL_SITE_TYPES.sql` | 2 `(a)`: `tbl_site_type_groups`, `tbl_site_types` |
| `sead_model/deploy/20260212_DDL_PROPERTY_VALUE_TABLES.sql` | 2 `(a)`: `tbl_property_type_groups`, `tbl_property_types` |
| `sead_model/deploy/20260830_DDL_SUBMISSION_MODEL_REFACTOR.sql` | 2 `(a)`: `tbl_submissions`, `tbl_submission_tasks` |
| `dendrochronology/deploy/20231120_DML_DENDRO_MODEL.sql` | 2 `(a)`: `tbl_dendro_lookup`, `tbl_age_types` |
| `general/deploy/20190411_DDL_ASSIGN_SEQUENCES.sql` | 2 `(b)`: `set_as_serial` on `tbl_species_association_types`, `tbl_project_stages` |

### After the edits (2026-12-17, working tree, not yet committed): exit 0

`0 finding(s) in 0 file(s); 224 files and 75 tables checked`. Repeat on the commit that is built (`T3.2`).

Negative test of the script (outside the repository, in the scratchpad): a scratch file with `serial primary key` on `tbl_sites`, a `set_as_serial` call on `tbl_units` and an `alter table tbl_sites ... set default` gave three findings, one of each kind; a `bigserial` column on `tbl_analysis_values` (not tracked) gave none.

### Phase 2 search (`V-2`)

`scripts/find_unfixed_inserts.py` on the edited working tree: exit 0, `0 finding(s) in 0 file(s); 388 files and 75 tables checked`.

### Script quality (`V-9`)

`shellcheck scripts/check_pk_defaults.sh`: no output, exit 0. `python3 -m py_compile scripts/find_default_id_declarations.py`: exit 0.

## Build, export and compare (`T3.2`, `T3.3`)

Not run yet.
