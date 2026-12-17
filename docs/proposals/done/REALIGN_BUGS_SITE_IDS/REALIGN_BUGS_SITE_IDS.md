# Realign Bugs site IDs across existing and rebuilt SEAD databases

## Status

- **Implemented** (the changes are in `main`; this proposal does not record the pull request numbers). The three-track correction and the exception for editing the released 2023 import payload were approved on 2026-12-06.
- Scope: Bugs site IDs and their dependent records, import ledger, future import baseline, and link compatibility.
- Goal: keep the 2019 IDs for sites present in both Bugs imports without breaking databases that already applied the 2023 import.
- Validation: on 2026-12-07 two databases built from `empty` to `@2026.10` agreed with the crosswalk for all 1,410 site links, with no orphaned references. Record: [PHASE_5_VALIDATION.md](./data/PHASE_5_VALIDATION.md). Summary: [TLDR_DONE.md](./TLDR_DONE.md).
- Remaining follow-up: this work deployed nothing to `sead_staging` or production, which needs separate approval. As of 2026-12-07 the next full Bugs import was blocked until `sead_bugs_import#67` is fixed or the importer is replaced.
- Paths such as `docs/proposals/REALIGN_BUGS_SITE_IDS/...` in the task plans and records name the folder as it was before it moved to `done/`.

Related: [phase plan](./REALIGN_BUGS_SITE_IDS_PHASE_PLAN.md), [investigation findings](../../../investigations/site-identity-mismatch/findings.md), [crosswalk record](../../../investigations/site-identity-mismatch/archive/phase-1-summary.md), and [earlier realignment plan](../../../investigations/site-identity-mismatch/realignment-plan.md).

## Summary

The 2023 Bugs import assigned new SEAD IDs to every site it shared with the 2019 import because its generation ledger did not contain the earlier site links. The recorded decision in issue #460 treats the 2019 assignments as authoritative for those shared sites. The approved correction covers fresh builds, databases that already applied the import, and the ledger used to generate future imports. Approval is not permission to deploy.

## Problem

The same Bugs key `SITE000234` (Glanllynnau) has `site_id = 2278` in the 2019 import artifact and `4412` in the 2023 artifact. All 1,297 shared site keys changed IDs. A correction to the repository's import files alone cannot change an existing database; renumbering existing rows alone cannot make historical rebuilds consistent. Either action without a corrected ledger leaves future full imports at risk of repeating the mismatch. Renumbering may also invalidate links that use the 2023 IDs.

## Scope

- Restore 2019 IDs for the 1,297 shared Bugs site keys; retain 2023 IDs for the 113 keys that have no 2019 assignment.
- Correct the released import payload for fresh builds and provide a separate corrective change request for databases that already applied it.
- Publish a corrected `bugs_import.bugs_trace` baseline and require subsequent full-import generation to check its site links.
- Validate both database starting states and make a release decision about links to vacated IDs.

## Non-Goals

- Reintroducing the five sites present only in the 2019 source or adopting the 2020 IDs, which conflict with later site assignments.
- Renumbering unrelated providers' sites or rewriting archived 2020 change requests.
- Implementing a general identity service, or authorizing production deployment in this proposal.

## Current Behavior

The [crosswalk](./data/site_id_map.tsv) contains 1,415 source keys: 1,410 current sites with distinct target IDs and five historical-only keys with no target ID. It was checked against a staging-derived scratch database; the 2019 target range was unoccupied in that checked database. This does **not** establish the contents of every deployed database.

The two corrected 2023 payloads are committed on the `site-identity-mismatch-realignment` branch. The corrective Bugs change request, its Sqitch plan entry, and the candidate ledger snapshot are committed drafts, not validated deliverables. The change request references a nonexistent site-table column and omits the required `bugs_table = 'TSite'` ledger filter; do not deploy it before correction and validation. Issue #460 reports an authorized replay of the 2023 change request in one scratch database; the corrective change request's two-state replay, revert checks, and ledger comparison remain pending. The [earlier realignment plan](../../../investigations/site-identity-mismatch/realignment-plan.md) is historical; use the phase task plans for current progress. Neither staging deployment nor production deployment is authorized.

## Proposed Design

Use the reviewed crosswalk as the common source for three linked outcomes:

