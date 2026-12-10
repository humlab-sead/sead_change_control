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

Not run yet.

## Export runs (`T3.2`)

Not run yet.
