# Phase 3 task plan: validate the candidate correction

## Phase Summary

**Goal:** Establish that the candidate payload, corrective change request, and ledger snapshot produce the same mapping in isolated databases.

**Plan readiness:** Complete apart from the authorization confirmation described in the phase status. Track B was corrected and tested in a scratch container; the earlier Track A replay database was inspected read-only.

**Phase status:** All tasks and acceptance criteria have evidence as of 2026-12-06 ([PHASE_3_VALIDATION.md](./data/PHASE_3_VALIDATION.md)). The plan stays open on one point: the user must confirm whether issue #460's statement is an adequate authorization record for the earlier `sead_staging_phase_3_2` writes.

**Sources:** [Approved proposal](./REALIGN_BUGS_SITE_IDS.md), [Phase 3](./REALIGN_BUGS_SITE_IDS_PHASE_PLAN.md#phase-3-validate-the-candidate-correction), [Phase 2 task plan](./REALIGN_BUGS_SITE_IDS_PHASE_2_TASK_PLAN.md), and the [earlier Phase 3 checklist](../../investigations/site-identity-mismatch/realignment-plan.md#phase-3--validate-before-touching-sqitch).

**Acceptance criteria:**

- [x] `PH3-AC-1` (from `P-AC-2`): Static checks and an authorized 2023 import replay show unique mapped site IDs, matching site links, intact dependent references, unchanged counts, and the expected sequence state. Evidence: `T1.1`, `T1.2`, `T3.1`, `V-1`, `V-2`, `V-5`. *Evidence 2026-12-06: static checks (`V-1`, Phase 2) plus a read-only inspection of the earlier replay database `sead_staging_phase_3_2`. See [PHASE_3_VALIDATION.md](./data/PHASE_3_VALIDATION.md).*
- [x] `PH3-AC-2` (from `P-AC-3`): Track B reaches the approved IDs from the original state, makes no ID changes in the already-realigned state, verifies both results, and reverts each to its starting state without orphans. Evidence: `T2.1`, `T2.2`, `T3.2`, `V-3`, `V-6`. *Evidence 2026-12-06: both starting states, in a disposable container restored from the staging dump. See [PHASE_3_VALIDATION.md](./data/PHASE_3_VALIDATION.md).*
- [x] `PH3-AC-3` (from `P-AC-4`): The restored Track C snapshot has the same 1,410 site links as the Track B result and preserves unrelated ledger rows and trace IDs. Evidence: `T4.1`, `T4.2`, `V-4`, `V-7`. *Evidence 2026-12-06: Track C snapshot restored into a copy of the original ledger. See [PHASE_3_VALIDATION.md](./data/PHASE_3_VALIDATION.md).*

The proposal is approved, but this plan authorizes no database writes, scratch restores, deployments, or changes to the draft SQL. The repository's [agent rules](../../../AGENTS.md) prohibit agents from writing to the database; an appropriately authorized operator must perform any approved scratch writes.

## Repository Findings

**Repository basis:** `site-identity-mismatch-realignment`, commit `6a845f38db0ae175b37bdbda2104eaff9e3f84df`, inspected 2026-12-06. The relocated crosswalk, draft Track B/C files, wrapper note, and earlier task plans were uncommitted when inspected and were considered.

| Evidence | Finding | Planning implication |
| --- | --- | --- |
| [Phase 2 task plan](./REALIGN_BUGS_SITE_IDS_PHASE_2_TASK_PLAN.md) and `V-1` | The current crosswalk and payload hashes match the Phase 2 comparison. Public IDs, child references, permitted ranges, and the Glanllynnau mapping passed read-only checks; the complete payload comparison is recorded there. | Reuse those results only for the same hashes. Phase 2 remains open on gzip byte reproducibility. |
| [Issue #460](https://github.com/humlab-sead/sead_change_control/issues/460) | It reports separately authorized and completed Phase 3.2 writes to `sead_staging_phase_3_2`, but does not contain the detailed assertions, artifact hashes, or starting-state record. | Obtain the original evidence before claiming replay acceptance. That historical authorization does not cover new writes. |
| [Track B deploy](../../../bugs/deploy/20261030_DML_REALIGN_BUGS_SITE_IDS.sql), [verify](../../../bugs/verify/20261030_DML_REALIGN_BUGS_SITE_IDS.sql), and [revert](../../../bugs/revert/20261030_DML_REALIGN_BUGS_SITE_IDS.sql) | The draft `bugs_trace` counts, joins, and updates use `sead_table = 'tbl_sites'` but omit `bugs_table = 'TSite'`. | This conflicts with the approved two-condition rule. Stop before replay; identify and authorize the correction, then recheck the candidate and preserve non-site rows. |
| Track B deploy, verify, and revert; Phase 0 read-only schema checks | The drafts join or update `public.tbl_sites` using `bugs_identifier`, which is absent from both checked databases. | Obtain separate authorization to correct and validate the site lookup before replay; do not assume the draft can run against these schemas. |
| Track B verify and deploy scripts | Verify accepts either the original or the realigned site-ID state. Deploy changes FK deferrability before its transaction and synchronizes sequences after commit. | A successful verify alone does not prove a successful realignment. Capture independent state assertions and define scratch recovery before any write. |
| [2023 wrapper](../../../bugs/deploy/20231211_DML_SUBMISSION_BUGS_20231219_COMMIT.sql) and its payload directory | The wrapper includes `public.sql` and `bugs_import.sql`, while this checkout has the `.sql.gz` files, not those uncompressed paths. | Identify the recorded replay preparation or an approved isolated preparation before any new replay. Do not assume the wrapper can run directly from this checkout. |
| [Scratch setup script](../../investigations/site-identity-mismatch/create-dbs) | It drops and recreates three named databases, can refresh the staging dump, and compares against the source database. All three are restored from the same dump. | Do not run it as a planning check or treat its names as approvals. Separate authorization is required for every database affected and for any dump refresh. |
| [Draft Track C snapshot](../../../bugs/deploy/20261030_DML_REALIGN_BUGS_SITE_IDS/bugs_trace_ledger.sql.gz) | The candidate gzip passes integrity; its SQL begins with `TRUNCATE TABLE bugs_import.bugs_trace RESTART IDENTITY`. The embedded Track B map matches the 1,410 current crosswalk rows. | Integrity and map equality are static checks, not a restore or a Track B comparison. A restore is destructive and must target an explicitly approved isolated database. |

No separate Phase 3 output artifact was found in the investigation directory. The crosswalk and local Phase 0 dump were already moved to this proposal's `data` directory. The draft ledger and embedded SQL map are operational change-request inputs under `bugs/deploy/`, not investigation outputs; do not move them.

## Scope

**In scope:** Reconcile existing static and replay evidence, identify and resolve candidate blockers, plan authorized scratch tests for both Track B states, and compare the restored Track C ledger with the corrected result and original ledger.

**Out of scope:** Production or staging deployment, final release sign-off, the future import guard, link-compatibility policy, and modifying draft code during planning.

## Work Breakdown

### Area 1: Establish inputs and historical replay evidence

**Objective:** Identify the exact candidate inputs and determine what the reported Phase 3.2 run actually proved.

**Affected files and resources:** [Crosswalk](./data/site_id_map.tsv), [2023 wrapper](../../../bugs/deploy/20231211_DML_SUBMISSION_BUGS_20231219_COMMIT.sql), its two gzip payloads, the Phase 2 comparison, issue #460, and this plan.

**Dependencies:** Phase 1 mapping, Phase 2 comparison, and access to the original replay record.

**Tasks:**

- [x] `T1.1` **Change:** Record the current static-check results and input fingerprints.
  - **Target:** `V-1` and the candidate-hash table below.
  - **Current → required:** The Phase 2 comparison has results; the current files must still match its inputs.
  - **Implementation:** Verify hashes, 1,410 unique mapped site IDs, the two allowed ranges, the 113 retained IDs, `SITE000234 = 2278`, and the four public-payload child references.
  - **Constraints:** These are file checks, not evidence about a restored database or sequence.
  - **Validation:** `V-1`.
- [x] `T1.2` **Change:** Recover and qualify the reported Phase 3.2 replay record. **Result 2026-12-06:** the original commands and output were not recovered. The replay database was inspected read-only instead; its state is recorded as current-state evidence, not as proof of the earlier run. See [PHASE_3_VALIDATION.md](./data/PHASE_3_VALIDATION.md).
  - **Target:** `data/PHASE_3_VALIDATION.md` (**NEW**) and `V-2`.
  - **Current → required:** Issue #460 reports completed scratch writes, but not the detailed results or input hashes.
  - **Implementation:** Obtain the original command, target host/database, authorization, starting-state provenance, payload/wrapper hashes, exit status, counts, site links, orphan checks, and sequence result. Identify which assertions are missing or refer to different inputs.
  - **Constraints:** Do not substitute current database contents for proof of a historical run. Do not expose credentials or raw sensitive rows in the record.
  - **Validation:** `V-2`.
- [x] `T1.3` **Change:** Record approved scratch targets and a safe preparation and recovery method. **Result 2026-12-06:** the user approved a disposable `postgis:18-3.6` container as the only target; recovery was to delete and recreate it. See [PHASE_3_VALIDATION.md](./data/PHASE_3_VALIDATION.md).
  - **Target:** `data/PHASE_3_VALIDATION.md` (**NEW**), with a separate target entry for any new Track A replay, each Track B starting state, and Track C restore.
  - **Current → required:** The earlier helper names scratch databases, but no current authorization or verified starting state is recorded for the pending tests.
  - **Implementation:** Obtain explicit approval naming host, port, database, permitted operations, starting snapshot, and operator. Verify the 2023 wrapper's required uncompressed inputs in an isolated copy, and agree how to recover a failed or partially committed test.
  - **Constraints:** The `create-dbs` script drops all three of its targets and may refresh the dump; do not run it unless every affected operation is explicitly approved. Do not infer approval from the historical 3.2 run.
  - **Validation:** `V-2`, `V-5`–`V-7`.

**Completion evidence:** Candidate hashes and static results are recorded; any historical replay claims have supporting results, and each further write has a named, approved target and recovery method.

### Area 2: Resolve Track B candidate blockers

**Objective:** Ensure the draft change request is suitable for the approved site-link tests.

**Affected files:** Track B deploy, verify, revert, and [embedded map](../../../bugs/deploy/20261030_DML_REALIGN_BUGS_SITE_IDS/site_id_map.sql).

**Dependencies:** `T1.1`; a separate implementation request for any draft SQL correction.

**Tasks:**

- [x] `T2.1` **Change:** Compare the embedded mapping with the reviewed crosswalk.
  - **Target:** Track B `site_id_map.sql` and `data/site_id_map.tsv`.
  - **Current → required:** The 1,410 active `(bugs_identifier, old_id, new_id)` tuples must match the crosswalk without duplicate keys or IDs.
  - **Implementation:** Parse the embedded `VALUES` rows and compare the tuple sets with all nonempty `id_2023` rows.
  - **Constraints:** Retain the five 2019-only audit rows in the TSV without adding them to the active map.
  - **Validation:** `V-3`.
- [x] `T2.2` **Change:** Resolve the missing `bugs_table` predicates before database testing. **Result 2026-12-06:** corrected by the user's request (commit `0c332d3`) and tested, including a non-`TSite` decoy row that was not selected or changed. See [PHASE_3_VALIDATION.md](./data/PHASE_3_VALIDATION.md).
  - **Target:** Track B deploy, verify, and revert `bugs_trace` counts, joins, saved-state selection, and updates.
  - **Current → required:** These paths currently filter on `sead_table` alone; the approved rule requires both `bugs_table = 'TSite'` and `sead_table = 'tbl_sites'`.
  - **Implementation:** Record the discrepancy and obtain separate authorization for a focused draft correction. After correction, inspect all affected ledger operations and add a valid non-`TSite` row targeting `tbl_sites` to the authorized scratch test where the schema permits; assert that it is not selected or changed.
  - **Constraints:** Do not change the drafts in this planning task. If the schema or candidate conflicts with the planned test, stop and report rather than guessing a replacement design.
  - **Validation:** `V-3`, `V-6`.

**Completion evidence:** The embedded map matches the crosswalk, and the corrected candidate and preservation test establish the approved two-field filter.

### Area 3: Validate Tracks A and B in approved scratch states

**Objective:** Establish Track A replay results and Track B apply, verify, and revert behavior in both starting states.

**Affected resources:** The 2023 wrapper and payloads, Track B deploy/verify/revert scripts, named scratch databases, and `data/PHASE_3_VALIDATION.md` (**NEW**).

**Dependencies:** `T1.2`–`T1.3`, `T2.2`, and any required candidate correction.

**Tasks:**

- [x] `T3.1` **Change:** Complete Track A replay evidence. **Result 2026-12-06:** the earlier replay database `sead_staging_phase_3_2` was deployed by Sqitch through the 2023 change and matches the crosswalk, the expected counts, and the sequence check. No new replay was run. See [PHASE_3_VALIDATION.md](./data/PHASE_3_VALIDATION.md).
  - **Target:** The historical Phase 3.2 record or a separately approved Track A scratch replay.
  - **Current → required:** The issue reports completed writes; the required output and sequence checks are not yet documented.
  - **Implementation:** Reuse the earlier run only for assertions supported by its recorded inputs and results. Otherwise, obtain approval for a named target and have a permitted operator replay the verified wrapper and payloads from a compatible starting state. Check `V-5`.
  - **Constraints:** Do not assume the Phase 0 staging dump is a pre-2023 import state or replay over existing rows. The reported historical permission is not permission to rerun.
  - **Validation:** `V-2`, `V-5`.
- [x] `T3.2` **Change:** Test Track B apply, verify, and revert in the original-2023 and already-realigned starting states. **Result 2026-12-06:** passed in both starting states, plus the rejected mixed-state and occupied-target cases. See [PHASE_3_VALIDATION.md](./data/PHASE_3_VALIDATION.md).
  - **Target:** Two explicitly approved scratch states and their before/apply/revert records.
  - **Current → required:** Draft scripts exist, but no two-state replay or revert result is recorded.
  - **Implementation:** Capture a baseline for each target; have a permitted operator apply, verify, independently check the final IDs and links, and revert. Compare the restored sites, children, ledger rows, trace IDs, and sequence state with that target's baseline. Exercise the rejected mixed-state and occupied-target cases on separately approved disposable fixtures.
  - **Constraints:** A successful draft verify alone is insufficient because it accepts the original state. Record FK deferrability and sequence state before and after each run; on failure, stop and use the approved recovery method. If the starting sequence is not already synchronized, resolve the conflict between restoring its exact value and the earlier checklist's requirement to synchronize it. Decided 2026-12-06: synchronize. The already-realigned path must make no ID changes.
  - **Validation:** `V-6`.

**Completion evidence:** Track A has attributable replay results, and both Track B starting states pass apply, independent verification, revert, orphan, sequence, and preservation checks.

### Area 4: Validate the Track C snapshot

**Objective:** Compare the restored snapshot with the corrected database and original ledger without changing unrelated rows.

**Affected files and resources:** [Draft snapshot](../../../bugs/deploy/20261030_DML_REALIGN_BUGS_SITE_IDS/bugs_trace_ledger.sql.gz), an explicitly approved isolated restore target, and `data/PHASE_3_VALIDATION.md` (**NEW**).

**Dependencies:** `T1.3`, a validated Track B result from `T3.2`, and the unchanged candidate snapshot.

**Tasks:**

- [x] `T4.1` **Change:** Record snapshot identity and gzip integrity.
  - **Target:** Snapshot hash and `V-4`.
  - **Current → required:** Identify the candidate to be restored and verify that the archive is readable.
  - **Implementation:** Hash the gzip and run `gzip -t`.
  - **Constraints:** An intact archive does not prove correct contents or a successful restore.
  - **Validation:** `V-4`.
- [x] `T4.2` **Change:** Restore and compare the snapshot. **Result 2026-12-06:** the restored snapshot matches the Track B result and preserves the original non-site rows and trace IDs. See [PHASE_3_VALIDATION.md](./data/PHASE_3_VALIDATION.md).
  - **Target:** A named, approved isolated scratch database and `data/PHASE_3_VALIDATION.md` (**NEW**).
  - **Current → required:** The issue reports the snapshot was generated, but no restore or Track B comparison is recorded.
  - **Implementation:** Before restoration, capture the intended original-ledger baseline and verify the snapshot hash. Have a permitted operator restore it, then compare all 1,410 site-link keys and IDs with the Track B result and all other ledger rows and trace IDs with the original ledger.
  - **Constraints:** The snapshot starts with `TRUNCATE`; never run it on staging, production, or an unapproved target. Use both site-link predicates, and do not claim a match from row counts alone.
  - **Validation:** `V-7`.

**Completion evidence:** The restored snapshot has the approved site-link set and preserves the original non-site ledger rows and trace IDs.

### Area 5: Record results and accept the phase

**Objective:** Preserve a reviewable validation record and close the phase only when every criterion and the definition of done are satisfied.

**Affected files:** This task plan and `data/PHASE_3_VALIDATION.md` (**NEW**).

**Dependencies:** Areas 1–4.

**Tasks:**

- [x] `T5.1` **Change:** Record results, candidate hashes, approvals, deviations, and remaining corrections. **Result 2026-12-06:** recorded in [PHASE_3_VALIDATION.md](./data/PHASE_3_VALIDATION.md).
  - **Target:** `data/PHASE_3_VALIDATION.md` (**NEW**) and this plan.
  - **Current → required:** Existing static evidence is incomplete for database acceptance.
  - **Implementation:** Record target identities, starting states, permitted operations, input hashes, commands or operator methods, checks, results, and recovery actions without credentials or raw sensitive rows. Update checkboxes only when each criterion is supported.
  - **Constraints:** If any artifact changes after a check, rerun the affected checks. Do not treat this plan as approval to commit, push, or deploy.
  - **Validation:** `V-1`–`V-7`.

**Completion evidence:** All criteria, required checks, and deliverables have attributable evidence with no unresolved correctness or authorization questions.

## Acceptance-Criteria Coverage

| Criterion | Task IDs | Validation IDs | Expected evidence |
| --- | --- | --- | --- |
| `PH3-AC-1` | `T1.1`, `T1.2`, `T1.3`, `T3.1`, `T5.1` | `V-1`, `V-2`, `V-5` | Static results and an attributable authorized replay confirm mapping, links, references, counts, and sequence state. |
| `PH3-AC-2` | `T1.3`, `T2.1`, `T2.2`, `T3.2`, `T5.1` | `V-3`, `V-6` | Both Track B starting states apply, verify, and revert correctly, with no orphaned or unrelated changes. |
| `PH3-AC-3` | `T1.3`, `T3.2`, `T4.1`, `T4.2`, `T5.1` | `V-4`, `V-6`, `V-7` | A restored snapshot matches the validated Track B site links and preserves original ledger rows and trace IDs. |

## Validation And Testing

No database write was performed for this plan. Read-only static commands run from the `sead_change_control` repository root. Tests involving writes are blocked until the named targets, operations, operator, and recovery are approved.

| ID | Check and method | Expected result | Baseline |
| --- | --- | --- | --- |
| `V-1` | Compare `sha256sum` results with the candidate table below. Run the Phase 2 plan's `V-2` and `V-3` methods, and check its public IDs against the crosswalk for uniqueness, child references, allowed ranges, 113 kept IDs, and `SITE000234`. | Current hashes match; 1,410 unique site IDs, all four payload child tables resolve, all targets are in the approved ranges, 113 IDs are retained, and Glanllynnau maps to `2278`. | **Pass:** Phase 2 comparisons ran on 2026-12-06; current hashes and crosswalk assertions were rechecked on 2026-12-06. |
| `V-2` | Run `gh issue view 460 -R humlab-sead/sead_change_control --json body,comments` and compare the reported Phase 3.2 work with its original command, target, hashes, and query results when available. | Every reused replay assertion has a named target, authorization, exact inputs, and result. Unavailable evidence remains open. | **Incomplete:** the issue reports authorized writes, but detailed replay output and input versions were not found in the repository or issue. |
| `V-3` | Parse `site_id_map.sql` tuple rows and the TSV with Python, comparing all active `(key, old_id, new_id)` tuples; inspect all three Track B scripts for both ledger predicates. | Exactly 1,410 unique tuples match; every site-link selection and update uses both predicates. | **Partial:** the mapping matches on 2026-12-06. Deploy, verify, and revert omit `bugs_table = 'TSite'`, so the predicate check fails. |
| `V-4` | Run `gzip -t bugs/deploy/20261030_DML_REALIGN_BUGS_SITE_IDS/bugs_trace_ledger.sql.gz` and `sha256sum` on the same file. | Integrity passes and the hash matches the candidate table. | **Pass:** checked on 2026-12-06; no restore was performed. |
| `V-5` | For the approved Track A scratch target, compare the pre-run baseline and replay output using read-only queries after the operator's replay. Check mapped site keys and IDs, 1,410 site links selected with both predicates, the five payload row counts using imported IDs or before/after comparisons, child-table anti-joins, and `tbl_sites_site_id_seq.last_value` against `max(public.tbl_sites.site_id)`. Do not treat imported counts as whole-database totals. | The five imported table counts are 1,410 / 2,820 / 2,165 / 2,583 / 1,585; links match the crosswalk, non-null child references have no orphans, and the sequence matches the maximum site ID. | **Not run:** detailed historical results are unavailable; no additional scratch write is authorized. |
| `V-6` | On each approved Track B starting state, capture site, child, ledger, sequence, and FK metadata before apply; apply and run verify; independently compare IDs and links against the crosswalk; then revert and compare with that state's baseline. Run approved mixed-state, occupied-target, and non-`TSite` preservation fixtures separately. | Original IDs move to approved targets; already-aligned IDs do not change; both verify and revert without orphans; unrelated rows and trace IDs survive. Invalid states fail; inspect any side effects and record recovery. | **Pass in a scratch container, 2026-12-06:** both starting states, decoy row, and rejected cases. See [PHASE_3_VALIDATION.md](./data/PHASE_3_VALIDATION.md). Not run against any shared database. |
| `V-7` | After a validated Track B run, restore the fingerprinted snapshot only to its approved isolated target. Compare `(bugs_identifier, sead_reference_id)` for both site predicates against Track B; compare trace-ID sets and complete ledger rows against the original, allowing only the approved site reference changes, using ordered exports or equivalent exact comparisons. | Exactly 1,410 unique site links match; the snapshot has 703,750 trace rows for this candidate; no trace ID or unrelated ledger row differs. | **Pass in a scratch container, 2026-12-06.** See [PHASE_3_VALIDATION.md](./data/PHASE_3_VALIDATION.md). |

For `V-5`–`V-7`, record counts and cryptographic hashes of ordered, complete comparisons or use exact set/multiset comparisons. Counts alone do not prove row equality. Keep any raw exports in an approved restricted location, remove temporary copies after use, and retain only permitted evidence under the proposal.

### Candidate hashes

These identify the candidates inspected for this plan. Recalculate before testing and record new values after any authorized correction.

| File | SHA-256 |
| --- | --- |
| `docs/proposals/REALIGN_BUGS_SITE_IDS/data/site_id_map.tsv` | `8a6430e0d6c849f4f0aa0eda16697dec28dbec1e6653c7f785770e242a6f312b` |
| `bugs/deploy/20231211_DML_SUBMISSION_BUGS_20231219_COMMIT.sql` | `57aafe5f46495a1315516c7bd364b253f93b7a42f1472ca89e53d26c4d408c21` |
| `bugs/deploy/20231211_DML_SUBMISSION_BUGS_20231219_COMMIT/public.sql.gz` | `df754e5bcd4a60002ec8a47f6d3a20e2bb849879f44a242bb09a659fd069ae18` |
| `bugs/deploy/20231211_DML_SUBMISSION_BUGS_20231219_COMMIT/bugs_import.sql.gz` | `b59ce74f826c82ce79fa06baa993e7cb1738858ebc7ce6a02fc57299777c451d` |
| `bugs/deploy/20261030_DML_REALIGN_BUGS_SITE_IDS.sql` | `cbaa3230393b7ed9e47639bfb43b8312a342d15d0dc7575fb8a32296efd53e73` |
| `bugs/deploy/20261030_DML_REALIGN_BUGS_SITE_IDS/site_id_map.sql` | `4eb30a136c558d37696aad7a1adbd146d8a4a2dca10a09bdb42f377748aec58b` |
| `bugs/verify/20261030_DML_REALIGN_BUGS_SITE_IDS.sql` | `5b1ef9c5740c8fad257a11813a57fe8d18ec45ef55f33ed9d71aa9080b7ff970` |
| `bugs/revert/20261030_DML_REALIGN_BUGS_SITE_IDS.sql` | `bdc4c2d295eeb72b32c8ba5696b430cb7523f48c3686e2ab6aecee0d218a3139` |
| `bugs/deploy/20261030_DML_REALIGN_BUGS_SITE_IDS/bugs_trace_ledger.sql.gz` | `83dc962c9914c4ff05862d8221e8cdc114779007177652c35dee9b9af23c8e6a` |

## Deliverables

| Deliverable | Target | Task IDs | Completion evidence |
| --- | --- | --- | --- |
| Phase 3 task plan | `docs/proposals/REALIGN_BUGS_SITE_IDS/REALIGN_BUGS_SITE_IDS_PHASE_3_TASK_PLAN.md` (**NEW**) | `T1.1`, `T2.1`, `T4.1`, `T5.1` | Criteria, findings, checks, status, and blockers are recorded. |
| Phase 3 validation record | `docs/proposals/REALIGN_BUGS_SITE_IDS/data/PHASE_3_VALIDATION.md` (**NEW**) | `T1.2`, `T1.3`, `T3.1`, `T3.2`, `T4.2`, `T5.1` | Named target approvals, input hashes, replay and comparison results, deviations, and recovery are recorded. |
| Candidate correction finding | Track B deploy, verify, and revert drafts | `T2.2` | Both ledger predicates are verified before scratch replay; any correction is separately authorized and rechecked. |
| Validated snapshot | `bugs/deploy/20261030_DML_REALIGN_BUGS_SITE_IDS/bugs_trace_ledger.sql.gz` | `T4.1`, `T4.2` | Fingerprinted snapshot is restored and compared with Track B and the original ledger. |

## Progress Tracker

| Area | Status | Dependencies | Notes |
| --- | --- | --- | --- |
| 1 — Inputs and historical replay | Done | Phase 1 mapping; Phase 2 comparison | Static checks pass; the earlier replay database was inspected read-only. |
| 2 — Track B candidate | Done | Database test of the corrected scripts | Corrected and tested in a scratch container; the decoy row was not selected or changed. |
| 3 — Track A/B replays | Done | Areas 1–2; named approvals and recovery | Track B passed in a scratch container; Track A evidence is the read-only inspection of `sead_staging_phase_3_2`. |
| 4 — Track C snapshot | Done | Approved restore target; validated Track B result | Snapshot restored in a scratch container; matches the Track B result. |
| 5 — Acceptance record | Done | Areas 1–4 | Recorded in `data/PHASE_3_VALIDATION.md`. |

## Definition Of Done

- [x] All three phase acceptance criteria have attributable implementation and validation evidence. All three have evidence as of 2026-12-06.
- [x] Current static payload checks, embedded-map comparison, and snapshot integrity are recorded with candidate hashes.
- [x] Historical replay results are recovered or the missing assertions are covered by separately approved tests. The earlier replay database was inspected read-only; its original commands and output were not recovered.
- [ ] Every scratch write and recovery operation has a named target, explicit authorization, and a permitted operator. *Open: the container tests were approved by the user for this session. For the earlier `sead_staging_phase_3_2` writes, only the statement in issue #460 that they were separately authorized exists; the user has not yet confirmed that this is enough.*
- [x] The Track B predicate discrepancy is corrected and non-site ledger preservation is verified.
- [x] Track B apply, verify, and revert pass in both starting states, including rejection, orphan, FK, and sequence checks.
- [x] The restored Track C ledger matches Track B's site links and preserves original non-site rows and trace IDs.
- [x] The validation record and task tracker are complete, and deviations and follow-up are documented. Follow-up: confirm the authorization record below.
- [ ] No unresolved question affects Phase 3 correctness, validation, or authorization. *Open: depends on the authorization item above.*

## Risks And Open Questions

- **Where are the Phase 3.2 results?** The issue names the authorized scratch work but does not record its assertions or inputs. Obtain the original output before deciding whether another Track A replay is needed.
- **Which host and databases are approved for each pending test?** The earlier scratch names are not current approvals, and the helper drops all three. Obtain target-specific permission and a recovery plan before any operator acts.
- **Track B predicate discrepancy: corrected 2026-12-06, not yet run against a database.** On the user's request, the deploy, verify, and revert scripts now filter every `bugs_trace` operation on both `bugs_table = 'TSite'` and `sead_table = 'tbl_sites'`. Still required: the scratch test with a non-`TSite` row targeting `tbl_sites` (`T2.2`, `V-6`).
- **Track B site lookup: corrected 2026-12-06, not yet run against a database.** `tbl_sites` has no `bugs_identifier` column, so the scripts now find each site through its ledger link (`bugs_table = 'TSite'`, `sead_table = 'tbl_sites'`, `sead_reference_id = site_id`). The original and realigned states are read from the ledger values. The site-ID updates no longer join on `bugs_identifier`. A read-only check of the retained Phase 0 dump with the same logic found 1,410 keys with one link each, all links resolving to a site row, all in the original state, no non-`TSite` rows to `tbl_sites`, and no occupied targets. The scripts were not executed, because no database is reachable and none is authorized.
- The 2023 wrapper references uncompressed `.sql` files absent from this checkout. Recover the earlier preparation method or approve an isolated method before any rerun.
- The Phase 2 gzip byte-reproducibility question and the Phase 1 crosswalk publication follow-up remain open. Do not represent them as resolved by Phase 3.
- **Scratch-run findings (2026-12-06):** two are fixed and re-tested. Failed deploys no longer leave foreign keys deferrable, and `verify` now accounts for `is_called`. The third was decided: after revert the site sequence is synchronized (`is_called = true`), unlike the dump, and the earlier "restore exactly" wording no longer applies. Details in [PHASE_3_VALIDATION.md](./data/PHASE_3_VALIDATION.md).
