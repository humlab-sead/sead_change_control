# Phase 5 task plan: staging and sign-off

## Phase Summary

**Goal:** Confirm that the finalized correction works on staging and in a full-plan rebuild, and record the evidence for release review.

**Plan readiness:** **Validated, with one condition.** On 2026-12-06 the user gave the approvals the phase plan requires (recorded in [PHASE_5_VALIDATION.md](./data/PHASE_5_VALIDATION.md)). The condition, committing the `bugs/sqitch.plan` edit, was met in `71d036c`. The approvals were:

1. Approval to deploy to staging. Name the target database and the person who runs the deployment.
2. Approval for each named scratch rebuild database, with the operator who performs it.

Targets: staging `sead_staging_phase5` on port 9033, starting from `empty`; scratch `sead_staging_phase_scratch`; operator `roger`; deployment tag `@2026.10`; `--ignore-git-tags` approved.

**Constraints and dependencies:**

- Phase 4 is complete (all four `PH4-AC-*` criteria have evidence; see the [Phase 4 task plan](./REALIGN_BUGS_SITE_IDS_PHASE_4_TASK_PLAN.md)).
- The [repository agent rules](../../../../AGENTS.md) forbid agents from writing to any database. A permitted operator runs every deployment and rebuild. An agent may run read-only `SELECT`s only on a target the user names.
- Staging sign-off does not authorize production deployment.
- Use `bin/deploy-staging` for deployment. Do not replace it with ad hoc `sqitch` sequences.

