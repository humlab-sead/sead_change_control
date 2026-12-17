# Phase 3 record: remove ID defaults from tracked tables

Task plan: [FIXED_IDS_FOR_TRACKED_TABLES_PHASE_3_TASK_PLAN.md](../FIXED_IDS_FOR_TRACKED_TABLES_PHASE_3_TASK_PLAN.md).

## Approvals (`T3.1`, recorded 2026-12-17, from the user's replies in the planning and implementation sessions)

| Item | Approved |
| --- | --- |
| Scratch database | `sead_staging_fixed_ids_phase3`, port 9033, starting from `empty`, same server as the baseline. For the first build. |
| Branch | `fix/fixed-ids-phase-2-inserts` (the current branch). |
| Operator | The user runs `bin/deploy-staging` (`T3.2`). |
| Read-only checks on the scratch database | Approved on 2026-12-17 while the build was running (user's reply): `SELECT`s and `\copy ... to` as the deploy user, in read-only transactions (`default_transaction_read_only = on`). |
| Read-only checks on the baseline database | Approved on 2026-12-17, same reply and same conditions, for the negative control of `V-5`, for `V-7`, and for baseline IDs in `T3.4`. |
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

## Build, export and compare (`T3.2`, `T3.3`, 2026-12-17)

### Build

- Commit: `acc9182` on branch `fix/fixed-ids-phase-2-inserts`, committed 13:37 local (not pushed; the branch already had an upstream). The scratch database `sead_staging_fixed_ids_phase3` was built after the commit: `sqitch.events` shows 12:39:22 to 12:43:47 UTC.
- `HEAD` before and after: `acc9182` both times. The reflog has no entry after the commit.
- Deploy files: no uncommitted change under any `*/deploy`, `*/verify`, `*/revert` folder or `sqitch.plan`.
- Command, run by the user from the repository root:

  ```bash
  ./bin/deploy-staging --create-database --source-type empty --target-db-name sead_staging_fixed_ids_phase3 \
    --deploy-to-tag @2026.10 --on-conflict drop --port 9033 --ignore-git-tags --verbose
  ```

- Exit status of the command: 0, reported by the user. Log, kept locally and not committed (`logs` is git-ignored): `logs/sead_staging_fixed_ids_phase3_build_20261217.log`.

### Checks (read-only, as the deploy user, `default_transaction_read_only = on`)

| Check | Command or method | Result |
| --- | --- | --- |
| `V-1` | `find_default_id_declarations.py` on the built commit (see above) | Exit 0, `0 finding(s) in 0 file(s); 224 files and 75 tables checked` |
| `V-2` | `find_unfixed_inserts.py` on the built commit | Exit 0, `0 finding(s) in 0 file(s); 388 files and 75 tables checked` |
| `V-3` | `grep -n -i -E "ERROR\|FATAL\|FAILED"` on the log; `sqitch.changes` and `sqitch.events` in the database | Pass: 0 matches in 773 lines; 164 `+ <change>` lines, the last `20261002_DML_ANALYSIS_ENTITY_AGES_PLAIN_BP @2026.10 .. ok`; `sqitch.changes` has 164 rows; `sqitch.events` has 164 `deploy` events and no `fail` event |
| `V-4` | `diff <(cut -f1-3 data/baseline_registry.tsv) <(cut -f1-3 <out>/registry.tsv)` | No difference. 164 rows. |
| `V-4`, second part | Rows whose `script_hash` differs | 15 changes, not the 16 the plan expected; see deviation 1. They are the 11 from Phase 2 and `sead_model:20251120_DDL_SITE_TYPES`, `sead_model:20260830_DDL_SUBMISSION_MODEL_REFACTOR`, `general:20190411_DDL_ASSIGN_SEQUENCES` and `dendrochronology:20231120_DML_DENDRO_MODEL`. No change was fixed under `T3.4`. |
| `V-5` | `scripts/check_pk_defaults.sh sead_staging_fixed_ids_phase3 data/tracked_tables_manifest.tsv` | Exit 0, `checked 75 tables, 0 with a default or sequence` |
| `V-5`, negative control | The same on `sead_staging_fixed_ids_baseline` | Exit 1, `checked 75 tables, 68 with a default or sequence`; 68 lines listed, as expected |
| `V-6` | `scripts/export_tracked_tables.sh sead_staging_fixed_ids_phase3 data/tracked_tables_manifest.tsv <out>` (75 tables, 164 registry rows), then `diff data/baseline_sha256.tsv <out>/sha256.tsv` | No difference, 75 tables |
| `V-7` | `select sead_utility.import_pending_results_chronologies('test')` | `ERROR:  sead_utility.import_pending_results_chronologies is no longer valid and must be revised before it is used` (psql exit 1) |
| `V-7`, second part | The four `\copy ... to` exports of Phase 2 `V-8` on both databases, then `diff -r` | No difference in `analysis_entities.csv`, `dataset_submissions.csv`, `dataset_contacts.csv` or `ecocodes.csv` |
| `V-8` | Review of this record | Pass on 2026-12-17: approvals are dated before the build (the commit is 13:37 local, the database was created at 13:39), and every check `V-1` to `V-9` has a result |
| `V-9` | See the script quality section | Pass |

`T2.3` (the guarded dendrochronology block) and the `tbl_submission_tasks` insert path are not run by the build. They are checked by `V-1` and review.

## Deviations

1. **15 changed hashes, not 16.** The plan listed `sead_model:SEAD_DATABASE_MODEL` among the changes with a new `script_hash`. Its `script_hash` is the same as in the baseline (`c0d3bba0...`), and `sead_model/deploy/SEAD_DATABASE_MODEL.sql` is unchanged. That file only loads `SEAD_DATABASE_MODEL/tables.sql` with `\i`, and Sqitch hashes only the file named in the plan. The edit to `tables.sql` is proved by `V-1` and `V-5` (no default in the built database), not by the hash.
2. **The working tree was not clean.** These files were uncommitted during the build and are unrelated to it: `bin/create-docs/README.md`, `bin/create-docs/comments_catalog.py`, `bin/create-docs/tests/test_comments_catalog.py`, `resources/excludes.txt`, `src/site_name_normalize.sql`, and the untracked `src/result_export.xlsx`, `src/sead_comments.sql`, `src/sead_sites.csv`, `src/site_raa_reconciliation.xlsx`. None is read by the build.
3. **The record and plan edits made after the commit** (approvals, ticks, this section) were uncommitted while the build ran. They are under `docs/` and are not read by the build.

## Acceptance criteria

| Criterion | Evidence |
| --- | --- |
| `PH3-AC-1` | `V-3`: log with no errors, exit status 0, 164 changes, no `fail` event |
| `PH3-AC-2` | `V-4`: same `project`, `change`, `change_id` rows as the baseline |
| `PH3-AC-3` | `V-1` (files) and `V-5` (database: 75 tables, 0 defaults or sequences; baseline: 68) |
| `PH3-AC-4` | `V-6`: 75 tables, `sha256.tsv` identical to the baseline |

The Phase 2 results still hold (`V-2`, `V-7`).
