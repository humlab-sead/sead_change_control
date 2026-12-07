# Phase 6 task plan: prevent recurrence and resolve external references

## Phase Summary

**Goal:** Protect future Bugs imports, and decide and check what happens to links that use the vacated site IDs, before a production release.

**Plan readiness:** **Validated.**

**Decisions** (2026-12-07, Roger Mähler unless noted):

| ID | Decision |
| --- | --- |
| `D-1` | The pre-import guard is a script in `sead_change_control`, required by the import procedure. This was the planner's recommendation, adopted so that the phase can proceed. The importer does not enforce it. |
| `D-2` | Redirects are out of scope. The concern is links in published articles, which the realignment addresses by restoring the 2019 IDs; bookmarks and similar links to 2023 IDs are accepted as breaking. No separate check reserves the vacated IDs; the ongoing SIMS cutover is expected to reduce the reuse risk. |
| `D-3` | Open importer defects do not block this phase. They block the next full Bugs import: [sead_bugs_import#67](https://github.com/humlab-sead/sead_bugs_import/issues/67) must be fixed, or the importer replaced by an import that selects site links on `sead_table = 'tbl_sites'`. |

**Constraints and dependencies:**

- Phase 1 crosswalk, Phase 4 ledger snapshot, and Phase 5 results are available.
- Production is currently identical to staging (user statement, 2026-12-07; not checked by a query).
- A notice is not a redirect. Do not describe one as the other.
- Agents do not write to databases ([AGENTS.md](../../../AGENTS.md)). Each new database or host that an agent reads needs the user's approval.
- Nothing here authorizes a production deployment or a Bugs import.

**Sources:** [Approved proposal](./REALIGN_BUGS_SITE_IDS.md), [Phase 6](./REALIGN_BUGS_SITE_IDS_PHASE_PLAN.md#phase-6-prevent-recurrence-and-resolve-external-references), [Phase 5 validation](./data/PHASE_5_VALIDATION.md), [investigation findings](../../investigations/site-identity-mismatch/findings.md).

**Acceptance criteria:**

- [ ] `PH6-AC-1` (from `P-AC-4`): The guard accepts the approved ledger and rejects an empty ledger, a missing approved site link, or a conflicting approved site ID; the generation procedure requires the guard.
- [ ] `PH6-AC-2` (from `P-AC-6`): The impact on links and exports is assessed, a compatibility and ID-reuse policy is recorded, and its agreed checks pass before a production release.

## Repository Findings

**Repository basis:** `sead_change_control` `dev` at `b17f497`, planned 2026-12-07. Two uncommitted 2023 payload files were rezipped by deploy hooks and have unchanged content. `sead_bugs_import` (local clone) `dev` at `af82083`. `sead_browser_client` and `json_api_server` were inspected only through GitHub code search. No `graphify-out/` exists in `sead_change_control`.

| Evidence | Finding | Planning implication |
| --- | --- | --- |
| `sead_bugs_import` `src/main/java/se/sead/bugsimport/site/conversion/BugsSiteTableConverter.java::getOrCreate` | A site is created when no existing site is found through the ledger. | An empty or incomplete ledger produces duplicate sites with new IDs. This is the failure the guard must stop. |
| `.../site/helper/SiteFromTrace.java::getLatest` and its two subclasses | Despite its name, the lookup takes the **first** `TSite` ledger row by `change_date`, and does not filter on `sead_table`. `TSite` rows also point to `tbl_locations` and `tbl_site_locations`. | The guard must also require that the first row for each approved key is its `tbl_sites` row. |
| Read-only query on `sead_staging_phase5`, 2026-12-07 | For all 1,410 keys the first `TSite` row by `change_date` is the `tbl_sites` row, with no tie from another table. | The current ledger satisfies that extra rule. |
| `sead_bugs_import` `src/main/java/se/sead/ImportRunner.java::run`, `pom.xml` | The runner has no check before it starts the importers. The build targets Java 1.8 on Spring Boot 1.5; [issue #162](https://github.com/humlab-sead/sead_change_control/issues/162) says only JDK 8 is verified. | A guard inside the importer would be enforced, but needs a JDK 8 build and its own copy of the crosswalk (input to `D-1`). |
| [Issue #162](https://github.com/humlab-sead/sead_change_control/issues/162) (closed), step 3 | The import procedure lives in this issue. It warns about the restore and says no guard exists. | Add the guard step there and in `docs/OPERATIONS.md`, so the procedure does not depend on a closed issue alone. |
| `sead_change_control` `bin/`, `src/` | There is no test directory or Python test configuration. | Use only the Python standard library and `unittest`. |
| `sead_browser_client` `src/js/SeoManager.class.js`, `Result/ResultModule.class.js` | Site pages are `/site/<site_id>`, marked indexable; result rows build that URL from `site_id`. | Search engines and users can hold links that contain 2023 IDs. |
| `json_api_server` `src/SeadJsonApiServer.class.js`, `src/EndpointModules/Sitemap.class.js` | The API serves site data by integer `siteId`, and a `/sitemap-sites.xml`. | A redirect would belong in the browser client or this server, not in this repository. |
| [Phase 5 validation](./data/PHASE_5_VALIDATION.md) | Site UUIDs differ between rebuilds. | UUIDs cannot be used as stable site links. |
| Crosswalk and `sead_staging_phase5`, 2026-12-07 | 1,297 IDs are vacated, within 4235–5531. None is occupied; the site sequence is at 6486. | The sequence will not hand them out again. A submission with fixed IDs prepared from an older database could still use one. |
| Untagged changes in the Sqitch plans | None carries a site data file with a vacated ID. | No known pending change conflicts with reserving them. |
| [sead_bugs_import#67](https://github.com/humlab-sead/sead_bugs_import/issues/67) | The site lookup defect is filed. A second copy of the lookup is in `SiteOtherProxiesBugsTableConverter`. Not observed or reproduced. | Blocks the next full import (`D-3`), not this phase. |
| [Findings](../../investigations/site-identity-mismatch/findings.md) E8 | A commenter on #438 reports a 2025-08-28 export containing ID 4412. It has not been inspected. | At least one export may hold 2023 IDs. |

## Scope

**In scope:** The guard and its tests; the import procedure, including what blocks the next full import; a short impact assessment; the recorded policy and its notice.

**Out of scope:** Running a Bugs import; production deployment; renumbering anything; redirects; a check that reserves vacated IDs; fixing or replacing the importer; narrowing Track B's sequence synchronization.

## Work Breakdown

### Area 1: Add the pre-import guard

**Objective:** The import procedure stops a full import on a ledger that lacks the approved links.

**Dependencies:** None.

**Tasks:**

- [x] `T1.1` **Change:** Add the guard script.
  - **Target:** `bin/check_bugs_ledger.py` (**NEW**).
  - **Current → required:** No check → `python3 bin/check_bugs_ledger.py --dbname <db> [--host] [--port] [--username]` exits 0 only when the ledger is approved.
  - **Implementation:** Read `docs/proposals/REALIGN_BUGS_SITE_IDS/data/site_id_map.tsv` and take the rows with a `new_id`; fail unless there are 1,410. Read all `bugs_table = 'TSite'` rows from `bugs_import.bugs_trace` through `psql` with `default_transaction_read_only=on`. Keep the comparison in a function that takes the approved mapping and the ledger rows, so tests need no database. Fail when: there are no `tbl_sites` rows; an approved key has no `tbl_sites` link; a `tbl_sites` link for an approved key has another ID; or the first row of an approved key by `change_date` is not (or is tied with a row that is not) its `tbl_sites` link. Print each failure type with a count and up to ten keys, and exit 1. Exit 2 when the database or file cannot be read.
  - **Constraints:** Standard library only. Read-only. Links for keys outside the crosswalk are allowed. The five 2019-only keys have no approved link and are not required.
  - **Validation:** `V-1`, `V-2`.
- [x] `T1.2` **Change:** Test the guard.
  - **Target:** `tests/test_check_bugs_ledger.py` (**NEW**).
  - **Current → required:** No tests → cases for: approved ledger (pass); approved ledger plus a new key (pass); empty ledger; one missing link; one conflicting ID; a second, conflicting link for the same key; an earlier location row; a tie with a location row; a TSV with the wrong row count.
  - **Implementation:** Load the script with `importlib`; build small approved mappings and rows in the test.
  - **Constraints:** Each failing case asserts the exit status and the failure type.
  - **Validation:** `V-1`.
- [ ] `T1.3` **Change:** Write down what must be true before the next full import.
  - **Target:** `docs/OPERATIONS.md` (new section on Bugs full imports) and issue #162 step 3.
  - **Current → required:** No stated blockers → before a full import starts, (1) `sead_bugs_import#67` is fixed or the importer replaced as `D-3` describes, and (2) the guard, run after the ledger restore, exits 0.
  - **Implementation:** State both blockers, the command, and what each exit status means. Link the section from the issue.
  - **Constraints:** Keep the `TRUNCATE` warning. State that the guard is a procedure step, not enforced by the importer. Editing the issue needs permission.
  - **Validation:** `V-3`.

**Completion evidence:** `V-1`–`V-3` pass.

### Area 2: Record the impact and the policy

**Objective:** The effect on links and exports, and the policy, are written down before a production release.

**Dependencies:** None.

**Tasks:**

- [x] `T2.1` **Change:** Write the impact assessment from what is already known.
  - **Target:** `docs/proposals/REALIGN_BUGS_SITE_IDS/data/PHASE_6_LINK_IMPACT.md` (**NEW**).
  - **Current → required:** No assessment → it covers published articles, browser URLs and sitemap, API consumers, downloads and exports, each marked checked, not checked, or accepted under `D-2`, with the database state and its source.
  - **Implementation:** Use the repository findings above and `D-2`. Record the production statement as the user's, not as a query result. Mark access logs and the 2025-08-28 export as not checked.
  - **Constraints:** No new database or host access is required.
  - **Validation:** `V-4`.
- [ ] `T2.2` **Change:** Publish the policy.
  - **Target:** `docs/RELEASE-NOTES.md` and issue #460.
  - **Current → required:** No notice → they state which IDs changed (link the crosswalk), that there are no redirects, and that links using 2023 IDs may stop working or later point to another site.
  - **Implementation:** Write the notice and link the assessment.
  - **Constraints:** Do not promise that vacated IDs stay unused.
  - **Validation:** `V-5`.

**Completion evidence:** `V-4` and `V-5` pass.

## Acceptance-Criteria Coverage

| Criterion | Task IDs | Validation IDs | Expected evidence |
| --- | --- | --- | --- |
| `PH6-AC-1` | `T1.1`, `T1.2`, `T1.3` | `V-1`, `V-2`, `V-3` | The guard passes the approved ledger, fails the bad ones, and the procedure requires it. |
| `PH6-AC-2` | `T2.1`, `T2.2` | `V-4`, `V-5` | Assessment, recorded policy, and a matching notice. |

## Validation And Testing

Commands run from the `sead_change_control` repository root.

| ID | Check and method | Covers | Expected result | Baseline |
| --- | --- | --- | --- | --- |
| `V-1` | `python3 -m unittest tests/test_check_bugs_ledger.py -v` | `PH6-AC-1` | All cases pass. | Not run: files do not exist. **2026-12-07: Pass**, 11 tests. |
| `V-2` | `python3 bin/check_bugs_ledger.py --host <host> --port 9033 --username <user> --dbname sead_staging_phase5`. An empty ledger is covered by `V-1`; do not empty a real one. | `PH6-AC-1` | Exit 0. | Not run: script does not exist. **2026-12-07: Pass**, exit 0 ("1410 approved site links"). |
| `V-3` | Review the `docs/OPERATIONS.md` section and issue #162: both blockers are stated, and the guard is between the restore and the importer. `git diff --check`. | `PH6-AC-1` | Both agree. | Not run: not written. **2026-12-07: Not passed**: `docs/OPERATIONS.md` is written and `git diff --check` passes; issue #162 is not edited (needs permission). |
| `V-4` | Review `PHASE_6_LINK_IMPACT.md`: every ID outlet has a status and unchecked items are marked. | `PH6-AC-2` | Complete. | Not run: not written. **2026-12-07: Pass** (review by the implementing agent). |
| `V-5` | Compare the release note, issue #460, `D-2`, and the assessment. | `PH6-AC-2` | The statements agree. | Not run: not written. **2026-12-07: Not passed**: the release note, `D-2`, and the assessment agree; nothing is posted on #460 (needs permission). |

## Deliverables

| Deliverable | Target | Task IDs | Completion evidence |
| --- | --- | --- | --- |
| Guard and tests | `bin/check_bugs_ledger.py` (**NEW**), `tests/test_check_bugs_ledger.py` (**NEW**) | `T1.1`, `T1.2` | `V-1`, `V-2` |
| Import procedure | `docs/OPERATIONS.md`, issue #162 | `T1.3` | `V-3` |
| Impact assessment | `docs/proposals/REALIGN_BUGS_SITE_IDS/data/PHASE_6_LINK_IMPACT.md` (**NEW**) | `T2.1` | `V-4` |
| Policy notice | `docs/RELEASE-NOTES.md`, issue #460 | `T2.2` | `V-5` |

## Progress Tracker

| Area | Status | Dependencies | Notes |
| --- | --- | --- | --- |
| 1 — Import guard | In progress | Permission to edit #162 | `T1.1`, `T1.2` done. `T1.3`: `docs/OPERATIONS.md` done, issue not edited. |
| 2 — Impact and policy | In progress | Permission to comment on #460 | `T2.1` done. `T2.2`: release note done, issue not updated. |

## Definition Of Done

- [ ] Both `PH6-AC-*` criteria have implementation and validation evidence.
- [ ] The guard and its tests pass, and the procedure requires the guard. (Guard and tests pass; #162 still to be updated.)
- [ ] The blockers for the next full import are written in the procedure.
- [x] The impact assessment says what was and was not checked.

## Implementation Notes (2026-12-07)

- The phase plan's Phase 6 readiness text still says decisions are required. They are recorded above as `D-1` and `D-2`; the phase plan was not edited.
- `PH6-AC-1` and `PH6-AC-2` stay unchecked until issues #162 and #460 are updated.
- The check treats a crosswalk with the wrong number of keys as "could not be performed" (exit 2).

## Risks And Open Questions

- **Production was not queried.** If a 2019 target ID is occupied there by another site, Track B rejects the database and the release needs a new decision.
- **The guard can be skipped**, because it is only a procedure step.
- **Replacement importer:** if `sead_bugs_import` is replaced, check whether the guard's row-order rule still applies.
- **Vacated IDs can be reused** by data with fixed IDs prepared from an older database. Accepted under `D-2`.
- **The guard checks the ledger only.** It does not make an import against the wrong database safe.
- If repository state conflicts with this plan, stop and report the evidence; do not invent a replacement design or broaden scope.
