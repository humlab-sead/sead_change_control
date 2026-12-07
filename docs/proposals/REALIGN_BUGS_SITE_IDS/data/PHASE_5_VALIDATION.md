# Phase 5 validation record: staging and full-plan rebuild

## Approvals (recorded 2026-12-06, from the user's message in the planning session)

| Item | Approved |
| --- | --- |
| Staging deployment | Database `sead_staging_phase5`, port 9033, starting from `empty`. |
| Scratch full-plan rebuild | Database `sead_staging_phase_scratch`. |
| Operator | `roger` runs `bin/deploy-staging`. |
| Read-only checks | `SELECT`s on both databases. |
| Record edits | Issue #460 and `docs/RELEASE-NOTES.md`. |
| `--ignore-git-tags` | Approved: git tags are missing; report them and continue. |
| Not approved | Production deployment; any write by an agent to a database. |

Command for the staging database, with the tag the user chose (`@2026.10`). `--sync-sequences` was removed on 2026-12-07 (see Results):

```bash
./bin/deploy-staging --create-database --source-type empty --target-db-name sead_staging_phase5 \
  --deploy-to-tag @2026.10 --on-conflict drop --port 9033 --ignore-git-tags --verbose
```

The scratch rebuild uses the same command with `--target-db-name sead_staging_phase_scratch`.

## Input hashes (2026-12-06, before deployment)

All nine Phase 4 inputs match their recorded values; full SHA-256:

| File | SHA-256 |
| --- | --- |
| `docs/proposals/REALIGN_BUGS_SITE_IDS/data/site_id_map.tsv` | `8a6430e0d6c849f4f0aa0eda16697dec28dbec1e6653c7f785770e242a6f312b` |
| 2023 `public.sql.gz` | `df754e5bcd4a60002ec8a47f6d3a20e2bb849879f44a242bb09a659fd069ae18` |
| 2023 `bugs_import.sql.gz` | `b59ce74f826c82ce79fa06baa993e7cb1738858ebc7ce6a02fc57299777c451d` |
| Track B deploy | `7550c801d2d29a6f24b8b89d06b38f254cd82b1d1d2489bdc638c6656bc8108e` |
| Track B verify | `2fb8d02c082929dddde160180fc28acccafef5eb17085d8bc7d61fd7837872db` |
| Track B revert | `7441a5443b022290d943bb0f2e85c5fb7d1f10ab71b87e0aa684ae5076c6c203` |
| Track B `site_id_map.sql` | `4eb30a136c558d37696aad7a1adbd146d8a4a2dca10a09bdb42f377748aec58b` |
| Track C snapshot | `83dc962c9914c4ff05862d8221e8cdc114779007177652c35dee9b9af23c8e6a` |
| 2023 wrapper (with comment note) | `57aafe5f46495a1315516c7bd364b253f93b7a42f1472ca89e53d26c4d408c21` |

## Change after Phase 4: `bugs/sqitch.plan`

Before deployment the worktree had an uncommitted edit to `bugs/sqitch.plan` (SHA-256 `3ba56c05048c0e60104d93727f756641b4f8990677e03ff3eb103d1928f4603e`; committed version `e0e6edcd5f9c82a8…`). It moves the `@2026.10` tag line after `20261030_DML_REALIGN_BUGS_SITE_IDS`, so a deploy to `@2026.10` now includes Track B, and it moves the `@2026.04` and `@2025.02`/`@2026.02` lines. No change-request file changed. It was committed in `71d036c`.

## Missing git tags

`git tag --list '@2026*'` shows only `@2026.04` and `@2026.10`. Other plan tags may also be missing; the operator records the list from the deploy log.

## Results

### Staging build, 2026-12-07 (`sead_staging_phase5`)

- **With `--sync-sequences`: failed** (`phase5_deploy.log`) in `adna` at `20250108_DML_SUBMISSION_ADNA_PILOT_COMMIT`, duplicate `analysis_value_id` 71959. Cause: the sync makes an empty table's next ID 2, so the dendro migration takes IDs 2–71959 and collides with the first fixed ADNA ID. Supported by the successful build, which has IDs 1–72183 without gaps (71,958 below the ADNA range). The failed database was replaced, so it was not inspected.
- **Without `--sync-sequences`: succeeded** (`phase5_deploy_no_sync_sequences.log`). The registry lists `20261030_DML_REALIGN_BUGS_SITE_IDS`, committed 2026-12-07 08:51 UTC.
- The log files are local and not committed. The log shows no missing-git-tag messages.
- Commit `3d0cd57` (isotope and radiocarbon plans) was made a few minutes after this build. Whether the build already used those edits is not recorded.

