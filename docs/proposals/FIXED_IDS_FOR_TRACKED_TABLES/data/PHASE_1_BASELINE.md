# Phase 1 baseline record: manifest and baseline export

Task plan: [FIXED_IDS_FOR_TRACKED_TABLES_PHASE_1_TASK_PLAN.md](../FIXED_IDS_FOR_TRACKED_TABLES_PHASE_1_TASK_PLAN.md).

## Approvals (recorded 2026-12-10, from the user's message in the planning session)

| Item | Approved |
| --- | --- |
| Scratch database | `sead_staging_fixed_ids_baseline`, port 9033, starting from `empty`. |
| Operator | The user runs `bin/deploy-staging` (`T3.1`). |
| Read-only checks | `SELECT`s and `\copy ... to` on the scratch database as the deploy user, in read-only transactions (`default_transaction_read_only = on`). |
| Not approved | Any write by an agent to a database; any query or deploy on `sead_staging` or production. |

Build command (`T3.1`), run from the repository root:

```bash
./bin/deploy-staging --create-database --source-type empty --target-db-name sead_staging_fixed_ids_baseline \
  --deploy-to-tag @2026.10 --on-conflict drop --port 9033 --ignore-git-tags --verbose
```

## Manifest (`T1.1`, `T1.2`, 2026-12-10)

- Shape Shifter commit: `8b8ccb4e6de54eb9bd2b778fce8117040e3debf1` (no uncommitted changes in the model or `docs/sead/columns.csv`).
- Command, from this proposal folder:

  ```bash
  /data/roger/source/sead_shape_shifter/.venv/bin/python scripts/generate_manifest.py \
    --shape-shifter /data/roger/source/sead_shape_shifter --output data/tracked_tables_manifest.tsv
  ```

- Result: 75 tables written. Dropped, because it has no table in `columns.csv`: `abundance_element_group`.
- `tbl_property_types` excludes `uuid,date_updated`. 18 tables exclude a `uuid` column; every table excludes `date_updated`.

## Baseline build (`T3.1`)

### Run of 2026-12-13: used as the baseline

The user ran the build command above. Log, kept locally and not committed: `logs/sead_staging_fixed_ids_baseline.log`.

- Time: 14:31 to 14:35 local (13:31:05 to 13:35:24 UTC in `sqitch.changes`), 164 changes deployed.
- Result: the log has no `ERROR`, `FATAL` or `FAILED` lines. The last change, `20261002_DML_ANALYSIS_ENTITY_AGES_PLAIN_BP`, reported `ok`.
- `HEAD`: `bf01d0a`.
- The worktree had uncommitted changes outside `docs/`, which the task plan says stops the phase:

  | File | State | Used by the build |
  | --- | --- | --- |
  | `dendrochronology/deploy/20241031_DML_MIGRATE_DENDRO_SUBMISSION.sql` | Modified: `analysis_value_id` starts at 2310 instead of 1 | Yes. The deployed `script_hash` matches the worktree file, not `HEAD`. |
  | `adna/deploy/20250108_DML_SUBMISSION_ADNA_PILOT_COMMIT/analysis_value.gz` | Modified: `analysis_value_id` values renumbered (for example 72173 to 215) | Yes. The change script loads this file, and it was last written at 11:17, before the build. |
  | `dataset.gz.saved`, `method.gz.saved` in the same folder | Deleted | No |
  | `bin/shift_primary_key.py` and two uncompressed `analysis_value` files (`adna`, `dendrochronology`) | Untracked | No |

- Every other deployed change script matches its file in `HEAD` (`script_hash` compared for all registry rows).
- The two `bugs:@2023.12` payloads that the task plan expected to be rezipped are unchanged.

**Deviation, accepted 2026-12-13:** the build ran before the changes were committed. They were then committed unchanged (`3e8178d`, `919fb2c`, `c431787`, `fbe28b5`) and the database was kept instead of rebuilt.

**Baseline commit: `fbe28b5`.** Checked after the commits:

- All 164 deployed `script_hash` values match the change scripts in `fbe28b5`.
- No file outside `docs/` is uncommitted, and no file changed between `bf01d0a` and `fbe28b5` was modified after the build started. The data files are therefore the ones the build loaded.

`V-2` passes on this basis. The exit status of the command was not recorded; the log shows no errors.

## Export runs (`T3.2`, 2026-12-13)

`scripts/export_tracked_tables.sh` was run twice on the baseline database, into two empty folders outside the repository.

| Check | Result |
| --- | --- |
| Tables exported per run | 75 |
| `sha256.tsv`, run 1 against run 2 (`V-4`) | Identical |
| `registry.tsv`, run 1 against run 2 (`V-4`) | Identical |
| Registry rows (`V-3`) | 164: `adna` 3, `archaeobotany` 4, `bugs` 14, `ceramics` 5, `dendrochronology` 10, `facet` 34, `general` 38, `isotope` 2, `mal` 10, `sead_api` 6, `sead_model` 15, `security` 1, `subsystem` 6, `utility` 16 |
| Manifest without the `tbl_property_types.uuid` exclusion (`V-5`) | Stopped with exit 1: `tbl_property_types.uuid is a uuid column that the manifest does not exclude` |

Empty tables in the baseline (5): `tbl_chronologies`, `tbl_colours`, `tbl_dating_material`, `tbl_submission_tasks`, `tbl_submissions`.

The first run's files are saved as [baseline_sha256.tsv](./baseline_sha256.tsv) and [baseline_registry.tsv](./baseline_registry.tsv).

## Manifest check against the classification record (`VM-1`)

Both use 75 tracked tables, derived with the same rule. The [classification record](../SQITCH_CHANGE_ID_CLASSIFICATION.md) does not list all 75 by name. Every table it names is in the manifest, except `tbl_analysis_identifiers`, `tbl_analysis_notes` and the `tbl_analysis_*_values` family, which it describes as not tracked. It does not name `tbl_analysis_entity_ages`, `tbl_chronologies`, `tbl_colours` or `tbl_dating_material`.
