# Phase 2 task plan: rewrite the payloads

## Phase Summary

**Goal:** Produce the Track A payloads from the crosswalk while preserving unrelated import data.

**Plan readiness:** Complete. The user accepted the verified SQL content and fixed gzip metadata as sufficient on 2026-12-06; the original gzip writer was not found and the committed bytes were not reproduced.

**Phase status:** Complete on 2026-12-06. Both phase criteria passed the read-only comparisons below. The byte-reproducibility requirement from the earlier Phase 2.3 checklist is closed by that acceptance, not by reproduction.

**Sources:** [Approved proposal](./REALIGN_BUGS_SITE_IDS.md), [Phase 2](./REALIGN_BUGS_SITE_IDS_PHASE_PLAN.md#phase-2-rewrite-the-payloads), [Phase 1 task plan](./REALIGN_BUGS_SITE_IDS_PHASE_1_TASK_PLAN.md), and the [earlier Phase 2 checklist](../../../investigations/site-identity-mismatch/realignment-plan.md#phase-2--rewrite-the-payloads).

**Acceptance criteria:**

- [x] `PH2-AC-1` (from `P-AC-2`): The site and dependent-table IDs in both payloads follow the crosswalk; site-link changes do not alter location references or unrelated ledger rows. Evidence: `T1.1`, `T2.1`, `V-2`, `V-3`.
- [x] `PH2-AC-2` (from `P-AC-2`): The site, site-location, site-reference, site-other-record, and sample-group row counts remain 1,410, 2,820, 2,165, 2,583, and 1,585 respectively; row order and values other than the intended ID tokens are unchanged. Evidence: `T1.1`, `T2.1`, `V-2`, `V-3`.

The approved released-history exception does not authorize another payload rewrite, database writes, or deployment. Phase 3 covers database replay; Phase 4 records the exception with the finalized deliverables.

## Repository Findings

**Repository basis:** `site-identity-mismatch-realignment`, commit `6a845f38db0ae175b37bdbda2104eaff9e3f84df`, inspected 2026-12-06. Existing uncommitted work, including the relocated crosswalk and wrapper notes, was considered.

| Evidence | Finding | Planning implication |
| --- | --- | --- |
| Commit `305b46884865694d890dc993b7eb5757c3e96283` and [earlier plan](../../../investigations/site-identity-mismatch/realignment-plan.md#phase-2--rewrite-the-payloads) | The commit contains the two rewritten payloads and recorded tasks 2.1–2.5 as complete. The historical investigation checklist has unchecked entries and is stale. | Use the commit as progress evidence and the comparisons below for acceptance, rather than copying the stale checkboxes. |
| [Crosswalk](./data/site_id_map.tsv) and commit `799ad5c6447e850f3d3786a89581cffc51fe566a` | The relocated crosswalk is the Phase 1 mapping. The pre-rewrite 2023 payloads remain available at `799ad5c`; the Phase 1 plan records their provenance. | Compare the committed original inputs with the current candidate; do not generate a map from the rewritten inputs. Crosswalk publication and its issue reference remain open in Phase 1. |
| `V-2` and `V-3` | Every public site-ID value follows the map in its original row position. Across both decompressed payloads, only the specified site-ID tokens differ; all 1,297 changed ledger rows are distinct mapped `TSite` → `tbl_sites` links. | The comparisons cover both phase criteria without claiming a database replay. |
| Current payloads and `V-4` | Both gzip files pass integrity checks and have `mtime=0` with the original embedded filenames. Attempts to reproduce their bytes with three Python gzip compression levels did not match. | Fixed metadata is verified; the historical byte-reproducibility claim is not. |
| [2023 change-request wrapper](../../../../bugs/deploy/20231211_DML_SUBMISSION_BUGS_20231219_COMMIT.sql) and the four companion files | The `.dcomp` and `.xls` files are unchanged since the original inputs. The wrapper currently describes them as historical output, but that note is uncommitted. | Preserve the companions; carry the wrapper note into the later deliverable review. |

No separate Phase 2 data or output artifact remains in the investigation directory. The crosswalk was already moved to this proposal's `data` directory. The two rewritten gzip files are active Sqitch payloads under `bugs/deploy/`; moving them would break their wrapper and is not part of this artifact move.

## Scope

**In scope:** Record the committed rewrite, compare it with the original payloads and crosswalk, verify the historical gzip requirement, and preserve the comparison record for Phase 3.

**Out of scope:** Rewriting the payloads again, modifying database rows, replaying or deploying a change request, finalizing Tracks B and C, and publishing the released-history exception.

## Work Breakdown

### Area 1: Verify the public payload

**Objective:** Verify each site and dependent-table ID against the crosswalk in the original row order.

**Affected files:** `bugs/deploy/20231211_DML_SUBMISSION_BUGS_20231219_COMMIT/public.sql.gz`, the [crosswalk](./data/site_id_map.tsv), and the existing [parser](../../../investigations/site-identity-mismatch/site_id_map.py).

**Dependencies:** The Phase 1 crosswalk and the original payload at `799ad5c`.

**Tasks:**

- [x] `T1.1` **Change:** Compare the original and rewritten public payloads.
  - **Target:** `public.sql.gz` and the results in `V-2` and `V-3`.
  - **Current → required:** The rewrite is committed; both versions must have the specified counts and each rewritten `site_id` must equal the crosswalk target for its original value.
  - **Implementation:** Compare all rows in `tbl_sites`, `tbl_site_locations`, `tbl_site_references`, `tbl_site_other_records`, and `tbl_sample_groups` in order. Check that the decompressed text differs only at the permitted ID field.
  - **Constraints:** Preserve null values, all non-ID text and formatting, and rows outside these tables.
  - **Validation:** `V-1`, `V-2`, `V-3`.

**Completion evidence:** The five row counts match in both versions, every ID follows the crosswalk, and no other decompressed public-payload text changed.

### Area 2: Verify the ledger payload

**Objective:** Confirm that only approved site links changed and that location and unrelated ledger references remain intact.

**Affected files:** `bugs/deploy/20231211_DML_SUBMISSION_BUGS_20231219_COMMIT/bugs_import.sql.gz` and the [crosswalk](./data/site_id_map.tsv).

**Dependencies:** The Phase 1 crosswalk and the original payload at `799ad5c`.

**Tasks:**

- [x] `T2.1` **Change:** Compare the original and rewritten ledger payloads.
  - **Target:** `bugs_import.sql.gz` and the comparison in `V-3`.
  - **Current → required:** The committed rewrite must alter only `sead_reference_id` for the mapped rows where both `bugs_table = 'TSite'` and `sead_table = 'tbl_sites'`.
  - **Implementation:** Compare the complete decompressed texts. For each changed row, verify its source key, original and target IDs, both table names, and all remaining text. Require all 1,297 shared keys exactly once.
  - **Constraints:** Keep the 113 newer links, location references, unrelated ledger rows, trace IDs, row order, and quoted values unchanged.
  - **Validation:** `V-1`, `V-3`.

**Completion evidence:** Exactly 1,297 distinct site-link rows differ, each only by its mapped ID; every other decompressed ledger line is unchanged.

### Area 3: Resolve gzip reproducibility

**Objective:** Establish whether the committed gzip bytes can be reproduced under the historical Phase 2.3 requirement.

**Affected files:** The two committed gzip payloads and this task plan.

**Dependencies:** `T1.1` and `T2.1`.

**Tasks:**

- [x] `T3.1` **Change:** Record a reproducible compression method or an explicit decision about the missing historical writer. **Result:** Explicit decision recorded on 2026-12-06; see `V-4`.
  - **Target:** The Phase 2.3 evidence and `V-4` in this task plan.
  - **Current → required:** Integrity, fixed timestamps, and original embedded filenames pass; recompression attempts with Python gzip levels 1, 6, and 9 produced different bytes. This does not establish that the original writer was nondeterministic.
  - **Implementation:** Locate the original writer and its runtime/settings, or obtain a decision on whether the verified SQL content and fixed gzip metadata suffice. If the writer is available, reproduce each committed gzip in a temporary directory and compare its SHA-256 with `V-1`.
  - **Constraints:** Do not replace either committed payload or change the approved mapping as a workaround. Stop and report conflicting evidence or a proposed change in acceptance before proceeding.
  - **Validation:** `V-4`.

**Completion evidence:** The original gzip bytes are reproduced with a recorded method, or an explicit decision accepts the remaining limitation.

### Area 4: Retain the comparison record

**Objective:** Make the verified inputs and results available for the Phase 3 handoff.

**Affected files:** This task plan, the [Phase 1 task plan](./REALIGN_BUGS_SITE_IDS_PHASE_1_TASK_PLAN.md), and the 2023 wrapper.

**Dependencies:** Areas 1–3.

**Tasks:**

- [x] `T4.1` **Change:** Complete the evidence, progress, and definition-of-done record after resolving `T3.1`. **Result:** Done on 2026-12-06.
  - **Target:** This plan's validation results and checklists.
  - **Current → required:** The data comparisons and hashes are recorded; byte reproducibility remains unresolved and the Phase 1 crosswalk's new path is not yet published.
  - **Implementation:** Record the `T3.1` result, confirm that the crosswalk and wrapper note are retained for review, and update the status only when the definition of done is met. Carry Phase 1's issue-reference follow-up forward without treating it as a new Phase 2 database task.
  - **Constraints:** Do not commit, push, edit the issue, or modify unrelated work without authorization.
  - **Validation:** `V-1`–`V-5`.

**Completion evidence:** The comparison record and its input hashes are retained, the gzip limitation is resolved, and all applicable definition-of-done checks have evidence.

## Acceptance-Criteria Coverage

| Criterion | Task IDs | Validation IDs | Expected evidence |
| --- | --- | --- | --- |
| `PH2-AC-1` | `T1.1`, `T2.1` | `V-1`, `V-2`, `V-3` | Every public ID and changed ledger link follows the map; location and unrelated ledger references are unchanged. |
| `PH2-AC-2` | `T1.1`, `T2.1` | `V-1`, `V-2`, `V-3` | Both versions have the specified counts and identical decompressed text apart from the intended ID tokens. |

`T3.1` also carries the deterministic-gzip requirement from the earlier Phase 2.3 checklist. It is required by this task plan's definition of done, but is not a new `PH2-AC-*` criterion.

## Validation And Testing

Run commands from the `sead_change_control` repository root. The methods below read files and use temporary files only; none connects to a database.

| ID | Check and method | Expected result | Baseline |
| --- | --- | --- | --- |
| `V-1` | Run `sha256sum` on the relocated crosswalk and both current payloads. Run `git show 799ad5c:<path> \| sha256sum` for each original payload. Compare with the table below. | All five hashes match the recorded inputs and candidates. | **Pass:** checked on 2026-12-06. |
| `V-2` | Run the public-row comparison below. It reads the original payload from Git into a temporary directory and uses the existing `public_site_ids` parser for both versions. | The five counts match in both versions; every rewritten ID, including every child-table ID, is the mapped original ID in the same row position. | **Pass:** checked on 2026-12-06. |
| `V-3` | Run the decompressed-text comparison below. It checks every line against the original and verifies each changed ID token against the crosswalk. | No lines are added or removed. Exactly 9,746 public rows and 1,297 distinct `TSite` → `tbl_sites` ledger rows change, only at the specified site-ID token. All other decompressed SQL text is identical. | **Pass:** checked on 2026-12-06. |
| `V-4` | Run `gzip -t` on both current payloads. Inspect their gzip headers for `mtime` and the embedded filename. Recompress each decompressed payload in a temporary directory with Python `gzip.GzipFile`, `mtime=0`, the original filename, and compression levels 1, 6, and 9; compare SHA-256 with `V-1`. | Integrity passes, `mtime=0`, filenames are `public.sql` and `bugs_import.sql`, and an identified reproduction method produces the committed bytes. | **Incomplete:** integrity and headers pass; all three attempted compression levels produced different bytes on 2026-12-06. The original writer and settings remain unknown. **Further evidence, 2026-12-06:** both headers have `xfl=2` and `os=255`, which is how Python's `gzip` module writes level-9 output (the originals have `os=3`). Level 9 on this machine's zlib 1.3.1 (Python 3.13.7 and 3.14.4) gives 7,086,569 and 18,469,332 bytes against the committed 7,087,497 and 18,773,186. Python 3.15.2 with zlib-ng 2.3.3 gives 7,087,491 and 18,773,179, which is 6 and 7 bytes short, and still not identical. Writing in one call or line by line makes no difference. The committed files were most likely written by Python's `gzip` module on a different zlib-ng version; this is not confirmed. **Decision, 2026-12-06:** the user accepted the verified SQL content (`V-2`, `V-3`) and fixed headers as sufficient, so byte reproduction is not required to close this plan. |
| `V-5` | Resolve this plan's relative links. Compare the four companion files against `799ad5c` using `git diff --stat 799ad5c HEAD -- bugs/deploy/20231211_DML_SUBMISSION_BUGS_20231219_COMMIT/`, and inspect the current 2023 wrapper note. | The links resolve; only the two gzip payloads differ in that directory; the note identifies the four companions as historical and not regenerated. | **Pass:** links, companions, and wrapper note checked on 2026-12-06. The wrapper note is uncommitted. |

### Input and candidate hashes

| File | Version | SHA-256 |
| --- | --- | --- |
| `data/site_id_map.tsv` | Current local crosswalk | `8a6430e0d6c849f4f0aa0eda16697dec28dbec1e6653c7f785770e242a6f312b` |
| `public.sql.gz` | Original at `799ad5c` | `59fedf9c3a70e7296b13bb8674abcb47a4a0a2e779fbe74b5e69e1dbc15da27d` |
| `bugs_import.sql.gz` | Original at `799ad5c` | `998b9ba6c7c8f5212835e08af02fde3ad0244c4733c0eafab5a4e2a7035c89bc` |
| `public.sql.gz` | Rewritten candidate | `df754e5bcd4a60002ec8a47f6d3a20e2bb849879f44a242bb09a659fd069ae18` |
| `bugs_import.sql.gz` | Rewritten candidate | `b59ce74f826c82ce79fa06baa993e7cb1738858ebc7ce6a02fc57299777c451d` |

The payload filenames in this table are under `bugs/deploy/20231211_DML_SUBMISSION_BUGS_20231219_COMMIT/`.

### Public-row comparison for `V-2`

```bash
python3 - <<'PY'
import csv
import runpy
import subprocess
import tempfile
from pathlib import Path

root = Path.cwd()
parser = runpy.run_path("docs/investigations/site-identity-mismatch/site_id_map.py")
path = "bugs/deploy/20231211_DML_SUBMISSION_BUGS_20231219_COMMIT/public.sql.gz"
with (root / "docs/proposals/REALIGN_BUGS_SITE_IDS/data/site_id_map.tsv").open(newline="", encoding="utf-8") as file:
    rows = list(csv.DictReader(file, delimiter="\t"))
mapping = {int(row["id_2023"]): int(row["new_id"]) for row in rows if row["id_2023"]}
counts = {
    "tbl_sites": 1410,
    "tbl_site_locations": 2820,
    "tbl_site_references": 2165,
    "tbl_site_other_records": 2583,
    "tbl_sample_groups": 1585,
}
with tempfile.TemporaryDirectory(prefix="bugs-phase2-") as directory:
    original = Path(directory) / "public.sql.gz"
    with original.open("wb") as output:
        subprocess.run(["git", "show", "799ad5c:" + path], stdout=output, check=True)
    before = parser["public_site_ids"](original)
    after = parser["public_site_ids"](root / path)
    for table, count in counts.items():
        assert len(before[table]) == len(after[table]) == count, table
        mapped = [mapping[value] if value is not None else None for value in before[table]]
        assert mapped == after[table], table
print("Both public payloads have the expected counts and mapped IDs in row order.")
PY
```

### Decompressed-text comparison for `V-3`

The following check compares all lines, not just parsed site rows. Its token scanner stops if a changed line does not have the expected tuple structure; it does not normalize whitespace, quoting, or line endings.

```bash
python3 - <<'PY'
import csv
import gzip
import itertools
import re
import subprocess
from collections import Counter
from pathlib import Path

root = Path.cwd()
folder = "bugs/deploy/20231211_DML_SUBMISSION_BUGS_20231219_COMMIT/"
with (root / "docs/proposals/REALIGN_BUGS_SITE_IDS/data/site_id_map.tsv").open(newline="", encoding="utf-8") as file:
    rows = list(csv.DictReader(file, delimiter="\t"))
current = {row["bugs_identifier"]: row for row in rows if row["id_2023"]}
mapping = {row["id_2023"]: row["new_id"] for row in current.values()}
assert len(current) == len(mapping) == 1410
shared = {key for key, row in current.items() if row["id_2023"] != row["new_id"]}
assert len(shared) == 1297
header = re.compile(r"^INSERT\s+INTO\s+([A-Za-z_][A-Za-z0-9_.]*)\s*\(", re.I)
positions = {
    "public.tbl_sites": 0, "public.tbl_site_locations": 2, "public.tbl_site_references": 1,
    "public.tbl_site_other_records": 1, "public.tbl_sample_groups": 1, "bugs_import.bugs_trace": 5,
}

def spans(line, count):
    start = len(line) - len(line.lstrip())
    if start >= len(line) or line[start] != "(":
        raise ValueError("changed line does not start a tuple")
    field_start = start + 1
    in_string = escape = False
    result = []
    i = field_start
    while i < len(line):
        char = line[i]
        if in_string:
            if escape and char == "\\":
                i += 2
                continue
            if char == "'":
                if i + 1 < len(line) and line[i + 1] == "'":
                    i += 2
                    continue
                in_string = False
        elif char == "'":
            escape = line[field_start:i].strip().lower() == "e"
            in_string = True
        elif char in ",)":
            result.append((field_start, i))
            if len(result) == count:
                return result
            if char == ")":
                raise ValueError("tuple ended before required field")
            field_start = i + 1
        elif char == "(":
            raise ValueError("nested expression before required field")
        i += 1
    raise ValueError("required field spans multiple lines")

def value(line, span):
    return line[span[0]:span[1]].strip()

def unquote(text):
    if text[:2].lower() == "e'":
        text = text[1:]
    if len(text) < 2 or text[0] != "'" or text[-1] != "'":
        raise ValueError("expected a SQL string")
    return text[1:-1].replace("''", "'")

for name in ("public.sql.gz", "bugs_import.sql.gz"):
    path = folder + name
    process = subprocess.Popen(["git", "show", "799ad5c:" + path], stdout=subprocess.PIPE)
    assert process.stdout is not None
    counts = Counter()
    seen = set()
    equal = 0
    table = None
    with gzip.open(process.stdout, "rt", encoding="utf-8", newline="") as original, \
            gzip.open(root / path, "rt", encoding="utf-8", newline="") as candidate:
        for number, (before, after) in enumerate(itertools.zip_longest(original, candidate), 1):
            if before is None or after is None:
                raise SystemExit(f"{name}:{number}: different line counts")
            match = header.match(before)
            if match:
                table = match.group(1).lower()
            if before == after:
                equal += 1
                continue
            if table not in positions:
                raise SystemExit(f"{name}:{number}: changed outside permitted tables")
            position = positions[table]
            fields = spans(before, position + 1)
            old_id = value(before, fields[position])
            if not old_id.isdigit() or old_id not in mapping or mapping[old_id] == old_id:
                raise SystemExit(f"{name}:{number}: unexpected old site ID")
            start, end = fields[position]
            token = before[start:end].replace(old_id, mapping[old_id], 1)
            if before[:start] + token + before[end:] != after:
                raise SystemExit(f"{name}:{number}: changed bytes other than permitted site ID")
            if table == "bugs_import.bugs_trace":
                bugs_table, key, sead_table = (unquote(value(before, fields[i])) for i in (1, 3, 4))
                if bugs_table != "TSite" or sead_table != "tbl_sites" or key not in shared:
                    raise SystemExit(f"{name}:{number}: changed a non-site ledger link")
                if key in seen or current[key]["id_2023"] != old_id or current[key]["new_id"] != mapping[old_id]:
                    raise SystemExit(f"{name}:{number}: duplicate or mismatched ledger key")
                seen.add(key)
            counts[table] += 1
    if process.wait() != 0:
        raise SystemExit(f"git show failed for {name}")
    if name == "public.sql.gz":
        assert counts == {
            "public.tbl_sample_groups": 1460, "public.tbl_site_locations": 2594,
            "public.tbl_site_other_records": 2358, "public.tbl_site_references": 2037,
            "public.tbl_sites": 1297,
        }, counts
    else:
        assert counts == {"bugs_import.bugs_trace": 1297}, counts
        assert seen == shared
    print(f"{name}: {equal} identical lines; changed rows: {dict(counts)}")
print("Only the expected site-ID tokens differ in the decompressed payloads.")
PY
```

## Deliverables

| Deliverable | Target | Task IDs | Completion evidence |
| --- | --- | --- | --- |
| Retrospective comparison and task plan | `docs/proposals/REALIGN_BUGS_SITE_IDS/REALIGN_BUGS_SITE_IDS_PHASE_2_TASK_PLAN.md` (**NEW**) | `T1.1`, `T2.1`, `T3.1`, `T4.1` | Inputs, hashes, comparison results, and resolved gzip requirement are recorded. |
| Track A candidate | `bugs/deploy/20231211_DML_SUBMISSION_BUGS_20231219_COMMIT/public.sql.gz`, `bugs_import.sql.gz` | `T1.1`, `T2.1`, `T3.1` | Committed candidate matches the comparison and the resolved gzip requirement. |
| Mapping dependency | `docs/proposals/REALIGN_BUGS_SITE_IDS/data/site_id_map.tsv` | `T1.1`, `T2.1`, `T4.1` | The verified crosswalk remains available with the proposal. |
| Historical companion note | `bugs/deploy/20231211_DML_SUBMISSION_BUGS_20231219_COMMIT.sql` | `T4.1` | The current note remains available for Phase 4 review; it is presently uncommitted. |

## Progress Tracker

| Area | Status | Dependencies | Notes |
| --- | --- | --- | --- |
| 1 — Public payload | Done | Phase 1 crosswalk; original payload | `V-2` and `V-3` passed. |
| 2 — Ledger payload | Done | Phase 1 crosswalk; original payload | `V-3` passed. |
| 3 — Gzip reproducibility | Done | Areas 1 and 2 | Byte reproduction was not achieved. The user accepted the verified SQL content and fixed gzip metadata on 2026-12-06. |
| 4 — Comparison handoff | Done | Areas 1–3 | Hashes, comparisons, and link check recorded; commit references updated after the rebase. |

## Definition Of Done

- [x] Both phase acceptance criteria have implementation and validation evidence and retain their `P-AC-2` mappings.
- [x] Original and rewritten inputs, hashes, row counts, changed fields, and unchanged content are recorded.
- [x] The historical Phase 2.3 gzip reproducibility requirement is verified or its limitation is explicitly accepted. The limitation was accepted on 2026-12-06.
- [x] Required local link checks pass.
- [x] All work areas and deliverables are complete.
- [x] The crosswalk and historical companion note are retained for review. The crosswalk is published and linked from issue #460 (Phase 1). The wrapper note is still uncommitted.
- [x] Deviations and follow-up are documented, and no unresolved question affects Phase 2 validation. Deviation: gzip bytes were not reproduced. Follow-up: commit the wrapper note with the Phase 4 deliverables.

## Risks And Open Questions

- **Resolved 2026-12-06: commit hashes changed by the rebase.** `site-identity-mismatch-realignment` was rebased onto `dev`, which replaced the original commits `71a3092` (inputs), `b146dda` (rewritten payloads), and `4128e32` (approval) with `799ad5c`, `305b468`, and `6a845f3`. A `git diff` over the input payloads, generator, and rewritten payloads shows no difference between the old and new commits. This plan and the Phase 0, 1, 3, and 4 task plans now name the new hashes.
- **Resolved 2026-12-06: how were the committed gzip files produced?** The writer was not found. The user accepted the verified SQL content and fixed gzip headers as sufficient. Anyone who needs byte-identical output must rewrite the payloads, which this plan does not authorize.
- The wrapper note is uncommitted. The crosswalk is published and linked from the issue. Phase 4 handles final release documentation.
- The comparison is static and read-only. It does not prove a database replay, sequence state, staging state, or Track B/C behavior.