### Read-only checks on staging, 2026-12-07

Run as `humlab_admin` with `default_transaction_read_only = on`, using `SELECT`s that load the crosswalk TSV as a `VALUES` list. `sqitch verify` was not run, because its script creates objects and only `SELECT`s were approved.

| Check | Result |
| --- | --- |
| `TSite` → `tbl_sites` links | 1,410 links, 1,410 distinct targets, all equal to the crosswalk, none without a site row. |
| Shared keys moved from their 2023 ID | 1,297 in the crosswalk used for the check. |
| 2019-only keys with a link; non-`TSite` rows pointing at `tbl_sites` | 0; 0. |
| `SITE000234` | 2278, Glanllynnau. |
| Mapped sites / locations / references / other records / sample groups | 1,410 / 2,820 / 2,164 / 2,583 / 1,585. |
| Orphans in the seven child tables; negative site IDs | 0; 0. |
| Total sites | 3,462. |
| Track B marker table | 1,410 rows, all with original = crosswalk target, so no IDs moved. |
| `tbl_sites_site_id_seq` | `last_value` 6486, `is_called` true, `max(site_id)` 6486. |
| Deferrable foreign keys | 0 in `public`. 11 of 291 overall, all in `clearing_house`, which Track B does not change. |

**Site references:** the 2023 payload has 2,165 rows, including a duplicate pair (site 2898, source 9698; IDs 5351 and 6877). `general:20231129_DDL_MISSING_UNIQUE_CONSTRAINTS` is deployed after `@2023.12` and deletes ID 6877. Staging has 5351 only. The earlier 2,165 figure applies to a build that stops at `@2023.12`.

**Fingerprints for the comparison with the scratch build:** link set `ba6f22a018bd0b6dae8f6e3afa86e79a`; rows of mapped sites, ignoring `date_updated`: locations `4dcfe518de96f0440edd9f784a1b7cb7`, references `41c4b3d148e9db1d69d1ddd9f408b4d2`, other records `f821f17260f2d502e17b343ab20ae69b`, sample groups `908f93a97c937994cea43079d5fc84b5`.

### Scratch rebuild, 2026-12-07 (`sead_staging_phase_scratch`)

`phase5_deploy_scrach.log` (local, not committed) shows a successful build. It lists the same 160 changes as the staging build, and both registries have identical change IDs and script hashes.

### `sqitch verify` on staging, 2026-12-07

Run by the operator from `20261030_DML_REALIGN_BUGS_SITE_IDS` (`sqitch_verify.log`, local): "Verified the realigned site-ID state." and "Verify successful". `sqitch verify` was not run on the scratch database.

### Staging and scratch comparison, 2026-12-07

The same read-only `SELECT`s were run on both databases.

- All counts, orphan checks, marker-table checks, and the site sequence state are identical to the staging results above.
- Identical fingerprints: site link set; mapped site rows (ignoring `date_updated` and `site_uuid`, `85c56058302b9360c94b54c4964ba5ce`); site locations; site references; the whole ledger by table, identifier, and reference (703,750 rows, `7d70dd4b8ecedcf225241f1b82415b82`).
- The first fingerprints for site other records and sample groups differed. A row comparison shows the same IDs and the same values in every column except `site_other_records_uuid` and `sample_group_uuid` (ignoring `date_updated`).
- `site_uuid` also differs between the two builds (checked on sites 2101 and 2278). These UUIDs are generated at build time, so they are not stable across rebuilds.

### Payload bytes

The `bugs:@2023.12` pre- and post-deploy hooks unzip and rezip the two 2023 payloads on every build, so the worktree shows them as modified. The SQL content equals the committed content:

| Content | SHA-256 of the decompressed SQL |
| --- | --- |
| `public.sql` | `c057f00eaf76600543aeb261365f02bac8147b65748c5c63b8efae15f8771762` |
| `bugs_import.sql` | `9f82fd87b2e2cd405b77c31876364abb54e98489e1b2539b24c9b009467a53e1` |

### Not run

- Application-level check of site 2278: not run.
- `sqitch verify` on the scratch database.
- Renumbering was not exercised in Phase 5: both databases were built from `empty`, where Track B moves no IDs. [PHASE_3_VALIDATION.md](./PHASE_3_VALIDATION.md) is the test of renumbering.
- Neither database is the shared `sead_staging`. Nothing was deployed to production.
