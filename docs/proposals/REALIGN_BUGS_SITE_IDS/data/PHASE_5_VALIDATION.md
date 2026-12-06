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

Approved command for the staging database, with the tag the user chose (`@2026.10`):

```bash
./bin/deploy-staging --create-database --source-type empty --target-db-name sead_staging_phase5 \
  --deploy-to-tag @2026.10 --on-conflict drop --port 9033 --sync-sequences --ignore-git-tags --verbose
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

The worktree has an uncommitted edit to `bugs/sqitch.plan` (SHA-256 `3ba56c05048c0e60104d93727f756641b4f8990677e03ff3eb103d1928f4603e`; committed version `e0e6edcd5f9c82a8…`). It moves the `@2026.10` tag line after `20261030_DML_REALIGN_BUGS_SITE_IDS`, so a deploy to `@2026.10` now includes Track B, and it moves the `@2026.04` and `@2025.02`/`@2026.02` lines. No change-request file changed. Commit this edit before the deployment so the tested plan is reproducible.

## Missing git tags

`git tag --list '@2026*'` shows only `@2026.04` and `@2026.10`. Other plan tags may also be missing; the operator records the list from the deploy log.

## Results

Not yet run. Fill in `V-3`–`V-9` of the [Phase 5 task plan](../REALIGN_BUGS_SITE_IDS_PHASE_5_TASK_PLAN.md) here.
