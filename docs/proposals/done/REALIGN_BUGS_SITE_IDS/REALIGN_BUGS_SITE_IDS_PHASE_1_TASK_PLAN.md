# Phase 1 task plan: freeze the crosswalk

## Phase Summary

**Goal:** Establish the reviewed source-key mapping used by all three tracks.

**Plan readiness:** Complete. The moved crosswalk was pushed on branch `site-identity-mismatch-realignment` (commit `84a07d4`), and issue [#460](https://github.com/humlab-sead/sead_change_control/issues/460) now links to it at that commit.

**Phase status:** Complete on 2026-12-06. Both phase criteria and the issue-reference task have evidence. No pull request exists yet for the branch, so the file is not on `dev`; the issue link is pinned to the commit.

**Sources:** [Approved proposal](./REALIGN_BUGS_SITE_IDS.md), [Phase 1](./REALIGN_BUGS_SITE_IDS_PHASE_PLAN.md#phase-1-freeze-the-crosswalk), [earlier Phase 1 work](../../../investigations/site-identity-mismatch/realignment-plan.md#phase-1--freeze-the-crosswalk-as-a-reviewable-artifact), and [Phase 1 record](../../../investigations/site-identity-mismatch/archive/phase-1-summary.md).

**Acceptance criteria:**

- [x] `PH1-AC-1` (from `P-AC-1`): The crosswalk contains 1,297 shared keys mapped to 2019 IDs, 113 newer keys retaining 2023 IDs, and five 2019-only keys without target IDs; the 1,410 target IDs are unique. Evidence: `T1.1`, `V-1`, `V-2`.
- [x] `PH1-AC-2` (from `P-AC-1`): The recorded comparison accounts for every current site link and reports no target-ID collision in the database checked. Evidence: `T2.1`, `V-3`.

The Phase 0 mapping decision and completed baseline are recorded in the [Phase 0 task plan](./REALIGN_BUGS_SITE_IDS_PHASE_0_TASK_PLAN.md). This plan does not authorize database writes, deployment, committing, pushing, or editing the GitHub issue.

## Repository Findings

**Repository basis:** `site-identity-mismatch-realignment`, commit `6a845f38db0ae175b37bdbda2104eaff9e3f84df`, inspected 2026-12-06. Existing uncommitted changes, including the Phase 1 artifact move, path updates, and this plan, were considered.

| Evidence | Finding | Planning implication |
| --- | --- | --- |
| [Crosswalk](./data/site_id_map.tsv) | The relocated file has 1,415 source keys and SHA-256 `8a6430e0d6c849f4f0aa0eda16697dec28dbec1e6653c7f785770e242a6f312b`, matching the Phase 1 record and its pre-move value. | Use this file as the common mapping. The move did not change its bytes. |
| Commit `799ad5c6447e850f3d3786a89581cffc51fe566a` | The generator and the 2019, 2020, and 2023 inputs preserved at this commit reproduce the crosswalk byte for byte and pass all 39 checks. | Use these pre-rewrite inputs for retrospective regeneration; record their hashes in `V-2`. The historical record does not contain input hashes proving the exact bytes used in the earlier run. |
| Commit `305b468` and the current [generator](../../../investigations/site-identity-mismatch/site_id_map.py) | Track A changed the 2023 payloads after Phase 1. With the current payloads, the generator rejects three old-input assertions and writes no output. | Do not treat a current-input rerun as a reproduction of Phase 1. |
| Phase 1 record and the retained Phase 0 staging dump | The record reports five zero-result comparisons in `sead_staging_validation`. A separate read-only comparison of the dump found all 1,410 site links, no old-ID mismatches or orphans, and no target-ID collisions. | The dump check supports the recorded result but is not a new check of the historical scratch database or any current target. |
| [Issue #460](https://github.com/humlab-sead/sead_change_control/issues/460) | Its progress section names `docs/investigations/site-identity-mismatch/site_id_map.tsv`, the path before this move. The earlier Phase 1 task requested issue-level audit evidence. | Publish the moved file and update the issue reference after authorization; until then the issue does not identify the new location. |

The 2020 trace is retained as an input to `id_2020`; its assignments are not adopted as target IDs. A site link requires both `bugs_table = 'TSite'` and `sead_table = 'tbl_sites'`.

## Scope

**In scope:** Verify the historical inputs and crosswalk, qualify the independent comparison, relocate the generated crosswalk, update directly affected paths, and retain the earlier issue-reference task.

**Out of scope:** Rewriting the payloads or mapping rules, running a database restore or comparison, modifying database rows, deploying, and accepting any later-phase deliverable.

## Work Breakdown

### Area 1: Verify the historical crosswalk

**Objective:** Account for every source key and reproduce the frozen mapping from preserved inputs preceding Track A.

**Affected files:** [Crosswalk](./data/site_id_map.tsv), [generator](../../../investigations/site-identity-mismatch/site_id_map.py), and the input files named in `V-2`.

**Dependencies:** The Phase 0 mapping decision and commit `799ad5c`.

**Tasks:**

- [x] `T1.1` **Change:** Verify crosswalk composition, mapping rules, uniqueness, and source versions.
  - **Target:** `site_id_map.tsv` and the four input files listed in `V-2`.
  - **Current → required:** The historical record reports 1,415 keys; the retained file and the original inputs must independently reproduce those rows and rules.
  - **Implementation:** Check all six columns and each provenance category. Regenerate in a temporary directory from commit `799ad5c`; compare bytes and record all four input hashes.
  - **Constraints:** Keep five historical-only target IDs empty; preserve the 2020 values as audit information, not target IDs.
  - **Validation:** `V-1`, `V-2`.

**Completion evidence:** The counts and rules pass, the 1,410 targets are unique, and the original inputs reproduce the recorded crosswalk hash.

### Area 2: Reconcile the independent comparison

**Objective:** Preserve what was reported about the checked scratch database and distinguish it from the separately inspected dump.

**Affected files:** [Phase 1 record](../../../investigations/site-identity-mismatch/archive/phase-1-summary.md), this plan, and the local Phase 0 dump.

**Dependencies:** `T1.1` and the retained Phase 0 dump.

**Tasks:**

- [x] `T2.1` **Change:** Record the reported database comparison and check the crosswalk against the retained dump without restoring it.
  - **Target:** The comparison record in `V-3`.
  - **Current → required:** The Phase 1 record names `sead_staging_validation` and reports zero differences, missing ledger keys, missing site rows, and collisions. The dump must be checked separately rather than represented as that historical database query.
  - **Implementation:** Compare all site-link keys and `id_2023` values with the dump, verify that links resolve to site rows, and check whether any target ID belongs to a different current site.
  - **Constraints:** Filter on both table names. Report aggregate results only. The dump is local and Git-ignored; it does not establish a current database state or prove the scratch database's exact contents at comparison time.
  - **Validation:** `V-3`.

**Completion evidence:** The historical record names its checked database and reports the required zero results; the separately identified dump comparison covers all 1,410 links.

### Area 3: Relocate the generated artifact

**Objective:** Keep the crosswalk with the proposal without leaving local references or the generator's default output at the old location.

**Affected files:** [Crosswalk](./data/site_id_map.tsv), [generator](../../../investigations/site-identity-mismatch/site_id_map.py), [entry point](../../../investigations/site-identity-mismatch/build-site-id-map), [proposal](./REALIGN_BUGS_SITE_IDS.md), the earlier Phase 1 records, and the three SQL comments listed under Deliverables.

**Dependencies:** `T1.1`; user authorization to move the artifact and update paths.

**Tasks:**

- [x] `T3.1` **Change:** Move the generated TSV to the proposal's `data` directory and update local paths.
  - **Target:** `docs/proposals/REALIGN_BUGS_SITE_IDS/data/site_id_map.tsv` and the directly affected files in Deliverables.
  - **Current → required:** The TSV was under the investigation; its bytes are unchanged at the new location. The generator's default output, documentation links, and SQL comments now name that location.
  - **Implementation:** Preserve the original hash; retain the historical generator hashes as historical, not current, values. Test the changed default using original inputs in an isolated temporary directory.
  - **Constraints:** Change SQL comments only; do not execute SQL or modify payloads. Do not write a regenerated map into the working tree during validation.
  - **Validation:** `V-2`, `V-4`, `V-5`.

**Completion evidence:** The relocated file matches its original hash, local paths resolve, and the generator produces the same file at its new default location with the original inputs.

### Area 4: Restore issue-level discoverability

**Objective:** Make the moved crosswalk accessible from the issue that tracks the realignment.

**Affected resources:** Issue [#460](https://github.com/humlab-sead/sead_change_control/issues/460) and the published crosswalk.

**Dependencies:** `T3.1`, publication of the moved artifact, and separate authorization for the issue edit.

**Tasks:**

- [x] `T4.1` **Change:** Update the issue's old crosswalk path and provide an accessible link to the published artifact as audit evidence.
  - **Target:** The progress section of issue #460.
  - **Current → required:** The issue names the removed investigation path. The new path exists locally but has not been published.
  - **Implementation:** After the user authorizes publication and the issue edit, publish the artifact through the agreed workflow, inspect the current issue, and replace the old reference with a link to the published crosswalk. Confirm the link resolves and preserves the rest of the issue.
  - **Constraints:** Do not commit, push, or edit the issue as part of this planning task without authorization. Stop and report conflicting evidence rather than inventing a replacement history.
  - **Validation:** `V-6`.

**Completion evidence:** The issue identifies an accessible published crosswalk and the issue update is recorded.

## Acceptance-Criteria Coverage

| Criterion | Task IDs | Validation IDs | Expected evidence |
| --- | --- | --- | --- |
| `PH1-AC-1` | `T1.1`, `T3.1` | `V-1`, `V-2`, `V-4` | All mapping rules, counts, source hashes, and the unchanged relocated artifact are verified. |
| `PH1-AC-2` | `T2.1` | `V-3` | The named scratch database comparison reports zero differences and collisions; the separately checked dump accounts for all 1,410 links. |

`T4.1` carries the issue-level audit-reference task from the earlier plan; it is required by this task plan's definition of done.

## Validation And Testing

Commands run from the `sead_change_control` repository root. None of these checks writes to a database.

| ID | Check and method | Expected result | Baseline |
| --- | --- | --- | --- |
| `V-1` | Read the TSV with Python `csv.DictReader(delimiter="\t")`. Check the six named columns, unique source keys, each row's provenance and mapping rule, and unique nonempty `new_id` values. | 1,415 keys: 1,297 `2019`, 113 `2023`, five `2019-only`; 1,410 distinct targets. Every shared `new_id` equals `id_2019`; every newer `new_id` equals `id_2023`; historical-only `new_id` values are empty. | **Pass:** checked on 2026-12-06. |
| `V-2` | Run the isolated regeneration below. It extracts the original inputs and generator from commit `799ad5c`, then tests both the original and the modified generator against those inputs. | Both runs pass all 39 checks and produce bytes identical to the relocated TSV; the modified generator's default output is under the proposal. | **Pass:** both variants checked on 2026-12-06. |
| `V-3` | Read the historical comparison in the Phase 1 record. Separately stream `data/sead_staging.sql.gz` with Python `gzip`, using the `COPY` column names for `public.tbl_sites` and `bugs_import.bugs_trace`. Select both site-link predicates, compare each key and `sead_reference_id` with the TSV's nonempty `id_2023`, check that every linked ID exists in `tbl_sites`, and check each `new_id` against occupied site IDs other than its own current ID. | The record names `sead_staging_validation` and reports zero for its five checks. The dump contains 3,462 sites and 1,410 distinct site links; missing keys in either direction, old-ID mismatches, orphan links, duplicate keys, and target collisions are all zero. | **Pass:** record reviewed and dump checked on 2026-12-06. The database comparison itself was not rerun. |
| `V-4` | Run `sha256sum docs/proposals/REALIGN_BUGS_SITE_IDS/data/site_id_map.tsv`, `ruff check docs/investigations/site-identity-mismatch/site_id_map.py`, `shellcheck -S style docs/investigations/site-identity-mismatch/build-site-id-map`, and `bash -n docs/investigations/site-identity-mismatch/build-site-id-map`. For the changed-input case, run the entry point with `--output` pointing to an absent file in a temporary directory. | The map hash matches `V-2`; lint and shell checks pass. The rewritten current payload is rejected and no output is written. | **Pass:** checked on 2026-12-06 using the change-control repository configuration. |
| `V-5` | Resolve the local links in this plan, the proposal, and the updated Phase 1 records; check the three SQL comments and the generator's default for the new path. | Active local references resolve to the moved TSV; old paths appear only in historical or pending-issue descriptions. | **Pass:** links and paths checked on 2026-12-06. |
| `V-6` | After publication and issue-edit authorization, use `gh issue view 460 -R humlab-sead/sead_change_control --json body` and open the new artifact link. | The issue references the published crosswalk; the link resolves and the remaining issue text is preserved. | **Pass:** checked on 2026-12-06. The user authorized the issue edit. The file at commit `84a07d4` has SHA-256 `8a6430e0…f312b`; the issue's progress line now links to it; the link returns HTTP 200; a diff of the issue body before and after shows only that line changed. |

### Original input hashes

These are SHA-256 hashes of the files at `799ad5c6447e850f3d3786a89581cffc51fe566a`, not of the rewritten 2023 payloads:

| Input | SHA-256 |
| --- | --- |
| `bugs/archive/deploy/20191221_DML_SUBMISSION_BUGS_20190303_COMMIT/bugs_import_schema.sql.gz` | `5efd62818eb36d9900966aac3b94572753806d11cc988413f98133965f5f53f0` |
| `bugs/archive/deploy/20200313_DML_BUGS_IMPORT_TRACE_20200219.sql` | `fa2e594cdce56639f261c309bb66f52608c05027ee9022e6302909440291216a` |
| `bugs/deploy/20231211_DML_SUBMISSION_BUGS_20231219_COMMIT/bugs_import.sql.gz` | `998b9ba6c7c8f5212835e08af02fde3ad0244c4733c0eafab5a4e2a7035c89bc` |
| `bugs/deploy/20231211_DML_SUBMISSION_BUGS_20231219_COMMIT/public.sql.gz` | `59fedf9c3a70e7296b13bb8674abcb47a4a0a2e779fbe74b5e69e1dbc15da27d` |

### Isolated regeneration for `V-2`

```bash
python3 - <<'PY'
import hashlib
import shutil
import subprocess
import tempfile
from pathlib import Path

root = Path.cwd()
commit = "799ad5c6447e850f3d3786a89581cffc51fe566a"
script = "docs/investigations/site-identity-mismatch/site_id_map.py"
target = "docs/proposals/REALIGN_BUGS_SITE_IDS/data/site_id_map.tsv"
paths = [
    "projects.txt",
    "bugs/sqitch.plan",
    script,
    "bugs/archive/deploy/20191221_DML_SUBMISSION_BUGS_20190303_COMMIT/bugs_import_schema.sql.gz",
    "bugs/archive/deploy/20200313_DML_BUGS_IMPORT_TRACE_20200219.sql",
    "bugs/deploy/20231211_DML_SUBMISSION_BUGS_20231219_COMMIT/bugs_import.sql.gz",
    "bugs/deploy/20231211_DML_SUBMISSION_BUGS_20231219_COMMIT/public.sql.gz",
]
with tempfile.TemporaryDirectory(prefix="bugs-phase1-") as directory:
    temp = Path(directory)
    for path in paths:
        destination = temp / path
        destination.parent.mkdir(parents=True, exist_ok=True)
        with destination.open("wb") as output:
            subprocess.run(["git", "show", f"{commit}:{path}"], cwd=root, stdout=output, check=True)
        if path.startswith("bugs/") and path != "bugs/sqitch.plan":
            print(hashlib.sha256(destination.read_bytes()).hexdigest(), path, flush=True)
    original = temp / "original.tsv"
    subprocess.run(["python3", str(temp / script), "--output", str(original)], cwd=temp, check=True)
    shutil.copy2(root / script, temp / script)
    subprocess.run(["python3", str(temp / script)], cwd=temp, check=True)
    expected = (root / target).read_bytes()
    assert original.read_bytes() == expected == (temp / target).read_bytes()
    assert hashlib.sha256(expected).hexdigest() == "8a6430e0d6c849f4f0aa0eda16697dec28dbec1e6653c7f785770e242a6f312b"
    print("Both generated crosswalks match the retained artifact.")
PY
```

## Deliverables

| Deliverable | Target | Task IDs | Completion evidence |
| --- | --- | --- | --- |
| Retrospective task plan | `docs/proposals/REALIGN_BUGS_SITE_IDS/REALIGN_BUGS_SITE_IDS_PHASE_1_TASK_PLAN.md` (**NEW**) | `T1.1`, `T2.1`, `T4.1` | Criteria, source versions, results, and remaining issue task are recorded. |
| Relocated crosswalk | `docs/proposals/REALIGN_BUGS_SITE_IDS/data/site_id_map.tsv` (**NEW location**) | `T1.1`, `T3.1` | Original SHA-256 preserved and mapping checks pass. |
| Generator and records | `docs/investigations/site-identity-mismatch/site_id_map.py`, `build-site-id-map`, `archive/phase-1-summary.md`, `realignment-plan.md`; `docs/proposals/REALIGN_BUGS_SITE_IDS/REALIGN_BUGS_SITE_IDS.md` | `T3.1` | Default output and local links use the new path; historical source versions remain explicit. |
| SQL comment paths | `bugs/deploy/20231211_DML_SUBMISSION_BUGS_20231219_COMMIT.sql`, `bugs/deploy/20261030_DML_REALIGN_BUGS_SITE_IDS.sql`, `bugs/deploy/20261030_DML_REALIGN_BUGS_SITE_IDS/site_id_map.sql` | `T3.1` | Comments name the moved TSV; SQL behavior is unchanged by these edits. |
| Published audit reference | Issue #460 and the published TSV | `T4.1` | The issue links to the accessible artifact. |

## Progress Tracker

| Area | Status | Dependencies | Notes |
| --- | --- | --- | --- |
| 1 — Crosswalk and inputs | Done | Phase 0 mapping decision | `V-1` and `V-2` passed. |
| 2 — Comparison record | Done | Area 1; retained dump | Historical database results are reported separately from the independently checked dump. |
| 3 — Artifact relocation | Done | User authorization; Area 1 | Map and local paths changed; `V-2`, `V-4`, and `V-5` passed. |
| 4 — Issue reference | Done | Artifact publication and issue-edit authorization | Issue #460 links to the crosswalk at commit `84a07d4`; `V-6` passed. |

## Definition Of Done

- [x] Both phase acceptance criteria have validation evidence and retain their `P-AC-1` mappings.
- [x] Original input versions, crosswalk hash, and the limits of the historical database comparison are recorded.
- [x] All work areas and deliverables are complete, including the issue-level audit reference.
- [x] Required local link and path checks pass.
- [x] The modified generator's default and its refusal to use rewritten inputs have been checked.
- [x] Deviations and remaining follow-up are recorded, and no unresolved issue affects the artifact's availability. Follow-up: the branch has no pull request yet; the issue link is pinned to a commit so it stays valid until the file reaches `dev`.

## Risks And Open Questions

- The Git-ignored staging dump is available only in this checkout. Arrange appropriate access before another environment relies on `V-3`; do not commit the dump.
- The historical record does not include input hashes or the original scratch query output. The preserved inputs reproduce the crosswalk, and the dump comparison is a separate check; neither proves the exact bytes or database contents used by the earlier comparison.
- Resolved 2026-12-06: the issue now links to the crosswalk at commit `84a07d4`. A pull request into `dev` is still pending, and the link should be checked if the branch history is rewritten.
