# Bugs site-ID realignment phase plan

**Source:** [Realign Bugs site IDs](./REALIGN_BUGS_SITE_IDS.md)

**Status:** Approved; the proposal and its released-history exception were also approved on 2026-12-06.

## Summary

This plan sequences the proposal's three tracks: correct fresh builds, correct databases that already applied the 2023 import, and preserve the ledger for future imports. It retains Phases 0–2 from the [earlier realignment plan](../../../investigations/site-identity-mismatch/realignment-plan.md) so each can receive a retrospective task plan and explicit acceptance evidence. The later phases preserve the earlier validation, Sqitch, staging, and follow-up boundaries while making their dependencies and decisions explicit.

This is the delivery sequence for the proposal. The investigation documents remain the source of historical evidence; their stale checklists are not the current progress tracker. No database write or deployment is authorized by this plan.

## Problem

The 2023 Bugs import assigned new IDs to 1,297 sites also present in the 2019 import. A correction must give fresh builds and already-deployed databases the same approved mapping, preserve dependent references, and prevent later imports from generating another mapping.

## Scope

The plan covers the crosswalk, corrected payload, corrective change request, ledger snapshot, validation, staging sign-off, import guard, and link-compatibility decision. It does not authorize production deployment, reintroduce the five 2019-only sites, or change the archived 2020 submissions.

## Current Position

