# Phase 4 task plan: finalize the Sqitch deliverables

## Phase Summary

**Goal:** Make the three validated tracks reviewable and ready for authorized staging.

**Plan readiness:** Complete. Phase 3 is complete, and the Track B artifacts, the snapshot, and the exception record are on `dev` (PR #471, merge commit `ecca333`).

**Phase status:** Complete on 2026-12-06. All four acceptance criteria have evidence. Phase 5 (staging and sign-off) and Phase 6 (import guard) remain; nothing has been deployed.

**Sources:** [Approved proposal](./REALIGN_BUGS_SITE_IDS.md), [Phase 4](./REALIGN_BUGS_SITE_IDS_PHASE_PLAN.md#phase-4-finalize-the-sqitch-deliverables), [Phase 2 task plan](./REALIGN_BUGS_SITE_IDS_PHASE_2_TASK_PLAN.md), [Phase 3 task plan](./REALIGN_BUGS_SITE_IDS_PHASE_3_TASK_PLAN.md), and the [earlier Phase 4 checklist](../../../investigations/site-identity-mismatch/realignment-plan.md#phase-4--wire-into-sqitch).

**Acceptance criteria:**

- [x] `PH4-AC-1` (from `P-AC-2`): The released-history exception is explicitly approved and recorded with the corrected payload and its mapping source. Evidence: `T1.1`, `T1.2`, `V-1`. *Evidence 2026-12-06: `V-1`.*
- [x] `PH4-AC-2` (from `P-AC-3`): The Bugs change request includes deploy, verify, and revert behavior for both starting states and is linked to issue #460. Evidence: `T2.1`, `T2.2`, `T4.2`, `V-2`, `V-4`, `V-6`. *Evidence 2026-12-06: `V-2`, `V-4`, `V-6`.*
- [x] `PH4-AC-3` (from `P-AC-4`): The published ledger snapshot and import-generation instructions identify the approved site links and the validated baseline. Evidence: `T3.1`, `T3.2`, `T3.3`, `T4.2`, `V-3`–`V-6`. *Evidence 2026-12-06: `V-3`–`V-6`.*
- [x] `PH4-AC-4` (from `P-AC-2`, `P-AC-3`, `P-AC-4`): The finalized payloads, change request, and snapshot are the artifacts validated in Phase 3, or changes made afterward are revalidated. Evidence: `T4.1`, `T4.2`, `T4.3`, `V-4`, `V-6`, `V-7`. *Evidence 2026-12-06: `V-4`, `V-6`, `V-7`; `T4.3` records the remaining open items.*

The approved proposal does not authorize database writes, staging or production deployment, issue edits, commits, or pushes. The [repository agent rules](../../../../AGENTS.md) prohibit agents from writing to the database; a permitted operator must perform separately approved scratch operations.

## Repository Findings

**Repository basis:** `site-identity-mismatch-realignment`, commit `6a845f38db0ae175b37bdbda2104eaff9e3f84df`, inspected 2026-12-06. Uncommitted drafts and the current GitHub issue bodies were considered.

| Evidence | Finding | Planning implication |
| --- | --- | --- |
| [2023 wrapper](../../../../bugs/deploy/20231211_DML_SUBMISSION_BUGS_20231219_COMMIT.sql), its two gzip payloads, and [Phase 2 task plan](./REALIGN_BUGS_SITE_IDS_PHASE_2_TASK_PLAN.md) | The payload rewrite is committed in `305b468`. The wrapper's mapping and released-payload notes are uncommitted. Read-only Phase 2 comparisons passed, but its gzip byte-reproducibility question remains open. | Keep the current candidate and its history; do not claim that gzip byte reproducibility was proved. |
| [Proposal](./REALIGN_BUGS_SITE_IDS.md), [issue #460](https://github.com/humlab-sead/sead_change_control/issues/460), and [release notes](../../../RELEASE-NOTES.md) | The proposal records approval on 2026-12-06. The issue and uncommitted release note describe the correction, but do not explicitly record that approval; the issue names the old crosswalk path. | Record the approval and current mapping source in both places without implying that deployment was approved. |
| [Bugs plan](../../../../bugs/sqitch.plan), [deploy](../../../../bugs/deploy/20261030_DML_REALIGN_BUGS_SITE_IDS.sql), [verify](../../../../bugs/verify/20261030_DML_REALIGN_BUGS_SITE_IDS.sql), [revert](../../../../bugs/revert/20261030_DML_REALIGN_BUGS_SITE_IDS.sql), and [embedded map](../../../../bugs/deploy/20261030_DML_REALIGN_BUGS_SITE_IDS/site_id_map.sql) | The committed draft plan entry names #460, and the scripts' 1,410 embedded mappings match the crosswalk. Their ledger operations omit `bugs_table = 'TSite'`, and their site lookup uses a nonexistent column; database behavior is not yet validated. | Correct and test the draft as Phase 3 requires. Do not deploy it or treat script presence or a successful verify alone as proof of the correction. |
| [Draft snapshot](../../../../bugs/deploy/20261030_DML_REALIGN_BUGS_SITE_IDS/bugs_trace_ledger.sql.gz) and [issue #162](https://github.com/humlab-sead/sead_change_control/issues/162) | The snapshot is a committed draft. Its 530 trace INSERT statements match the corrected payload byte for byte, and gzip integrity passes. Issue #162 already points to it, but the snapshot has not been restored or compared with Track B. Its SQL truncates `bugs_import.bugs_trace` before loading. | Do not use the published restore instruction as evidence of a safe or available baseline. Warn about the destructive, unvalidated draft and publish only the validated artifact. |
| [Phase 3 task plan](./REALIGN_BUGS_SITE_IDS_PHASE_3_TASK_PLAN.md) | Static checks have results, but the reported Track A replay lacks detailed evidence; Track B's two-state apply/revert and the Track C restore/comparison are pending. | Phase 4 final acceptance depends on the named Phase 3 checks and their recorded input hashes. |
| [2020 archive](../../../../bugs/archive/deploy/) | No tracked changes or non-ignored untracked paths matching `20200313_*` were found since pre-rewrite commit `799ad5c`. | Preserve the archive and repeat the comparison before final acceptance. |

No separate Phase 4 data or output artifact was found in the investigation directory. The crosswalk was already moved to [proposal data](./data/site_id_map.tsv); the draft embedded map and snapshot are operational inputs referenced by the change request and must remain under `bugs/deploy/`.

## Scope

**In scope:** Record the approved exception and mapping source; review and finalize the existing Track A, B, and C artifacts; update the import-baseline instructions; compare final artifacts with Phase 3 validation; preserve the 2020 archive.

**Out of scope:** Performing Phase 3 database tests, staging or production deployment, the Phase 6 import guard and external-link policy, and editing implementation or issues while creating this plan. No new change request or duplicate issue is needed.

## Work Breakdown

### Area 1: Record the released-payload exception

**Objective:** Make the approved exception, corrected payload, and mapping source traceable.

**Affected resources:** Proposal, [2023 wrapper](../../../../bugs/deploy/20231211_DML_SUBMISSION_BUGS_20231219_COMMIT.sql), [crosswalk](./data/site_id_map.tsv), [issue #460](https://github.com/humlab-sead/sead_change_control/issues/460), and [release notes](../../../RELEASE-NOTES.md).

**Dependencies:** Recorded proposal approval; separately authorized issue edit.

**Tasks:**

- [x] `T1.1` **Change:** Record the existing approval and Track A candidate.
  - **Target:** Proposal status, Phase 2 task plan, and current wrapper note.
  - **Current → required:** The proposal approves the exception; both corrected gzip files are committed, and the wrapper identifies the mapping in an uncommitted note.
  - **Implementation:** Confirm the source approval, payload commit, candidate paths, and current crosswalk fingerprint.
  - **Constraints:** The note is not proof of deployment or of completed Phase 3 validation.
  - **Validation:** `V-1`.
- [x] `T1.2` **Change:** Record the approved exception with the current mapping source in the issue and release notes. **Progress 2026-12-06:** with the user's permission, issue #460 now records the approved exception, the current crosswalk path, and the need for Track B (links pinned to commit `71dcbdf`). Still open: review and commit the uncommitted wrapper note and release note so all three records agree. **Result 2026-12-06:** issue #460, the wrapper note, and the release note now all record the approved exception, the crosswalk path, and the need for Track B on already-applied databases; the wrapper and release note are on `dev` (PR #471 merged into `dev` as `ecca333`).
  - **Target:** Issue #460, `docs/RELEASE-NOTES.md`, and the 2023 wrapper note.
  - **Current → required:** Issue and release notes describe the correction without explicitly recording approval; the issue still names the former crosswalk location.
  - **Implementation:** With permission to edit the issue, identify the approved exception, corrected payload, current crosswalk path, and need for Track B on already-applied databases. Keep the wrapper, issue, and release note consistent.
  - **Constraints:** Do not imply staging or production deployment occurred. Preserve the note that the `.dcomp` and `.xls` files are historical comparison output.
  - **Validation:** `V-1`.

**Completion evidence:** Approval and mapping source agree across the proposal, issue, wrapper, and release notes.

### Area 2: Finalize the corrective change request

**Objective:** Deliver the validated Track B change and its issue-linked Sqitch entry.

**Affected files:** `bugs/sqitch.plan`, Track B deploy, verify, revert, and embedded map files listed above.

**Dependencies:** Phase 3 predicate correction, accepted two-state validation, and issue #460.

**Tasks:**

- [x] `T2.1` **Change:** Record the existing issue-linked drafts and embedded mapping.
  - **Target:** `bugs/sqitch.plan` and the four Track B files.
  - **Current → required:** The local entry and scripts exist; the embedded map must match the reviewed active crosswalk rows.
  - **Implementation:** Parse the Sqitch plan entry and use the recorded Phase 3 map comparison.
  - **Constraints:** These checks do not establish deploy, verify, or revert behavior.
  - **Validation:** `V-2`.
- [x] `T2.2` **Change:** Finalize the Phase 3-validated Track B artifacts. **Result 2026-12-06:** both predicates are in every `tbl_sites` ledger operation (deploy 7, verify 5, revert 4), the site lookup uses the ledger link, and the hashes match the inputs tested in Phase 3 ([PHASE_3_VALIDATION.md](./data/PHASE_3_VALIDATION.md)). The plan entry is issue-linked to #460 and was not regenerated.
  - **Target:** Existing Track B deploy, verify, revert, embedded map, and `bugs/sqitch.plan`.
  - **Current → required:** The draft lacks the approved two-field ledger filter and its database behavior is untested.
  - **Implementation:** Use the corrected candidate and accepted Phase 3 results. Confirm both ledger predicates, all dependent tables, collision handling, original-state apply, already-realigned no-op, verification, revert, sequence behavior, and the issue-linked plan entry.
  - **Constraints:** Do not rerun `bin/add-change-request` for the existing entry: it can add a duplicate change or post an issue comment. If Phase 3 results or repository state conflict with this plan, stop and report rather than inventing a replacement design.
  - **Validation:** `V-2`, `V-4`, `V-6`.

**Completion evidence:** The issue-linked scripts are the corrected, validated Track B artifacts for both starting states.

### Area 3: Publish the validated import baseline

**Objective:** Make the validated Track C ledger and safe import instructions available together.

**Affected resources:** Draft snapshot and Track B header under `bugs/deploy/`, [crosswalk](./data/site_id_map.tsv), and [issue #162](https://github.com/humlab-sead/sead_change_control/issues/162).

**Dependencies:** An interim warning in issue #162 requires issue-edit permission. Publication and final instructions require accepted Phase 3 Track B and Track C results and permission for issue edits and publication.

**Tasks:**

- [x] `T3.1` **Change:** Compare the draft snapshot's trace INSERT statements with the corrected payload.
  - **Target:** `bugs_import.sql.gz` and `bugs_trace_ledger.sql.gz`.
  - **Current → required:** The snapshot should be derived from the corrected Phase 2 payload.
  - **Implementation:** Stream and compare the complete trace INSERT statements; check the snapshot's gzip integrity and fingerprint.
  - **Constraints:** A file comparison is not a restore or a comparison with the Track B database.
  - **Validation:** `V-3`.
- [x] `T3.2` **Change:** Publish the validated snapshot and crosswalk with the corrective change. **Progress 2026-12-06:** the branch was pushed (commit `71dcbdf`), so the validated snapshot and crosswalk are available at that commit. They are not yet on `dev`; publication through a pull request is still open. **Result 2026-12-06:** the validated snapshot (`83dc962c9914c4ff…`) and crosswalk (`8a6430e0d6c849f4…`) are on `dev` with those hashes (PR #471 merged into `dev` as `ecca333`).
  - **Target:** `bugs/deploy/20261030_DML_REALIGN_BUGS_SITE_IDS/bugs_trace_ledger.sql.gz` and `docs/proposals/REALIGN_BUGS_SITE_IDS/data/site_id_map.tsv`.
  - **Current → required:** Both files are tracked locally; Phase 3 has not accepted the snapshot.
  - **Implementation:** After Phase 3 acceptance, make the exact validated files available at a repository reference accessible to reviewers and future import operators, using a separately approved publication workflow.
  - **Constraints:** Keep the snapshot with the change request; do not publish the unvalidated draft as an approved baseline or infer permission to commit or push.
  - **Validation:** `V-4`, `V-5`, `V-6`.
- [x] `T3.3` **Change:** Make the import instructions identify the published baseline and restore risks. **Progress 2026-12-06:** with the user's permission, issue #162 step 3 now warns that the restore truncates the ledger, restricts it to the temporary copy, and links the validated snapshot and crosswalk at commit `71dcbdf`. Still open: the Track B header note. **Result 2026-12-06:** issue #162 step 3 warns that the restore truncates the ledger, limits it to the temporary copy, and links the validated files at commit `71dcbdf`; the Track B header already names the snapshot and forbids starting from an empty ledger. No guard exists yet (Phase 6).
  - **Target:** Issue #162 and the Track B header; issue #460 for the final artifact reference.
  - **Current → required:** The issue already gives a restore command for an unvalidated snapshot; the header describes the intended baseline.
  - **Implementation:** With permission to edit the issues, warn that the current draft is unvalidated and that restoring it truncates the existing ledger. After publication, identify the validated snapshot and crosswalk, require a compatible target and separately authorized operator, and retain the instruction not to start from an empty ledger.
  - **Constraints:** Do not restore to staging, production, or an unapproved target. Do not claim the Phase 6 pre-import guard exists.
  - **Validation:** `V-4`, `V-5`.

**Completion evidence:** The published snapshot is the validated candidate, and the import instructions point to it and state the restore risk.

### Area 4: Verify final artifacts and accept the phase

**Objective:** Show that the reviewable artifacts retain Phase 3 validation and preserve the archive.

**Affected resources:** Phase 3 validation record `data/PHASE_3_VALIDATION.md` (**NEW**), the nine candidate inputs listed in the Phase 3 task plan, `bugs/sqitch.plan`, the 2020 archive, and this plan.

**Dependencies:** Areas 1–3 and accepted Phase 3 results.

**Tasks:**

- [x] `T4.1` **Change:** Establish the archive comparison baseline.
  - **Target:** `bugs/archive/deploy/20200313_*` relative to commit `799ad5c`.
  - **Current → required:** The archived 2020 changes must remain untouched by the realignment.
  - **Implementation:** Compare tracked changes and non-ignored untracked paths with the pre-rewrite baseline.
  - **Constraints:** The check covers this branch and worktree relative to that commit, not earlier repository history.
  - **Validation:** `V-7`.
- [x] `T4.2` **Change:** Match final artifacts to accepted Phase 3 inputs. **Result 2026-12-06:** all nine inputs match the Phase 3 record (`V-6`); only the wrapper differs, by its uncommitted comment note.
  - **Target:** Phase 3 validation record and final crosswalk, wrapper, payloads, Track B scripts/map, and snapshot.
  - **Current → required:** Candidate fingerprints exist, but Phase 3 database results are not accepted.
  - **Implementation:** Recalculate SHA-256 for all nine Phase 3 inputs; compare each with the inputs recorded for the accepted checks. If an artifact changed, rerun the affected Phase 3 checks and record their results before accepting it.
  - **Constraints:** Obtain separate authorization and a permitted operator for any required scratch write; a historical permission is not permission to rerun.
  - **Validation:** `V-4`, `V-6`.
- [x] `T4.3` **Change:** Record final review results and phase status. **Result 2026-12-06:** hashes, checks, and results are recorded here, in [PHASE_3_VALIDATION.md](./data/PHASE_3_VALIDATION.md), and in issue #460; the release note records the correction. Phase 5 results and release sign-off remain separate.
  - **Target:** This task plan, issue #460, and release notes.
  - **Current → required:** The phase has partial findings, not accepted deliverables.
  - **Implementation:** Record artifact references, hashes, checks and results; update criterion and task checkboxes only when supported. Carry any unresolved gzip-reproducibility finding forward without claiming success.
  - **Constraints:** Phase 5 staging results and final release sign-off remain separate; do not close this plan while its definition of done is unmet.
  - **Validation:** `V-1`–`V-7`.

**Completion evidence:** Every final input has matching accepted validation or an affected-check rerun, archive preservation is confirmed, and all acceptance criteria and definition-of-done items are met.

## Acceptance-Criteria Coverage

| Criterion | Task IDs | Validation IDs | Expected evidence |
| --- | --- | --- | --- |
| `PH4-AC-1` | `T1.1`, `T1.2`, `T4.3` | `V-1` | Approval, payload correction, and current mapping source agree across the required records. |
| `PH4-AC-2` | `T2.1`, `T2.2`, `T4.2`, `T4.3` | `V-2`, `V-4`, `V-6` | Issue-linked Track B files pass the accepted two-state checks and match their validated inputs. |
| `PH4-AC-3` | `T3.1`, `T3.2`, `T3.3`, `T4.2`, `T4.3` | `V-3`, `V-4`, `V-5`, `V-6` | Published ledger and instructions identify the validated links and safe baseline. |
| `PH4-AC-4` | `T4.1`, `T4.2`, `T4.3` | `V-4`, `V-6`, `V-7` | Final inputs match accepted Phase 3 evidence or affected checks were repeated; the archive remains unchanged. |

## Validation And Testing

Commands below run from the `sead_change_control` repository root. No database write, restore, deployment, or issue edit was performed during planning.

| ID | Check and method | Covers | Expected result | Baseline |
| --- | --- | --- | --- | --- |
| `V-1` | Compare the proposal approval and current crosswalk path with issue #460, the 2023 wrapper, and release notes; run `git diff --check -- bugs/deploy/20231211_DML_SUBMISSION_BUGS_20231219_COMMIT.sql docs/RELEASE-NOTES.md`. | `PH4-AC-1` | Approval, mapping source, released-history exception, and deployment status agree; tracked-file whitespace check passes. | **Pass, 2026-12-06:** the proposal records the approval; issue #460, the wrapper, and the release note each record the exception and the crosswalk path; none says that a deployment occurred; `git diff --check` passes. |
| `V-2` | Run `/usr/bin/sqitch --no-pager plan -C bugs --change-pattern '^20261030_DML_REALIGN_BUGS_SITE_IDS$'`; compare the embedded map and both ledger predicates using Phase 3 `V-3`. Review the deploy, verify, and revert scripts and issue linkage. | `PH4-AC-2` | One plan entry links #460, 1,410 map tuples match, and every site-link selection/update uses both predicates. | **Pass, 2026-12-06:** `/usr/bin/sqitch` shows one plan entry linked to #460; the embedded map matches (Phase 3 `T2.1`); every `tbl_sites` ledger selection and update uses both predicates (deploy 7, verify 5, revert 4); the Track B scripts behave correctly in both starting states ([PHASE_3_VALIDATION.md](./data/PHASE_3_VALIDATION.md)). |
| `V-3` | Stream raw lines from each `INSERT INTO bugs_import.bugs_trace(` header through its terminating semicolon in the corrected `bugs_import.sql.gz` and snapshot; compare statement count, byte count, and SHA-256. Run `gzip -t bugs/deploy/20261030_DML_REALIGN_BUGS_SITE_IDS/bugs_trace_ledger.sql.gz`. | `PH4-AC-3` | All trace INSERT bytes match and the snapshot gzip is intact. | **Pass, file comparison only:** 530 statements and 159,061,311 bytes in each stream; SHA-256 `383fee24937299ca1d926f4768a21557333a205c3bc375b2cf2525af8e136635`. Gzip integrity passed on 2026-12-06. |
| `V-4` | Review the accepted Phase 3 record for `PH3-AC-1`–`PH3-AC-3` and its `V-5`–`V-7` results, including target approvals, input hashes, both Track B states, independent ID checks, revert, snapshot restore, unrelated rows, and trace IDs. | `PH4-AC-2`–`PH4-AC-4` | All three criteria have attributable passing results for the final inputs; a successful verify alone is not sufficient. | **Pass for `PH3-AC-1`–`PH3-AC-3`, 2026-12-06:** see [PHASE_3_VALIDATION.md](./data/PHASE_3_VALIDATION.md). The earlier replay database was inspected read-only; Track B and Track C were tested in a scratch container. |
| `V-5` | Inspect the published repository reference and issue #162 after authorized updates. Confirm snapshot and crosswalk paths and hashes, the validated baseline, target compatibility, and the `TRUNCATE` warning; compare issue #460 and the Track B header. | `PH4-AC-3` | The referenced files are available and match accepted validation; instructions do not present an unvalidated or destructive restore as safe by default. | **Pass, 2026-12-06:** on `dev`, the snapshot has SHA-256 `83dc962c9914c4ff…` and the crosswalk `8a6430e0d6c849f4…`, matching the validated inputs; issue #162 carries the `TRUNCATE` warning and links the files at commit `71dcbdf`; the Track B header names the snapshot and forbids an empty ledger. |
| `V-6` | Run `sha256sum` on the nine files in the Phase 3 candidate-hash table and compare with accepted Phase 3 inputs. Repeat affected Phase 3 checks when any input differs, and review the final plan entry. | `PH4-AC-2`–`PH4-AC-4` | Each final input matches its accepted result, or the affected checks pass again against the changed input. | **Pass, 2026-12-06:** hashes of the nine inputs: crosswalk `8a6430e0d6c849f4…`; payloads `df754e5bcd4a6000…` and `b59ce74f826c82ce…`; Track B deploy `7550c801d2d29a6f…`, verify `2fb8d02c082929dd…`, revert `7441a5443b022290…`; map `4eb30a136c558d37…`; snapshot `83dc962c9914c4ff…`. All equal the inputs in [PHASE_3_VALIDATION.md](./data/PHASE_3_VALIDATION.md). The wrapper has an uncommitted comment-only note (`57aafe5f46495a13…` with the note); its behavior was not changed. |
| `V-7` | Run `git diff --name-status 799ad5c -- 'bugs/archive/deploy/20200313_*'` and `git ls-files --others --exclude-standard -- 'bugs/archive/deploy/20200313_*'`. | Archive preservation | Both commands produce no paths. | **Pass:** both were empty on 2026-12-06; `799ad5c` is an ancestor of the current commit. |

The snapshot gzip SHA-256 is `83dc962c9914c4ff05862d8221e8cdc114779007177652c35dee9b9af23c8e6a`; the crosswalk SHA-256 is `8a6430e0d6c849f4f0aa0eda16697dec28dbec1e6653c7f785770e242a6f312b`. These fingerprints identify the current drafts, not accepted Phase 3 results.

## Deliverables

| Deliverable | Target | Task IDs | Completion evidence |
| --- | --- | --- | --- |
| Phase 4 task plan | `docs/proposals/REALIGN_BUGS_SITE_IDS/REALIGN_BUGS_SITE_IDS_PHASE_4_TASK_PLAN.md` (**NEW**) | `T1.1`, `T2.1`, `T3.1`, `T4.1`, `T4.3` | Progress, checks, and acceptance evidence are recorded without closing unmet work. |
| Exception record | Issue #460, `docs/RELEASE-NOTES.md`, and `bugs/deploy/20231211_DML_SUBMISSION_BUGS_20231219_COMMIT.sql` | `T1.1`, `T1.2`, `T4.3` | Approved exception and current mapping source are explicit and consistent. |
| Track A payloads | `bugs/deploy/20231211_DML_SUBMISSION_BUGS_20231219_COMMIT/public.sql.gz` and `bugs_import.sql.gz` | `T1.1`, `T4.2` | Committed candidate files match accepted Phase 3 inputs. |
| Corrective change request | `bugs/sqitch.plan`, `bugs/deploy/20261030_DML_REALIGN_BUGS_SITE_IDS.sql`, `bugs/deploy/20261030_DML_REALIGN_BUGS_SITE_IDS/site_id_map.sql`, and matching `bugs/verify/` and `bugs/revert/` SQL files | `T2.1`, `T2.2`, `T4.2` | Corrected, issue-linked files match accepted two-state validation. |
| Import baseline | `bugs/deploy/20261030_DML_REALIGN_BUGS_SITE_IDS/bugs_trace_ledger.sql.gz`, `docs/proposals/REALIGN_BUGS_SITE_IDS/data/site_id_map.tsv`, and issue #162 | `T3.1`–`T3.3`, `T4.2` | Published files match the accepted snapshot and mapping; instructions state the restore risk. |
| Phase 3 validation record | `docs/proposals/REALIGN_BUGS_SITE_IDS/data/PHASE_3_VALIDATION.md` (**NEW**, produced by Phase 3) | `T2.2`, `T3.2`, `T4.2` | Accepted results identify tested inputs, targets, checks, and outcomes. |

## Progress Tracker

| Area | Status | Dependencies | Notes |
| --- | --- | --- | --- |
| 1 — Exception record | Done | Approval; issue-edit permission | Issue #460, wrapper note, and release note agree; on `dev` via PR #471. |
| 2 — Corrective change | Done | Phase 3 correction and accepted two-state validation | Corrected and validated in both starting states; hashes match Phase 3. |
| 3 — Import baseline | Done | Accepted Phase 3 comparison; issue-edit and publication permission | Validated snapshot and crosswalk are on `dev`; issue #162 updated. |
| 4 — Final acceptance | Done | Areas 1–3; accepted Phase 3 results | `V-1` to `V-7` pass; archive unchanged. |

## Definition Of Done

- [x] All four Phase 4 acceptance criteria have implementation and validation evidence.
- [x] The approved released-history exception and current mapping source are recorded in the issue, wrapper, and release notes.
- [x] The corrected Track B change is issue-linked and has accepted apply, no-op, verify, and revert results for both starting states.
- [x] The published snapshot and import instructions identify the validated baseline and explain the destructive restore.
- [x] Final artifact hashes match accepted Phase 3 inputs, or affected checks have been repeated and accepted.
- [x] The 2020 archive remains unchanged relative to the pre-rewrite baseline.
- [x] Required checks, deliverables, progress updates, deviations, and follow-up are recorded.
- [x] No unresolved question affects Phase 4 correctness, validation, publication, or authorization.

## Risks And Open Questions

- **Resolved 2026-12-06:** the issue edits and publication were done with the user's permission. The links in issues #460 and #162 point at commit `71dcbdf`, which is in `dev`'s history.
- **Published instruction (updated 2026-12-06):** issue #162 step 3 now warns about the destructive restore and links the validated snapshot at commit `71dcbdf`. The link should be revisited once the files reach `dev`.
- **Released-history exception:** If approval is withdrawn, stop and decide the disposition of the committed Track A rewrite before replanning; do not silently switch to a corrective-only approach. (Approval is recorded in issue #460, the wrapper, and the release note.)
- **Gzip reproduction (resolved 2026-12-06):** the user accepted the verified SQL content and fixed gzip headers as sufficient (Phase 2). Byte reproduction was not achieved.
