# Phase 0 task plan: gates and baseline

## Phase Summary

**Goal:** Record the mapping decision, checked database baseline, and scope of the existing validation setup.

**Plan readiness:** Validated for the authorized read-only baseline checks. The user confirmed that the Phase 0.2 queries ran against staging `sead_staging` at `localhost:9023`, and approved using new current-state results for Phase 0 acceptance while retaining the unknown historical dump origin. The current scratch script uses one port for its source and copies, whereas the intended test setup uses `localhost:9023` as the source and `localhost:9033` as the target.

**Phase status:** Complete. The authorized current staging and test checks passed; the historical dump source port and unsupported historical comparisons remain documented limitations.

**Sources:** [Approved proposal](./REALIGN_BUGS_SITE_IDS.md), [Phase 0](./REALIGN_BUGS_SITE_IDS_PHASE_PLAN.md#phase-0-gates-and-baseline), and the [earlier Phase 0 record](../../../investigations/site-identity-mismatch/realignment-plan.md#phase-0--gates-and-baseline).

**Acceptance criteria:**

- [x] `PH0-AC-1` (from `P-AC-1`): The decision identifies 2019 IDs for shared keys, 2023 IDs for newer keys, and no target ID for 2019-only keys. Evidence: `T1.1`, `V-1`.
- [x] `PH0-AC-2` (from `P-AC-2`, `P-AC-5`): The evidence identifies the database checked, its relevant ID occupancy and site-link state, and the scope of any scratch copies; it does not claim that unchecked targets have the same state. Evidence: `T2.1`, `T2.2`, `T3.1`–`T3.4`, `T4.1`, `V-2`–`V-5`.

Read-only checks of the named staging, test, and existing scratch databases are authorized. No database writes, scratch restores, or deployments are authorized. Do not run `create-dbs` for this review: it drops and recreates its scratch databases.

## Repository Findings

**Repository basis:** `site-identity-mismatch-realignment`, commit `6a845f38db0ae175b37bdbda2104eaff9e3f84df`, inspected 2026-12-06. Existing uncommitted changes to the earlier plan and other realignment files were considered; the dump relocation, ignore rule, and scratch-script path update were uncommitted when inspected.

| Evidence | Finding | Planning implication |
| --- | --- | --- |
| [Issue #460](https://github.com/humlab-sead/sead_change_control/issues/460) and the approved proposal | The 1,297 shared keys use 2019 IDs; 113 newer keys retain 2023 IDs. The proposal leaves five 2019-only keys without target IDs. | The decision is documented; Phase 1 validates the complete mapping. |
| Earlier Phase 0.2 record and user confirmation on 2026-12-06 | Reports `2101–3402` empty, 113 sites in `5532–5644`, no rows in three supplementary child tables for `4235–5644`, and `4412` present but `2278` absent. The user identified the historical query target as staging `sead_staging` at `localhost:9023`. | Attribute the target to that confirmation and preserve the results as historical; do not infer another database's state. |
| Earlier Phase 0.4 record and [`create-dbs`](../../../investigations/site-identity-mismatch/create-dbs) | The recorded dump source is `sead_staging`; three scratch databases were created from it. The script compares a database signature after restoration and contains destructive database recreation commands. | Record the names and scope of those copies, not their current state. Do not rerun the script without separate authorization. |
| Local dump `data/sead_staging.sql.gz` | The Git-ignored archive passed gzip integrity and its pre- and post-move SHA-256 values match. Read-only inspection of its `COPY` data reproduced the site and ledger counts in `V-3`. | The archive supports the historical snapshot record, not a claim about a current database or the state of the confirmed Phase 0.2 query target. |
| Earlier Phase 0.4 record and `create-dbs::db_signature` | The record attributes function and view comparisons to the script, but the current script and the script at commit `2bfab6b` do not compare those counts. The signature labels `tbl_sites` links as `tsite_links` but filters only on `sead_table`. | Treat the function/view comparison as reported, not proven by this script. Use both table predicates when checking `TSite` links. |
| Current `create-dbs` and its local environment | The script uses the same host and `PGPORT` for the dump source and all scratch copies; the current local environment sets `PGPORT=9033`. The user identified `localhost:9023` as the intended staging source and `localhost:9033` as the intended test target. | The current script does not perform that cross-port copy. Its present configuration does not establish which port produced the historical dump. |
| Read-only schema inspection at `localhost:9023/sead_staging` and `localhost:9033/sead_staging`, and [Track B deploy draft](../../../../bugs/deploy/20261030_DML_REALIGN_BUGS_SITE_IDS.sql) | Neither checked database's `public.tbl_sites` has a `bugs_identifier` column, but the draft joins sites using that column. | The original `V-5` query was corrected to join by `site_id`. Track B needs a separate schema-compatible correction and validation before replay. |
| [`realignment-checks.sql`](../../../investigations/site-identity-mismatch/realignment-checks.sql) | Its comment says 133 rows in `5532–5644`; the Phase 0 record and dump inspection show 113. | Use the query result, not the stale comment, when recording the baseline. |

## Scope

**In scope:** Reconcile the existing decision and historical baseline, preserve the local staging dump under the proposal, check the explicitly named current databases read-only, and record what each result does and does not establish.

**Out of scope:** Re-running database setup, querying other targets, modifying database rows, changing the scratch script to perform a cross-port copy, validating the Phase 1 crosswalk, completing later-phase replays, and deploying or signing off a release.

## Work Breakdown

### Area 1: Record the mapping decision

**Objective:** Preserve the approved Phase 0 identity rules and their sources.

**Affected documents:** [Proposal](./REALIGN_BUGS_SITE_IDS.md), [issue #460](https://github.com/humlab-sead/sead_change_control/issues/460), and this task plan.

**Dependencies:** None.

**Tasks:**

- [x] `T1.1` **Change:** Record the 2019, 2023-only, and 2019-only mapping decisions in the Phase 0 evidence.
  - **Target:** This task plan, `PH0-AC-1`.
  - **Current → required:** The issue records the first two rules; the approved proposal also records that the five 2019-only keys have no target ID.
  - **Implementation:** Compare both records and retain the three rules without treating the issue alone as evidence for the third.
  - **Constraints:** Do not treat approval as permission for database writes or deployment.
  - **Validation:** `V-1`.

**Completion evidence:** The issue and approved proposal support all three rules.

### Area 2: Preserve the Phase 0 dump

**Objective:** Keep the existing dump in the proposal's data directory without exposing it through Git or breaking the scratch script's path.

**Affected files:** Local dump `data/sead_staging.sql.gz`, [`.gitignore`](../../../../.gitignore), and [`create-dbs`](../../../investigations/site-identity-mismatch/create-dbs).

**Dependencies:** The user's explicit authorization to move the dump and update the ignore rule and script path.

**Tasks:**

- [x] `T2.1` **Change:** Move the existing dump to `docs/proposals/REALIGN_BUGS_SITE_IDS/data/sead_staging.sql.gz` and protect the archive and temporary dump files from Git.
  - **Target:** The local dump and `.gitignore`.
  - **Current → required:** The archive was ignored in the investigation directory; it is now at the requested destination and remains ignored.
  - **Implementation:** Preserve its bytes and record the before/after checksum and gzip result.
  - **Constraints:** Do not commit the dump or credentials. The ignored archive is a local artifact, not a file available from a Git clone.
  - **Validation:** `V-2`.
- [x] `T2.2` **Change:** Point the existing scratch script at the relocated archive and its temporary dump path.
  - **Target:** `docs/investigations/site-identity-mismatch/create-dbs`, `dump_sql` and `dump_gzip`.
  - **Current → required:** Both paths now resolve under the proposal's data directory; the script otherwise retains its existing behavior.
  - **Implementation:** Check syntax, shell lint, and path resolution without executing the script.
  - **Constraints:** Do not run the script or alter any database.
  - **Validation:** `V-2`.

**Completion evidence:** Both checksums match, gzip and shell checks pass, and the relocated dump and temporary filenames are ignored.

### Area 3: Reconcile the historical database evidence

**Objective:** Identify the Phase 0.2 query target and distinguish verified snapshot contents from reported scratch-copy results.

**Affected documents and data:** This task plan, the earlier Phase 0 record, `create-dbs::db_signature`, and the relocated dump.

**Dependencies:** Areas 1 and 2.

**Tasks:**

- [x] `T3.1` **Change:** Record aggregate values independently inspected from the relocated dump.
  - **Target:** `V-3` and the baseline table below.
  - **Current → required:** The earlier record reports counts; the dump has now been checked independently without a database connection.
  - **Implementation:** Count site IDs, the three supplementary child-table ranges, and `TSite` → `tbl_sites` links using the `COPY` column names.
  - **Constraints:** Report aggregate counts only; do not expose dump rows or infer current database state.
  - **Validation:** `V-3`.
- [x] `T3.2` **Change:** Identify and record the actual database used for the earlier Phase 0.2 queries.
  - **Target:** The Phase 0.2 baseline record in this task plan.
  - **Current → required:** The old plan names only “the target database”; the `sead_staging` dump source is separately documented.
  - **Implementation:** Obtain the original query output or confirmation identifying the database, and record its source and limitations. If unavailable, keep `PH0-AC-2` open and request that evidence.
  - **Constraints:** A later read or a matching dump cannot by itself prove where the historical queries ran. Do not query another target and describe it as the historical one.
  - **Validation:** `V-4`.
- [x] `T3.3` **Change:** Reconcile the scratch-copy comparison with the evidence actually available.
  - **Target:** The scratch-copy baseline record in this task plan.
  - **Current → required:** Three scratch copies and matching counts are reported, but the script does not check functions/views or filter `tsite_links` by `bugs_table`.
  - **Implementation:** Record the three database names, source and schemas, the comparisons supported by the script, and separately sourced results or explicit limitations for functions, views, and `TSite`-specific links.
  - **Constraints:** Do not present reported results as newly run tests or make claims about the present contents of the scratch databases.
  - **Validation:** `V-4`.
- [x] `T3.4` **Change:** Record a current read-only baseline for staging and the named test databases.
  - **Target:** `localhost:9023/sead_staging`, `localhost:9033/sead_staging`, and the three named scratch databases on port `9033` if present; this plan's validation record.
  - **Current → required:** Historical dump provenance and staging's historical `TSite`-specific link result are incomplete; current target-specific counts and link integrity are required for acceptance.
  - **Implementation:** Inventory the named scratch databases and run the aggregate query in `V-5` on staging, test, and each present scratch database. Record target identity, occupancy, site-link counts and integrity separately; compare with the historical record without treating current results as proof of the dump's origin.
  - **Constraints:** Use the read-only `sead_ro` account and a read-only session; do not write, restore, run `create-dbs`, or query other databases. If a required target cannot be checked or staging's identity and occupancy assumptions conflict with the current results, stop and report rather than claiming success.
  - **Validation:** `V-5`.

**Completion evidence:** The original Phase 0.2 target is identified, historical scratch-copy claims are qualified, and the authorized current targets have separate read-only results.

### Area 4: Close the retrospective record

**Objective:** Accept Phase 0 only when its criteria and definition of done have evidence.

**Affected document:** This task plan.

**Dependencies:** Areas 1–3, including `T3.4`.

**Tasks:**

- [x] `T4.1` **Change:** Add the final evidence references and update the acceptance, progress, and definition-of-done checkboxes.
  - **Target:** This task plan's acceptance criteria, validation table, progress tracker, and definition of done.
  - **Current → required:** The decision, archive checks, and user-confirmed query target are recorded, but the scratch comparison provenance remains unresolved.
  - **Implementation:** Complete the checkboxes only after `T3.2`–`T3.4` and the required validation checks have evidence; otherwise retain the in-progress status and record the missing evidence.
  - **Constraints:** Stop and report any conflicting repository or historical evidence instead of inventing a replacement history or broadening the work.
  - **Validation:** `V-1`–`V-5`.

**Completion evidence:** Both phase criteria and every applicable definition-of-done item are supported by recorded evidence.

## Acceptance-Criteria Coverage

| Criterion | Task IDs | Validation IDs | Expected evidence |
| --- | --- | --- | --- |
| `PH0-AC-1` | `T1.1` | `V-1` | Issue and approved proposal establish all three mapping rules. |
| `PH0-AC-2` | `T2.1`, `T2.2`, `T3.1`, `T3.2`, `T3.3`, `T3.4`, `T4.1` | `V-2`, `V-3`, `V-4`, `V-5` | Named historical query target, separate current occupancy and link results, qualified dump provenance, and scratch-copy scope. |

## Validation And Testing

Run commands from the `sead_change_control` repository root. Only `V-5` connects to databases, using the explicitly authorized read-only targets.

| ID | Check and method | Expected result | Baseline |
| --- | --- | --- | --- |
| `V-1` | Read the approved proposal and run `gh issue view 460 -R humlab-sead/sead_change_control --json state,body`. Compare the three mapping rules. | Shared keys use 2019 IDs, newer keys retain 2023 IDs, and the proposal leaves 2019-only keys without target IDs. | **Pass:** rechecked on 2026-12-06. |
| `V-2` | Run `sha256sum docs/proposals/REALIGN_BUGS_SITE_IDS/data/sead_staging.sql.gz`, `gzip -t docs/proposals/REALIGN_BUGS_SITE_IDS/data/sead_staging.sql.gz`, `bash -n docs/investigations/site-identity-mismatch/create-dbs`, and `shellcheck -S style docs/investigations/site-identity-mismatch/create-dbs`. Use `git check-ignore -v` on the dump and its `.sql.tmp` / `.sql.tmp.gz` paths; resolve the script's dump path relative to its directory. | Digest `0019415c99c4cdbebf786f4192fe974c0a174218050986f236fbe356138480fb` matches the pre-move digest; gzip and shell checks pass, all dump paths are ignored, and the script path resolves to the relocated archive. | **Pass:** all checks reran on 2026-12-06; the script was not executed. |
| `V-3` | Read the dump with Python's `gzip` module without restoring it. Locate the `COPY` blocks for `public.tbl_sites`, `bugs_import.bugs_trace`, `bugs_import.bugs_errors`, and the three supplementary child tables. Use each block's column list to count the stated ID ranges and `bugs_table = 'TSite'` plus `sead_table = 'tbl_sites'` links and their matching site IDs. | The aggregate results match the table below. No row contents are printed. | **Pass:** rechecked the relocated archive on 2026-12-06. This validates the archive, not the state of the Phase 0.2 query target. |
| `V-4` | Compare the earlier Phase 0.2 and 0.4 records with the original query output or confirmation, and inspect `create-dbs::db_signature` in the current file and at `2bfab6b` using `git show 2bfab6b:docs/investigations/site-identity-mismatch/create-dbs`. Record which results are supported, reported, or unavailable. | The Phase 0.2 database is named from evidence; the copy names, source, schemas, and supported comparisons are recorded without extending them to other targets. | **Pass with limitations:** the user confirmed the historical target on 2026-12-06. The dump's source port and separate function/view and `TSite`-specific comparison evidence are unconfirmed and remain historical limitations. |
| `V-5` | Run the read-only inventory and aggregate query below against the named targets; compare staging results with the historic occupancy and link expectations, and report test and scratch results separately. | Required staging and test connections succeed; each present scratch target is checked; staging has the expected site-ID occupancy, 1,410 distinct `TSite` site links with no missing sites, and the expected Glanllynnau link. Missing scratch databases are explicitly reported, not treated as checked. | **Pass:** the complete corrected check passed on 2026-12-06 for staging and test; none of the named scratch databases was present. An initial staging authentication attempt and an initial query using a nonexistent column failed; the loopback credential and corrected query succeeded on rerun. |

### Current read-only database checks for `V-5`

Connect as `sead_ro` with existing PostgreSQL credentials; do not put credentials in the plan or command line. The command inventories only the three named scratch databases, then checks the two required databases and each scratch database present:

```bash
inventory=$(PGCONNECT_TIMEOUT=5 PGOPTIONS='-c default_transaction_read_only=on -c statement_timeout=60000' \
  psql -X -w -v ON_ERROR_STOP=1 -h 127.0.0.1 -p 9033 -U sead_ro -d sead_staging -At -P pager=off -c \
  "SELECT datname FROM pg_database WHERE datname IN ('sead_staging_validation', 'sead_staging_corrected_payload', 'sead_staging_ledger_snapshot_restore') ORDER BY datname;") || exit 1
printf 'Scratch databases present:\n%s\n' "$inventory"

check_target() {
  printf '\nChecking localhost:%s/%s\n' "$1" "$2"
  PGCONNECT_TIMEOUT=5 PGOPTIONS='-c default_transaction_read_only=on -c statement_timeout=60000' \
    psql -X -w -v ON_ERROR_STOP=1 -h 127.0.0.1 -p "$1" -U sead_ro -d "$2" -P pager=off <<'SQL'
WITH site_links AS (
    SELECT t.bugs_identifier, t.sead_reference_id, s.site_id
    FROM bugs_import.bugs_trace AS t
    LEFT JOIN public.tbl_sites AS s ON s.site_id = t.sead_reference_id
    WHERE t.bugs_table = 'TSite' AND t.sead_table = 'tbl_sites'
)
SELECT current_database() AS database,
       inet_server_port() AS port,
       (SELECT count(*) FROM public.tbl_sites) AS sites,
       (SELECT count(*) FROM public.tbl_sites WHERE site_id BETWEEN 2101 AND 3402) AS ids_2101_3402,
       (SELECT count(*) FROM public.tbl_sites WHERE site_id BETWEEN 5532 AND 5644) AS ids_5532_5644,
       (SELECT count(*) FROM public.tbl_sites WHERE site_id = 2278) AS site_2278,
       (SELECT count(*) FROM public.tbl_sites WHERE site_id = 4412) AS site_4412,
       (SELECT count(*) FROM public.tbl_site_natgridrefs WHERE site_id BETWEEN 4235 AND 5644) AS natgridrefs,
       (SELECT count(*) FROM public.tbl_site_images WHERE site_id BETWEEN 4235 AND 5644) AS images,
       (SELECT count(*) FROM public.tbl_site_preservation_status WHERE site_id BETWEEN 4235 AND 5644) AS preservation,
       (SELECT count(*) FROM site_links) AS links,
       (SELECT count(DISTINCT bugs_identifier) FROM site_links) AS distinct_keys,
       (SELECT count(*) FROM site_links WHERE site_id IS NULL) AS missing_sites,
       (SELECT count(*) FROM site_links WHERE bugs_identifier = 'SITE000234' AND site_id = 4412) AS glanllynnau_link;
SQL
}

failed=0
check_target 9023 sead_staging || failed=1
check_target 9033 sead_staging || failed=1
for db in sead_staging_validation sead_staging_corrected_payload sead_staging_ledger_snapshot_restore; do
  if printf '%s\n' "$inventory" | grep -Fxq "$db"; then
    check_target 9033 "$db" || failed=1
  else
    printf 'Not present: localhost:9033/%s\n' "$db"
  fi
done
exit "$failed"
```

For staging, expect `ids_2101_3402=0`, `ids_5532_5644=113`, `site_2278=0`, `site_4412=1`, all three supplementary counts `0`, `links=distinct_keys=1410`, `missing_sites=0`, and `glanllynnau_link=1`. If staging differs, a required connection fails, or a present scratch database cannot be queried, record the discrepancy and stop for review. A missing scratch database is recorded as unavailable. Current results cannot establish the historical dump source or prove that databases matched at the earlier time.

### Observed dump aggregates

| Check | Result |
| --- | ---: |
| `tbl_sites` / `bugs_trace` / `bugs_errors` rows | 3,462 / 703,750 / 1,238 |
| Site IDs in `2101–3402` / `5532–5644` | 0 / 113 |
| Site IDs `2278` / `4412` present | 0 / 1 |
| `TSite` → `tbl_sites` links / distinct source keys / links matching a site | 1,410 / 1,410 / 1,410 |
| Rows in each of `tbl_site_natgridrefs`, `tbl_site_images`, and `tbl_site_preservation_status` with site IDs in `4235–5644` | 0 |

### Current read-only results

| Target | Result |
| --- | --- |
| `localhost:9023/sead_staging` | On 2026-12-06: 3,462 sites; ID ranges `2101–3402` and `5532–5644` contain 0 and 113; IDs `2278` and `4412` occur 0 and 1 times; all three supplementary counts are 0; 1,410 site links have 1,410 distinct keys, no missing site, and the expected Glanllynnau link. `inet_server_port()` returned `5432`; the client connected through port `9023`. |
| `localhost:9033/sead_staging` | On 2026-12-06: 3,462 sites; ID ranges `2101–3402` and `5532–5644` contain 0 and 113; IDs `2278` and `4412` occur 0 and 1 times; all three supplementary counts are 0; 1,410 site links have 1,410 distinct keys, no missing site, and the expected Glanllynnau link. `inet_server_port()` returned `5432`; the client connected through port `9033`. |
| Three named scratch databases on `localhost:9033` | The read-only `pg_database` inventory returned none of their names; they were not queried. |

The earlier Phase 0.4 record names `sead_staging_validation`, `sead_staging_corrected_payload`, and `sead_staging_ledger_snapshot_restore` as scratch copies of `sead_staging`, using the `public`, `bugs_import`, and `sead_utility` schemas. It does not identify the source port. The user confirmed that the Phase 0.2 queries ran against staging at `localhost:9023`, and described `localhost:9033` as the test environment for future test deployment. The current script uses one port for both its source and scratch databases; its local environment currently sets port `9033`. Neither that setting nor matching counts proves which port produced the historical dump. Those copies are historical reported states; current checks are recorded separately.

The historical record reports that the copies matched their source. The current script and the script at `2bfab6b` compare table and foreign-key counts, extension names, site and ledger row counts, selected site-ID counts, and sequence values. Their site-link counts filter on `sead_table = 'tbl_sites'` only. They do not compare function or view counts or establish `TSite`-specific link counts; those reported historical comparisons remain unverified.

## Deliverables

| Deliverable | Target | Task IDs | Completion evidence |
| --- | --- | --- | --- |
| Retrospective task and baseline record | `docs/proposals/REALIGN_BUGS_SITE_IDS/REALIGN_BUGS_SITE_IDS_PHASE_0_TASK_PLAN.md` (**NEW**) | `T1.1`, `T3.1`–`T3.4`, `T4.1` | Decision, named targets, qualified historical and current results, and completed acceptance checks. |
| Relocated local dump | `docs/proposals/REALIGN_BUGS_SITE_IDS/data/sead_staging.sql.gz` | `T2.1` | Original checksum preserved; gzip passes; Git ignores it. |
| Dump protection and script path | `.gitignore`; `docs/investigations/site-identity-mismatch/create-dbs` | `T2.1`, `T2.2` | Destination and temporary files ignored; syntax and shell checks pass. |

## Progress Tracker

| Area | Status | Dependencies | Notes |
| --- | --- | --- | --- |
| 1 — Mapping decision | Done | None | `V-1` passed. |
| 2 — Dump relocation | Done | Explicit relocation authorization | `V-2` passed; the dump remains local and ignored. |
| 3 — Historical and current evidence | Done | Areas 1 and 2 | Historical results are qualified; the authorized staging and test checks passed, and absent scratch databases are recorded. |
| 4 — Retrospective acceptance | Done | Areas 1–3 | Both criteria and the definition of done have evidence; historical limitations and later-phase follow-up remain explicit. |

## Definition Of Done

- [x] The mapping decision has source and validation evidence.
- [x] The relocated dump retains its checksum, is readable, and is ignored by Git; the script path and shell checks pass.
- [x] The database used for Phase 0.2 is identified from a historical record or confirmation.
- [x] Every `PH0-AC-*` criterion has its required evidence and validation result.
- [x] The reported scratch-copy scope and any unsupported comparisons are accurately recorded.
- [x] The authorized current staging and test checks pass, and each named scratch database is checked or recorded as unavailable.
- [x] All work areas and deliverables are complete; deviations and follow-up work are recorded.
- [x] No unresolved question affects Phase 0 correctness or validation.

## Risks And Open Questions

- **Which port supplied the historical scratch dump?** The user confirmed the Phase 0.2 queries targeted `localhost:9023`, but the record names the dump source only as `sead_staging`. The user approved using the new current baseline for Phase 0 acceptance while retaining this historical limitation. Do not equate the dump with staging based only on matching counts.
- **Cross-port scratch setup:** The current scratch script uses a single port for source and copies, and its local environment currently specifies `9033`. It does not implement the intended `9023`-to-`9033` setup. Resolve this separately before any future setup; this Phase 0 review does not modify or run the script.
- **Track B schema:** Neither checked database's `public.tbl_sites` has a `bugs_identifier` column, although the draft correction joins on it. Correct and validate that separately before a Track B replay; Phase 0 does not change the draft.
- **Were functions and views compared separately?** The earlier record attributes those comparisons to `create-dbs`, but its signature does not perform them. Find independent evidence or explicitly retain them as unverified in the historical record.
- The dump is Git-ignored and local to this checkout. Arrange appropriate access to the retained snapshot before relying on it in another environment; do not commit it.