- Issue [#460](https://github.com/humlab-sead/sead_change_control/issues/460) records the decision to restore 2019 IDs for shared keys and keep 2023 IDs for the 113 newer keys.
- The [Phase 1 record](../../../investigations/site-identity-mismatch/archive/phase-1-summary.md) reports a completed crosswalk and checks against a staging-derived scratch database. Those results describe the state checked at that time, not every target database.
- The Phase 2 payload rewrite is committed on the realignment branch. The current issue reports that the 2023 change request was replayed in an explicitly authorized scratch database. It does not establish that all criteria below have been accepted.
- Track B deploy, verify, revert, and mapping scripts, their Sqitch plan entry, and a Track C ledger snapshot are committed drafts. Track B uses a nonexistent site-table column and omits a required ledger predicate; do not deploy it before correction and validation. Track B replay/revert and ledger restore/comparison checks are pending. The earlier plan and Phase 1 record contain stale status text.
- The proposal and the exception for changing a released payload are approved. Additional scratch writes and staging or production deployment are not authorized by that approval.

## Phase Plan

### Phase 0: Gates and baseline

**Goal**

Record the mapping decision, checked database baseline, and scope of the existing validation setup.

**Focus**

- Reconcile the earlier gate records with the issue and the actual branch; separate historical observations from current target assumptions.
- Identify the scratch copies and permissions used for completed checks without treating them as permission for new writes.

**Depends On**

- The recorded mapping decision and available investigation records.

**Outputs**

- A baseline and evidence record for retrospective acceptance and later target-specific checks.

**Acceptance Criteria**

- `PH0-AC-1` (from `P-AC-1`): The decision identifies 2019 IDs for shared keys, 2023 IDs for newer keys, and no target ID for 2019-only keys.
- `PH0-AC-2` (from `P-AC-2`, `P-AC-5`): The evidence identifies the database checked, its relevant ID occupancy and site-link state, and the scope of any scratch copies; it does not claim that unchecked targets have the same state.

**Validation Milestones**

- `VM-0`: Compare the recorded decision, read-only results, and scratch-copy record with their sources; document any missing or conflicting evidence (`PH0-AC-1`, `PH0-AC-2`).

**Task-Plan Handoff**

- Create a retrospective task plan for the completed gates. Preserve the distinction between historical checks and approvals needed for future work.

**Readiness**

Ready for a retrospective task plan.

### Phase 1: Freeze the crosswalk

**Goal**

Establish the reviewed source-key mapping used by all three tracks.

**Focus**

- Account for the 2019, 2020, and 2023 source links and retain the five historical-only keys for audit.
- Confirm the recorded independent comparison and identify which version of each input it used.

**Depends On**

- Phase 0 mapping decision and source records.

**Outputs**

- A reviewable crosswalk and its validation record.

**Acceptance Criteria**

- `PH1-AC-1` (from `P-AC-1`): The crosswalk contains 1,297 shared keys mapped to 2019 IDs, 113 newer keys retaining 2023 IDs, and five 2019-only keys without target IDs; the 1,410 target IDs are unique.
- `PH1-AC-2` (from `P-AC-1`): The recorded comparison accounts for every current site link and reports no target-ID collision in the database checked.

**Validation Milestones**

- `VM-1`: Check the crosswalk counts, uniqueness, source versions, and recorded independent comparison against the preserved evidence (`PH1-AC-1`, `PH1-AC-2`).

**Task-Plan Handoff**

- Create a retrospective task plan even though the Phase 1 record reports completion. Account for the fact that the 2023 payload was rewritten after the original checks; do not assume a current rerun uses the original inputs.

**Readiness**

Ready for a retrospective task plan.

### Phase 2: Rewrite the payloads

**Goal**

Produce the Track A payloads from the crosswalk while preserving unrelated import data.

**Focus**

- Retain the completed payload rewrite as the candidate for fresh builds.
- Evaluate the rewrite against its original inputs, including row counts, changed ID values, and unchanged non-site ledger links.

**Depends On**

- The Phase 1 crosswalk and original 2023 payloads.

**Outputs**

- Corrected candidate payloads and a comparison record for Phase 3.

**Acceptance Criteria**

- `PH2-AC-1` (from `P-AC-2`): The site and dependent-table IDs in both payloads follow the crosswalk; site-link changes do not alter location references or unrelated ledger rows.
- `PH2-AC-2` (from `P-AC-2`): The site, site-location, site-reference, site-other-record, and sample-group row counts remain 1,410, 2,820, 2,165, 2,583, and 1,585 respectively; row order and values other than the intended ID tokens are unchanged.

**Validation Milestones**

- `VM-2`: Compare original and rewritten payloads using the preserved mapping and record the changed fields, unchanged content, and counts (`PH2-AC-1`, `PH2-AC-2`).

**Task-Plan Handoff**

- Create a retrospective task plan for the committed rewrite. Use the existing issue and commit as progress evidence, not as proof that every comparison passed. Phase 4 records the approved released-history exception with the deliverables.

**Readiness**

Ready for a retrospective task plan.

### Phase 3: Validate the candidate correction

**Goal**

Establish that the candidate payload, corrective change request, and ledger snapshot produce the same mapping in isolated databases.

**Focus**

- Verify the rewritten payload and reconcile the reported 2023 import replay with its validation results.
- Test the draft Track B correction against both original-2023 and already-realigned states, including verification and revert.
- Restore and compare the draft Track C snapshot with the corrected database and original ledger.

**Depends On**

- Phase 1 crosswalk and Phase 2 candidate payloads; draft Track B and Track C artifacts.
- The approved proposal and explicit permission for each named scratch database write not already authorized.

**Outputs**

- Validation results for the candidate artifacts and identified corrections needed before they are finalized.

**Acceptance Criteria**

- `PH3-AC-1` (from `P-AC-2`): Static checks and an authorized 2023 import replay show unique mapped site IDs, matching site links, intact dependent references, unchanged counts, and the expected sequence state.
- `PH3-AC-2` (from `P-AC-3`): Track B reaches the approved IDs from the original state, makes no ID changes in the already-realigned state, verifies both results, and reverts each to its starting state without orphans.
- `PH3-AC-3` (from `P-AC-4`): The restored Track C snapshot has the same 1,410 site links as the Track B result and preserves unrelated ledger rows and trace IDs.

**Validation Milestones**

- `VM-3A`: Record the static checks and authorized payload replay, including the reported replay where its evidence covers the criterion (`PH3-AC-1`).
- `VM-3B`: Record apply, verify, and revert results for both Track B starting states, including referential and sequence checks (`PH3-AC-2`).
- `VM-3C`: Record the snapshot restore and ledger comparison (`PH3-AC-3`).

**Task-Plan Handoff**

- Preserve unrelated `bugs_trace` references and require both `bugs_table = 'TSite'` and `sead_table = 'tbl_sites'` when identifying site links. Reuse earlier results only when their inputs and assertions are documented; obtain approval before any additional scratch write.

**Readiness**

Requires named scratch-target approvals; Phase 2 comparison evidence must also be available.

### Phase 4: Finalize the Sqitch deliverables

**Goal**

Make the three validated tracks reviewable and ready for authorized staging.

**Focus**

- Record the approved released-payload exception in the issue and release notes.
- Finalize the Bugs corrective change request and publish the corrected ledger as the documented input for future import generation.
- Keep the final artifacts consistent with the candidates validated in Phase 3.

**Depends On**

- Phase 3 validation results and the approved released-history exception.

**Outputs**

- A reviewable Track A correction, Track B change request, Track C ledger snapshot, and import-baseline instructions.

**Acceptance Criteria**

- `PH4-AC-1` (from `P-AC-2`): The released-history exception is explicitly approved and recorded with the corrected payload and its mapping source.
- `PH4-AC-2` (from `P-AC-3`): The Bugs change request includes deploy, verify, and revert behavior for both starting states and is linked to issue #460.
- `PH4-AC-3` (from `P-AC-4`): The published ledger snapshot and import-generation instructions identify the approved site links and the validated baseline.
- `PH4-AC-4` (from `P-AC-2`, `P-AC-3`, `P-AC-4`): The finalized payloads, change request, and snapshot are the artifacts validated in Phase 3, or changes made afterward are revalidated.

**Validation Milestones**

- `VM-4`: Review the approval, issue linkage, final artifacts, and import instructions against the Phase 3 results; revalidate changed artifacts where needed (`PH4-AC-1`–`PH4-AC-4`).

**Task-Plan Handoff**

- Preserve the 2020 archive. If the exception approval is withdrawn, stop this path and decide how to handle the already-committed rewrite before replanning; do not silently substitute the corrective-only alternative.

**Readiness**

Requires accepted Phase 3 results; the approved exception must also be recorded in the issue and release notes.

### Phase 5: Staging and sign-off

**Goal**

Confirm that the finalized correction works on staging and a full-plan rebuild.

**Focus**

- Validate the authorized staging deployment and compare it with a fresh full-plan build.
- Record checks, artifact hashes, and the correction to the released payload in the issue and release notes.

**Depends On**

- Accepted Phase 4 deliverables; explicit authorization for staging deployment and each named scratch rebuild.

**Outputs**

- Staging and rebuild validation records for release review.

**Acceptance Criteria**

- `PH5-AC-1` (from `P-AC-5`): Staging and the full-plan rebuild agree on the approved IDs and ledger links; dependent references have no orphans, relevant counts are unchanged, and the site sequence is synchronized.
- `PH5-AC-2` (from `P-AC-5`): The issue and release notes identify the mapping, final payload and ledger hashes, validation checks, and their results.

**Validation Milestones**

- `VM-5`: Review staging and rebuild results, including the Track B no-op on the rebuilt state, and verify the recorded hashes and checks (`PH5-AC-1`, `PH5-AC-2`).

**Task-Plan Handoff**

- Use the repository's staging deployment workflow. Check Glanllynnau at `2278` and the availability of the corresponding site link; record any unavailable application-level check rather than claiming it passed. Staging sign-off does not authorize production deployment.

**Readiness**

Requires accepted Phase 4 artifacts and explicit staging and scratch-rebuild approvals.

### Phase 6: Prevent recurrence and resolve external references

**Goal**

Protect future Bugs imports and make the consequences for existing links explicit before release.

**Focus**

- Decide where the pre-import guard belongs and require it before the next full Bugs import.
- Assess published links and exports, decide the compatibility approach and ID-reuse policy, and validate the agreed behavior before a production release.

**Depends On**

- Phase 1 mapping and Phase 4 published ledger; Phase 5 results for final release sign-off.
- A decision on the guard's owner and implementation location, and a decision on link compatibility and vacated-ID reuse.

**Outputs**

- A validated import guard, updated generation procedure, and recorded link and ID-reuse policy.

**Acceptance Criteria**

- `PH6-AC-1` (from `P-AC-4`): The guard accepts the approved ledger and rejects an empty ledger, a missing approved site link, or a conflicting approved site ID; the generation procedure requires the guard.
- `PH6-AC-2` (from `P-AC-6`): The impact on links and exports is assessed, a compatibility and ID-reuse policy is recorded, and its agreed checks pass before a production release.

**Validation Milestones**

- `VM-6A`: Exercise the guard with approved, empty, missing-link, and conflicting-link inputs (`PH6-AC-1`).
- `VM-6B`: Review the impact assessment and run the checks required by the selected compatibility policy (`PH6-AC-2`).

**Task-Plan Handoff**

- Policy assessment and identification of the guard's location can start before staging sign-off. Keep vacated IDs unused while the policy is unresolved. Do not assume the guard belongs to Shape Shifter or that a notice provides a redirect.

**Readiness**

Requires decisions on the guard's implementation location and the link-compatibility and ID-reuse policy.

## Cross-Phase Rules

- Use the same reviewed crosswalk for every track; distinguish source keys from target IDs and preserve non-site ledger links.
- The proposal and released-history exception are approved. This does not authorize additional scratch writes, staging, or production deployment.
- Obtain target-specific authorization and recheck occupancy and dependencies before changing any database. Do not generalize the earlier scratch results to another target.
- Create an individual task plan for every phase, including retrospective plans for Phases 0–2. Carry forward each phase criterion and validation result rather than copying the stale checklists.
- If an artifact changes after validation, repeat the affected checks before relying on its results.

## Validation Strategy

Use historical records and payload comparisons for Phases 0–2, isolated replay and restore tests for Phase 3, and artifact/approval review for Phase 4. Phase 5 compares authorized staging and full-rebuild results. Phase 6 tests the import guard and the chosen compatibility policy. Each milestone above names the phase criteria it must satisfy; exact targets, commands, and assertions belong in the individual task plans.