1. **Track A — fresh builds:** Retain the corrected 2023 Bugs payloads so a rebuild assigns the 2019 IDs to shared site keys. The approved exception to the usual append-only treatment of released Sqitch changes accepts that old and corrected copies of the *same* released change request produce different results; databases that have already applied it will not change automatically.
2. **Track B — already-applied databases:** Add a Bugs corrective change request that remaps site rows, all dependent `site_id` references, and only the `bugs_trace` links targeting `tbl_sites`. It must refuse unexpected states, verify the result, support a safe revert, and make no ID changes on a database already built from Track A.
3. **Track C — future imports:** Publish the corrected ledger snapshot derived from Track A and checked against Track B's result. Document it as the starting ledger for a full Bugs import. Before import generation, fail if the ledger is empty or approved site links are missing or changed; determine the owner and location of this guard during planning rather than assuming it belongs in Shape Shifter.

Leave the five historical-only keys without a target ID. Do not reuse the IDs vacated by the 1,297 remapped sites while their link-compatibility policy is unresolved.

## Alternatives Considered

- **Corrective change request only:** Preserves append-only Sqitch history and can fix databases that apply the new change. It does not repair rebuilds stopped at the earlier release tag. Prefer this alternative if reviewers reject the Track A exception; the already-committed payload rewrite would then need a separately agreed disposition.
- **Keep 2023 IDs and redirect older links:** Avoids renumbering database rows but does not implement the recorded decision to restore 2019 IDs. It still needs an authoritative crosswalk and a corrected future-import process.

## Risks And Tradeoffs

- Rewriting a released payload changes historical rebuild results. Record the approved exception in the issue and release notes; Track B is still needed for databases that applied the original payload.
- Foreign keys and import-ledger references must move with site rows. Site-link updates must use both `bugs_table = 'TSite'` and `sead_table = 'tbl_sites'`: many `TSite` ledger entries point to location tables, not sites.
- A newer reference to `4412` may stop resolving after Glanllynnau returns to `2278`. The impact on published URLs, exports, and other deployed databases has not been established. Decide the alias/redirect or notice policy and whether vacated IDs are reserved before a production release.

## Testing And Validation

Check that the revised payload has unchanged row counts, unique site IDs, matching site/ledger links, and no broken child-table references. Replay the 2023 import from the corrected payload in a scratch database. Apply, verify, and revert Track B against both original-2023 and already-corrected starting states; compare Track C's restored ledger against the corrected result. After explicit authorization, validate a staging deployment and a full-plan scratch rebuild, including sequence state, counts, foreign keys, and the Glanllynnau mapping. Record the payload and ledger hashes and the checks run. No further scratch writes or staging deployment follow merely from approving this document.

## Acceptance Criteria

- `P-AC-1`: The reviewed crosswalk maps all 1,297 shared site keys to their 2019 IDs, retains the 113 newer keys' 2023 IDs, and leaves the five 2019-only keys without target IDs.
- `P-AC-2`: A fresh rebuild with Track A has the expected site and dependent-table IDs, unchanged row counts, and matching `tbl_sites` ledger links; the released-history exception is recorded and approved.
- `P-AC-3`: Track B moves the original 2023 state to the approved IDs, changes no IDs on an already-corrected database, passes verification in both states, and reverts each to its original state without orphaned references.
- `P-AC-4`: Track C restores the same 1,410 site links as the corrected database without changing unrelated ledger rows or trace IDs; the full-import guard rejects empty, missing, or conflicting approved site links.
- `P-AC-5`: Authorized staging and full-rebuild checks confirm the intended site IDs, ledger links, child-table integrity, counts, and sequence state; results and artifact hashes are recorded in the issue and release notes.
- `P-AC-6`: Before a production release, the impact of vacated IDs on links and exports is assessed, a compatibility and ID-reuse policy is recorded, and its agreed checks pass.

## Planning Handoff

- The 2019 IDs for shared keys and the 2023 IDs for new keys are the recorded mapping decision. The released-history exception is approved; this is not authorization for additional scratch writes or deployment.
- Preserve non-site `bugs_trace` links, the five absent keys' empty target IDs, the untouched 2020 archive, and a no-op Track B path for fresh builds.
- Use the phase plan for delivery sequencing, reconciling the earlier plan's outdated checklist with the committed Track A payloads, draft Track B/C artifacts, and issue #460.
- Resolve the link/ID-reuse policy by release sign-off, and identify where the import guard runs before the next full Bugs import. Require approval for each named scratch write and for staging deployment; do not infer production approval.

## Final Recommendation

Proceed with the approved three-track correction subject to the stated validation gates and separate authorizations. Keep the investigation as the factual record and use the phase plan for delivery sequencing.