**Sources:** [Approved proposal](./REALIGN_BUGS_SITE_IDS.md), [Phase 5](./REALIGN_BUGS_SITE_IDS_PHASE_PLAN.md#phase-5-staging-and-sign-off), [Phase 3 validation record](./data/PHASE_3_VALIDATION.md), [Phase 4 task plan](./REALIGN_BUGS_SITE_IDS_PHASE_4_TASK_PLAN.md).

**Acceptance criteria:**

- [x] `PH5-AC-1` (from `P-AC-5`): Staging and the full-plan rebuild agree on the approved IDs and ledger links; dependent references have no orphans, relevant counts are unchanged, and the site sequence is synchronized. *Evidence 2026-12-07: [PHASE_5_VALIDATION.md](./data/PHASE_5_VALIDATION.md).*
- [x] `PH5-AC-2` (from `P-AC-5`): The issue and release notes identify the mapping, final payload and ledger hashes, validation checks, and their results. *Evidence 2026-12-07: [PHASE_5_VALIDATION.md](./data/PHASE_5_VALIDATION.md).*

## Repository Findings

**Repository basis:** branch `site-identity-mismatch-realignment`, commit `b6aa91c7ef0859e347536b34b0117c82b2134656` (merge of PR #472), planning date 2026-12-06. The worktree was clean when inspected. `graphify-out/` was not present, so no graph query was used; findings come from reading the files below.

| Evidence | Finding | Planning implication |
| --- | --- | --- |
| [bin/deploy-staging.md](../../../../bin/deploy-staging.md), [docs/OPERATIONS.md](../../../OPERATIONS.md) | `bin/deploy-staging` creates a target database from `empty`, `db`, or `dump`, deploys to `latest` or a tag, writes a log under `logs/`, and takes `--sync-sequences`, `--display-status`, and `--on-conflict`. The docs say to prefer a fresh validation database over repairing a broken one. | Use `--create-database --source-type empty --deploy-to-tag @2026.10` for the full-plan rebuild. Keep the log path as evidence. |
| `bin/deploy-staging` and `sead_utility.sync_sequences()` | `--sync-sequences` also resets sequences of empty tables so the next ID is 2. In a build from `empty`, the dendro migration then takes IDs 2–71959 and the ADNA submission fails on its fixed ID 71959 (2026-12-07). | Do not pass `--sync-sequences` for builds from `empty`. Check sequence state directly in `V-5`. |
| [bugs/sqitch.plan](../../../../bugs/sqitch.plan) | The Track B entry `20261030_DML_REALIGN_BUGS_SITE_IDS` links issue #460; in the committed plan it is the last entry, and the uncommitted edit puts `@2026.10` after it. The 2023 payload `20231211_DML_SUBMISSION_BUGS_20231219_COMMIT` comes earlier. | A rebuild to `@2026.10` (which now follows Track B in the uncommitted plan edit) applies the corrected 2023 payload and then the Track B change, which must be a no-op on that state. |
| [Track B deploy](../../../../bugs/deploy/20261030_DML_REALIGN_BUGS_SITE_IDS.sql) | The deploy script creates the marker table `bugs_import._site_id_realign_20261030_state`, calls `sead_utility.sync_sequences('public')`, and rejects mixed or occupied states. The Phase 3 record shows the already-realigned start changes no IDs and only adds the marker table. | `V-5` must check that the rebuilt state keeps all IDs and that the marker holds original = new for all 1,410 keys. |
| [PHASE_3_VALIDATION.md](./data/PHASE_3_VALIDATION.md) | Track B and the snapshot were tested with `psql` in a scratch container, not through `sqitch deploy`, `verify`, and `revert`. The staging dump is a snapshot; nothing there describes live staging. The deploy and revert both synchronize `tbl_sites_site_id_seq` (`is_called = true`, decided 2026-12-06). | Phase 5 is the first run through `sqitch` and `bin/deploy-staging`. Record any behavior difference. Sequence checks expect `is_called = true` and `last_value >= max(site_id)`. |
| [Phase 4 task plan](./REALIGN_BUGS_SITE_IDS_PHASE_4_TASK_PLAN.md) `V-6` | Nine inputs have recorded SHA-256 prefixes: crosswalk `8a6430e0d6c849f4…`, payloads `df754e5bcd4a6000…` and `b59ce74f826c82ce…`, Track B deploy `7550c801d2d29a6f…`, verify `2fb8d02c082929dd…`, revert `7441a5443b022290…`, map `4eb30a136c558d37…`, snapshot `83dc962c9914c4ff…`, plus the 2023 wrapper (`57aafe5f46495a13…` with its comment note). | Re-hash the same files before deploying and record full hashes. A changed file means the affected Phase 3 checks must be repeated first. |
| `AGENTS.md` and `.github/instructions/features/deployment-release.instructions.md` | Staging is for validation; never suggest direct production deployment. A target named `staging` in `sqitch.conf` points at `sead_staging` on the staging server (port 5433). | Ask the approver to name the exact database. Do not default to `sead_staging`. |
| [Phase 3 record](./data/PHASE_3_VALIDATION.md) (`sead_staging_phase_3_2`) | That database already holds the replayed corrected 2023 state (sites 5644 sequence, 2,201 sites, no Track B). | It is not a Phase 5 result. It may serve as a read-only reference for expected counts only. |

**Open facts that approvals must settle (not discoverable from the repository):** the staging target database name and server, whether it starts from a dump or from an existing database (this decides whether Track B applies to the original-2023 state or is a no-op), and the scratch rebuild database name.

## Scope

**In scope:** Deploy the finalized correction to the approved staging target through `bin/deploy-staging`; run a full-plan rebuild in an approved scratch database; compare the two; run `sqitch verify`; record hashes, checks, results, and the Glanllynnau check in the issue and release notes.

**Out of scope:** Production deployment; the Phase 6 import guard and link-compatibility policy; changing any artifact (a changed artifact sends the work back to Phase 3/4); reintroducing the five 2019-only sites; the 2020 archive.

**Affected resources:** the approved staging database and scratch database; `logs/`; [issue #460](https://github.com/humlab-sead/sead_change_control/issues/460); [docs/RELEASE-NOTES.md](../../../RELEASE-NOTES.md); this plan; a new evidence file `data/PHASE_5_VALIDATION.md` (**NEW**).

## Work Breakdown

### Area 1: Authorize and prepare the targets

**Objective:** Both approvals are recorded and the artifacts are confirmed unchanged.

**Dependencies:** Phase 4 accepted; the user's approvals.

**Tasks:**

- [x] `T1.1` **Change:** Record the staging and scratch-rebuild approvals.
  - **Target:** `docs/proposals/REALIGN_BUGS_SITE_IDS/data/PHASE_5_VALIDATION.md` (**NEW**).
  - **Current → required:** No approval is recorded → the file names the staging database and server, the starting state (`dump`, `db`, or `empty`), the scratch rebuild database, the operator, and the date of each approval.
  - **Implementation:** Ask the user for the missing names. Copy their answer, without credentials.
  - **Constraints:** Do not guess `sead_staging` as the target. Do not write credentials or raw rows.
  - **Validation:** `V-1`.
- [x] `T1.2` **Change:** Confirm that the artifacts are the Phase 4 inputs and record full hashes.
  - **Target:** The nine Phase 4 `V-6` inputs and the 2023 wrapper.
  - **Current → required:** Hash prefixes are recorded → full SHA-256 values are recorded in `PHASE_5_VALIDATION.md` and match the prefixes.
  - **Implementation:** Run `sha256sum` on each file and compare. Confirm the deployed commit contains them (`git log -1`, `git status --short`).
  - **Constraints:** If any hash differs, stop and report; the affected Phase 3 checks must be repeated before Phase 5 continues.
  - **Validation:** `V-1`, `V-2`.

**Completion evidence:** `PHASE_5_VALIDATION.md` lists both approvals and the matching hashes.

### Area 2: Full-plan rebuild in a scratch database

**Objective:** A fresh build from the whole plan, including Track B, ends in the approved state.

**Dependencies:** Area 1 and the scratch-rebuild approval.

**Tasks:**

- [x] `T2.1` **Change:** Operator runs the full-plan rebuild.
  - **Target:** The approved scratch database; `bin/deploy-staging`.
  - **Current → required:** No rebuild exists → a database built with `--create-database --source-type empty --deploy-to-tag @2026.10`, with its log saved under `logs/`.
  - **Implementation:** The operator runs the command in `V-3` and hands back the log path. Then run `V-4`.
  - **Constraints:** An agent does not run this command. If deployment fails, keep the log, build a new database, and report; do not repair the failed one.
  - **Validation:** `V-3`, `V-4`, `V-5`.
- [x] `T2.2` **Change:** Check the rebuilt state read-only.
  - **Target:** The scratch database.
  - **Current → required:** Unknown → the queries in `V-5` show the approved IDs and ledger links, no orphans, expected counts, a synchronized sequence, and a Track B no-op.
  - **Implementation:** Run the `V-5` queries in a read-only session (`default_transaction_read_only = on`).
  - **Constraints:** Read-only; record counts and booleans, not rows.
  - **Validation:** `V-5`.

**Completion evidence:** The log and `V-4`/`V-5` results are recorded with their inputs.

### Area 3: Staging deployment and comparison

**Objective:** Staging reaches the same state, and the two results agree.

**Dependencies:** Area 2 and the staging approval.

**Tasks:**

- [x] `T3.1` **Change:** Operator deploys the correction to the approved staging target.
  - **Target:** The approved staging database; `bin/deploy-staging` with the options that match the approved starting state.
  - **Current → required:** Staging holds the original state (or whatever the approver names) → the Track B change is applied (or is a no-op) and `sqitch status` shows it deployed.
  - **Implementation:** The operator runs `V-6` and hands back the log path.
  - **Constraints:** Staging only. Never run against production. If the starting state is already corrected, expect the no-op path and record that.
  - **Validation:** `V-6`.
- [x] `T3.2` **Change:** Compare staging with the rebuild and check Glanllynnau.
  - **Target:** Staging and scratch databases.
  - **Current → required:** No comparison → matching fingerprints for the 1,410 links, the ledger, child tables, counts, and sequences; `SITE000234` maps to `2278`.
  - **Implementation:** Run the `V-7` queries on both and compare. Check whether a published link or application page for site 2278 is reachable on staging; if no application is available, record it as not checked.
  - **Constraints:** Staging may contain other sites; compare only the 1,410 mapped sites and the rows tied to them. Do not claim an application-level check that was not run.
  - **Validation:** `V-7`, `V-8`.

**Completion evidence:** `V-6`–`V-8` results are recorded.

### Area 4: Record the sign-off

**Objective:** The issue, release notes, and this plan carry the evidence.

**Dependencies:** Areas 1–3.

**Tasks:**

- [x] `T4.1` **Change:** Record mapping, hashes, checks, and results.
  - **Target:** Issue #460, `docs/RELEASE-NOTES.md`, `PHASE_5_VALIDATION.md` (**NEW**).
  - **Current → required:** The notes describe the correction without staging results → they name the crosswalk path and hash, the final payload and ledger hashes, the checks run, results, and that production is not authorized.
  - **Implementation:** With permission to edit the issue, post the summary; edit the release note in the repository. Update this plan's trackers.
  - **Constraints:** Do not claim production approval. Report unavailable application-level checks as not run.
  - **Validation:** `V-9`.

**Completion evidence:** The three records agree and `V-9` passes.

## Acceptance-Criteria Coverage

| Criterion | Task IDs | Validation IDs | Expected evidence |
| --- | --- | --- | --- |
| `PH5-AC-1` | `T1.1`, `T1.2`, `T2.1`, `T2.2`, `T3.1`, `T3.2` | `V-1`–`V-8` | Staging and rebuild agree on IDs and links; no orphans; counts unchanged; sequence synchronized; Track B no-op on the rebuilt state. |
| `PH5-AC-2` | `T1.2`, `T4.1` | `V-2`, `V-9` | Issue and release notes carry the mapping, hashes, checks, and results. |

## Validation And Testing

Commands run from the `sead_change_control` repository root. Staging is `sead_staging_phase5` and scratch is `sead_staging_phase_scratch`, both on port 9033. Database commands are run by the operator or by an agent only in read-only sessions. No check was run during planning.

| ID | Check and method | Covers | Expected result | Baseline |
| --- | --- | --- | --- | --- |
| `V-1` | Confirm the approvals in `data/PHASE_5_VALIDATION.md`; `git status --short` and `git log -1 --format=%H`. | `PH5-AC-1` | Both approvals present; clean worktree at the deployed commit. | **Pass, 2026-12-06:** approvals recorded; worktree has one uncommitted change, `bugs/sqitch.plan` (`T1.2`). |
| `V-2` | `sha256sum` on the Phase 4 `V-6` files and the 2023 wrapper; compare with Phase 4 prefixes. | `PH5-AC-2` | All match. | **Pass, 2026-12-06:** all nine inputs match; full hashes in `PHASE_5_VALIDATION.md`. `bugs/sqitch.plan` differs from the committed version (tag `@2026.10` now follows Track B). |
| `V-3` | Operator: `./bin/deploy-staging --create-database --source-type empty --target-db-name sead_staging_phase_scratch --on-conflict drop --deploy-to-tag @2026.10 --ignore-git-tags --verbose`. | `PH5-AC-1` | Exit 0; log under `logs/`; no failed change. | **Pass, 2026-12-07:** scratch build succeeded without `--sync-sequences`. |
| `V-4` | `sqitch status` and `sqitch verify` for project `bugs` on `sead_staging_phase_scratch` (the `--target` form the operator uses with its connection string), or `./bin/deploy-staging --display-status --target-db-name sead_staging_phase_scratch`. | `PH5-AC-1` | Track B listed as deployed and verify passes. | **Partial, 2026-12-07:** registry matches staging; `sqitch verify` not run on scratch. |
| `V-5` | Read-only SQL on `sead_staging_phase_scratch`: 1,410 `bugs_table='TSite'` / `sead_table='tbl_sites'` links equal to the crosswalk (load the TSV into a temp table in a read-only-safe way, or compare MD5 of the sorted key/target list to the TSV); `SITE000234` → 2278; counts 1,410 / 2,820 / 2,164 / 2,583 / 1,585 (one duplicate reference is removed by `20231129_DDL_MISSING_UNIQUE_CONSTRAINTS`) for sites, locations, references, other records, sample groups; no orphans in the child tables; no negative IDs; marker table has original = new for 1,410 keys; `tbl_sites_site_id_seq` has `is_called = true` and `last_value >= max(site_id)`. | `PH5-AC-1` | All conditions hold. | **Pass, 2026-12-07:** all conditions hold. |
| `V-6` | Operator: `./bin/deploy-staging --create-database --source-type empty --target-db-name sead_staging_phase5 --port 9033 --on-conflict drop --deploy-to-tag @2026.10 --ignore-git-tags --verbose`; then `V-4` on `sead_staging_phase5`. | `PH5-AC-1` | Exit 0; verify passes; log saved. | **Pass, 2026-12-07:** deploy and `sqitch verify` succeeded. |
| `V-7` | Run the `V-5` queries on `sead_staging_phase5`; compare the fingerprint values (MD5 of the 1,410 link set, of the child-table rows tied to mapped sites, and counts) with `sead_staging_phase_scratch`. | `PH5-AC-1` | Identical on both. | **Pass, 2026-12-07:** identical apart from per-build UUIDs. |
| `V-8` | Check `SITE000234` → 2278 on staging; if an application or link target exists for site 2278 on staging, open it; otherwise record "not checked". | `PH5-AC-1` | Mapping holds; application check passed or recorded as not run. | **Partial, 2026-12-07:** `SITE000234` → 2278 (Glanllynnau). Application check not run. |
| `V-9` | Compare issue #460, `docs/RELEASE-NOTES.md`, and `PHASE_5_VALIDATION.md`; `git diff --check` on edited files. | `PH5-AC-2` | The mapping, hashes, checks, results, and production non-authorization agree. | **Pass, 2026-12-07:** issue #460, release note, and validation record agree. |

## Deliverables

| Deliverable | Target | Task IDs | Completion evidence |
| --- | --- | --- | --- |
| Phase 5 task plan | `docs/proposals/REALIGN_BUGS_SITE_IDS/REALIGN_BUGS_SITE_IDS_PHASE_5_TASK_PLAN.md` (**NEW**) | all | Progress and evidence are recorded. |
| Validation record | `docs/proposals/REALIGN_BUGS_SITE_IDS/data/PHASE_5_VALIDATION.md` (**NEW**) | `T1.1`, `T1.2`, `T2.2`, `T3.2`, `T4.1` | Approvals, hashes, results. |
| Deployment logs | `logs/<timestamp>_deploy_<target>_empty.log` (generated) | `T2.1`, `T3.1` | Logs exist and show success. |
| Issue and release note | Issue #460; `docs/RELEASE-NOTES.md` | `T4.1` | `V-9` passes. |

## Progress Tracker

| Area | Status | Dependencies | Notes |
| --- | --- | --- | --- |
| 1 — Authorize and prepare | Done | Staging and scratch approvals | Approvals and hashes recorded; plan edit committed in `71d036c`. |
| 2 — Full-plan rebuild | Done | Area 1 | `sead_staging_phase_scratch` built and checked. |
| 3 — Staging and comparison | Done | Area 2 | Verify passed; databases agree. Application check not run. |
| 4 — Sign-off record | Done | Areas 1–3 | Issue comment and release note written. |

## Definition Of Done

- [x] Both `PH5-AC-*` criteria have implementation and validation evidence.
- [x] Both approvals and the operator are recorded.
- [x] Artifact hashes match the Phase 4 inputs.
- [x] Rebuild and staging results agree, with no orphans, unchanged counts, and a synchronized sequence.
- [x] Track B was a no-op on the rebuilt state.
- [x] Glanllynnau → 2278 is checked; any application check not run is recorded as such.
- [x] Issue #460 and the release notes carry the results; production remains unauthorized.
- [x] Deviations and follow-up (Phase 6) are recorded.

## Risks And Open Questions

- **Moved tag:** `bugs/sqitch.plan` places the `@2026.10` tag after Track B (`71d036c`). A tag that already exists in git and in databases that deployed it may change meaning when moved; check `sqitch status` on any database deployed through the old `@2026.10`.
- **Both databases start from `empty`:** Track B is a no-op on both, so neither run exercises renumbering. Phase 3 covered the renumbering case in a scratch container.
- **Missing git tags:** `--ignore-git-tags` is approved; the operator records the missing tags from the deploy log.
- **First `sqitch` run of Track B:** earlier tests used `psql`. A failure that only appears through `sqitch` (for example, `\ir` paths) is a finding for Phase 4, not a reason to edit during Phase 5.
- **Sequence synchronization:** Track B calls `sead_utility.sync_sequences('public')` even when it changes no IDs, which resets every `public` sequence. Narrowing it would change a validated script and needs revalidation. Not decided.
- If verified repository state conflicts with this plan, stop and report the evidence; do not invent a replacement design or broaden scope.
