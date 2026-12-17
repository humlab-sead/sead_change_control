# Fixed IDs For Tracked Tables: Phase 2 Task Plan — Fixed IDs In Inserts

## Phase Summary

- **Phase:** 2, Fixed IDs In Inserts, in the [phase plan](./FIXED_IDS_FOR_TRACKED_TABLES_PHASE_PLAN.md#phase-2-fixed-ids-in-inserts). Source proposal: [FIXED_IDS_FOR_TRACKED_TABLES.md](./FIXED_IDS_FOR_TRACKED_TABLES.md).
- **Goal:** make every insert into a tracked table write its ID, with the values from the baseline, while the ID defaults are still in place.
- **Readiness:** **Validated**. Decision `D-1` was made on 2026-12-14 (option A). The build in `T4.3` still needs approval of a scratch database (`T4.2`).
- **Constraints:**
  - Old changes are patched in place (documented exception in `AGENTS.md`).
  - Every tracked ID comes from the baseline build at `fbe28b5`.
  - No ID default is removed in this phase.
  - The user runs `bin/deploy-staging`. An agent never writes to `sead_staging` or production.
- **Dependencies:** the [Phase 1 baseline record](./data/PHASE_1_BASELINE.md), `data/tracked_tables_manifest.tsv`, `data/baseline_sha256.tsv`, `data/baseline_registry.tsv`, `scripts/export_tracked_tables.sh`; approval of a scratch database (`T4.2`).
- **Order:** do `T4.1` first. It must find the known inserts before any file is patched.

Acceptance criteria:

1. `PH2-AC-1` (from `P-AC-1`) A build from empty to `@2026.10` finishes with no errors.
2. `PH2-AC-2` (from `P-AC-2`) Its registry lists the same changes as the baseline.
3. `PH2-AC-3` (from `P-AC-4`) Its export of every manifest table equals the baseline.
4. `PH2-AC-4` (from `P-AC-5`) No deploy file inserts into a manifest table with an ID from `nextval` or from a computation such as `row_number()`, and none of the ten changes leaves the ID out.
5. `PH2-AC-5` (from `P-AC-7`) Calling `sead_utility.import_pending_results_chronologies` raises an error saying the function must be revised before use.

## Decision `D-1`: Results Chronology

`bugs:20220916_DDL_RESULTS_CHRONOLOGY` is in `bugs/sqitch.plan` before `@2026.10` and calls `sead_utility.import_pending_results_chronologies` when it deploys (line 135). The baseline log shows the change deployed. Without a change to it, `PH2-AC-1` and `PH2-AC-5` could not both hold. The classification record first listed this change as having no writes to tracked tables; it was corrected on 2026-12-14.

In the baseline database the call created:

| Table | Rows | IDs | ID source today | In manifest |
| --- | --- | --- | --- | --- |
| `tbl_datasets` | 1,387 (`simpledate_*`) | 90527 to 91913 | sequence | yes |
| `tbl_analysis_entity_ages` | 6,808 (every row in the table) | 2 to 6809 | sequence | yes |
| `tbl_analysis_entities` | 6,808 | 216611 to 223418 | sequence | no, but the ages reference these IDs |

This is a ninth change that leaves tracked IDs to a sequence, and it blocks Phase 3 as well: without a default on `dataset_id`, the call fails.

**Decided on 2026-12-14: option A.** `bugs:20220916_DDL_RESULTS_CHRONOLOGY` does the inserts itself, joined to two committed ID map files, and the function then raises an error, as proposed. `P-AC-7` and `PH2-AC-5` are unchanged. The values still come from the source CSV files; only the IDs are fixed.

Rejected:

- **B, load full rows from data files:** larger files, and the values would have to be taken as they were at deploy time, because later changes may update them.
- **C, keep the function and give it a map table:** `P-AC-7` would need rewording, and the function would stay in use.

The proposal, the phase plan, the `AGENTS.md` exception and issue [#486](https://github.com/humlab-sead/sead_change_control/issues/486) name this change.

## Repository Findings

**Repository basis:** branch `dev` at `96ede5d` on 2026-12-14. The only uncommitted changes are to `AGENTS.md` and this proposal folder, and record `D-1`. Only files under `docs/` changed since the baseline commit `fbe28b5`. There is no `graphify-out/graph.json` in this repository, so files were read and searched directly. Database facts come from read-only queries on the baseline database `sead_staging_fixed_ids_baseline` (`default_transaction_read_only = on`), under the Phase 1 read approval, which names the deploy user. The role `sead_ro` cannot read the schema `bugs_import`, `tbl_property_types` or `tbl_property_type_groups`.

| Evidence | Finding | Planning implication |
| --- | --- | --- |
| Search of `*/deploy/**/*.{sql,sql.gz,sh,py,psql}` for inserts into manifest tables | 16 insert statements in 9 files leave out the ID column: the eight files in #486 except measured values, plus the utility function. `20240924_DML_MEASURED_VALUES_LOOKUPS` computes IDs with `row_number()`. The 156 `.sql.gz` files have none. SQL built with `execute` was not fully searched. | The patch list is complete with the chronology change (`D-1`) added. Keep the search as a script (`T4.1`). |
| `bugs/deploy/20190503_DML_METHOD_ADD_BUGS_METHODS.sql` | The `new_methods` list has `method_id` literals that are **not** the IDs in the baseline; for example it gives 159 to `Cal`, which has 156. The insert leaves the column out, so the literals are unused. | Replace the literals. Do not just add `method_id` to the insert. |
| `archaeobotany/deploy/20200315_DML_ECOCODE_ADD_SYSTEM_4.sql` | The first column of the definition list is a local number that differs from the database ID; for example local 184 (`6a`) is 159 in the baseline. The group numbers 4 to 12 equal the baseline group IDs. | Replace the definition numbers; reuse the group numbers. |
| `sead_model/deploy/20260830_DML_SUBMISSION_MODEL_MIGRATE.sql` | The function that inserts `tbl_submission_tasks` is `fn_migrate_submission`. It never runs in a build from empty: the change inserts the data providers and then calls `fn_migrate_submissions()`, whose guard stops when providers exist. The baseline has 0 submissions and 0 tasks. | There are no baseline task IDs. Write the source row's `dataset_submission_id` as the task ID (the lines are already there, commented out). The build cannot test this insert. |
| `bugs/deploy/20241111_DDL_RESULTS_CHRONOLOGY.sql` | Also calls the function, but is not in `bugs/sqitch.plan`. | Not patched. It would fail if added to the plan; record this. |
| `utility/sqitch.plan`, `bugs/sqitch.plan`, baseline log | The function's change deploys under `@2022.12`; the call deploys later. | A disabled function is in place before any later caller. |
| Function body in `utility/deploy/20241112_DDL_RESULTS_CHRONOLOGY_IMPORT_UDF.sql` | It creates one `simpledate_` dataset for every count sheet in the staging rows, including sheets with no accepted rows, then one analysis entity and one age per accepted row. The 6,808 accepted rows have 6,808 distinct `physical_sample_id` values. | Option A needs one map per count sheet and one per physical sample. |
| Same function, insert of the ages | The insert has an `exception when others` handler that records the error in the staging row and continues. | Do not copy the handler: it would hide a missing or duplicate fixed ID. |
| Same function, lines 139 and 251 | It calls `sync_sequences('public')` before and after the inserts. `tbl_dataset_submissions` and `tbl_dataset_contacts` are not tracked and take IDs from their sequences. | Keep both calls. |
| `bugs/deploy/20220916_DDL_RESULTS_CHRONOLOGY.sql`, sample name corrections | They run before `sample_name` is filled, so they match no rows. The function fills it from `identifier` afterwards. | Keep this order. Correcting it could match more samples and change the baseline. |
| `bin/deploy-staging`, `git pull &> /dev/null` before the deploy | The script runs under `set -e`. On a branch with no upstream the pull fails and the script stops with no message. Otherwise it can bring in new commits. | Push the branch with an upstream, and record `HEAD` before and after the build (`T4.3`). |
| `data/tracked_tables_manifest.tsv` | `tbl_analysis_entities`, `tbl_dataset_submissions`, `tbl_dataset_contacts` and `tbl_ecocodes` are not in it, but the patched chronology and ecocode changes write to them. | The export compare cannot find an error in these rows. Compare them separately (`V-8`). |
| `data/baseline_registry.tsv` | It holds `script_hash`, which changes for every patched file. | Compare only `project`, `change` and `change_id`. |

## Scope

**In scope:** the ten changes in #486: nine in Areas 1 and 2, and the results chronology change (`D-1`); the utility function; a search script; one build, export and compare; the Phase 2 record.

**Out of scope:** removing ID defaults (Phase 3); the release note and #486 comment (Phase 4); UUID columns; tables that are not tracked, except where their IDs are referenced by tracked rows; the submission migration guard; changes after their project's last tag.

## Work Breakdown

Rule for every mapping: join or list the ID so that a missing entry gives a `NULL` ID and the insert fails. Use a `left join`, never an inner join, which would silently drop rows. Keep the `sync_sequence` and `sync_sequences` calls.

### Area 1: Bugs Lookup Changes

**Objective:** the four Bugs lookup changes write their IDs.

**Affected code:** four files in `bugs/deploy/`.

**Dependencies:** none.

**Tasks:**

* [ ] `T1.1` **Change:** fixed method IDs.
  * **Target:** `bugs/deploy/20190503_DML_METHOD_ADD_BUGS_METHODS.sql`, `new_methods` and the `insert into tbl_methods`.
  * **Current → required:** literal IDs unused and wrong → baseline IDs, listed in the insert.
  * **Implementation:** replace the first value of each row, keep the row order, add `method_id` to the insert and select lists. `Cal` 156, `CalAMS` 157, `GeolPer` 158, `Interp 14C` 159, `ESR` 160, `He-U` 161, `Cl36` 162, `U-Trend` 163, `Be10` 164, `K-Ar` 165, `Orb-Tuning` 166, `Pa231/U235` 167, `Pb210` 168, `Th230/U234` 169, `Fis-Track` 170.
  * **Validation:** `V-1`, `V-5`.
* [ ] `T1.2` **Change:** fixed species association type IDs.
  * **Target:** `bugs/deploy/20190503_DML_TAXA_ADD_SPECIES_ASSOC_TYPES.sql`, `new_species_association_types`.
  * **Implementation:** add `association_type_id` to the values list and to the insert. 96 `dung in burrows parasitised by`, 97 `found breeding in same log as`, 98 `found in same log as`, 99 `inquiline with?`, 100 `in same habitat as?`, 101 `in same habitat, but not in burials, as`, 102 `in same log as`, 103 `in same ponds as`, 104 `in same pools as`, 105 `in same streams as`, 106 `in same upland habitat as`, 107 `in same upland pools as`, 108 `in same wood as`, 109 `in similar woodland pools as`, 110 `is endoparasite of pupae of`, 111 `is found with`, 112 `is kleptoparasitic in burrows of`, 113 `is kleptoparasitic in nests of`, 114 `is kleptoparasitic on`, 115 `is kleptoparasitised by`, 116 `is loosely associated with`, 117 `is predated in nests by`, 118 `on burnt ground with`, 119 `predated on by`, 120 `pupae parasitized by?`.
  * **Constraints:** keep the `left join` filter and `order by`.
  * **Validation:** `V-1`, `V-5`.
* [ ] `T1.3` **Change:** fixed dating lab IDs.
  * **Target:** `bugs/deploy/20190503_DML_DATINGLAB_ADD_UNKNOWN_LAB.sql`, `new_dating_labs`.
  * **Implementation:** add `dating_lab_id` to the values list and insert: `VERA` 912, `UBA` 913, `SWAN` 914, `LUS` 915, `Unknown` 916, `SacA` 917, `SUERC` 918.
  * **Validation:** `V-1`, `V-5`.
* [ ] `T1.4` **Change:** fixed IDs for the chronology lookups.
  * **Target:** `bugs/deploy/20220916_DDL_RESULTS_CHRONOLOGY_LOOKUPS.sql`, four inserts.
  * **Implementation:** add the ID column and value to each: `project_stage_id` 7, `project_type_id` 9, `method_id` 174, `project_id` 506. Leave the `on conflict ... do update` clauses as they are; they do not set the ID.
  * **Validation:** `V-1`, `V-5`.

**Completion evidence:** the search script reports none of these four files.

### Area 2: aDNA, Archaeobotany And SEAD Model Changes

**Objective:** the five changes in #486 from these projects write their IDs.

**Affected code:** one file in `adna/deploy/`, one in `archaeobotany/deploy/`, three in `sead_model/deploy/`.

**Dependencies:** none.

**Tasks:**

* [ ] `T2.1` **Change:** fixed IDs for the aDNA accession link.
  * **Target:** `adna/deploy/20260201_DML_ADNA_ACCESSION_LINK.sql`.
  * **Implementation:** write `sample_group_description_type_id` 81 in the description type insert. In the description insert, `left join` a `values` list of `(sample_group_id, sample_group_description_id)`: (13952, 9406), (13953, 9407), (13954, 9408), (13955, 9409), (13956, 9410), and select the ID from it.
  * **Validation:** `V-1`, `V-5`.
* [ ] `T2.2` **Change:** fixed ecocode group and definition IDs.
  * **Target:** `archaeobotany/deploy/20200315_DML_ECOCODE_ADD_SYSTEM_4.sql`, the definition list and the two insert loops.
  * **Implementation:** insert `ecocode_group_id` from `v_group.local_ecocode_group_id`. Replace each definition's first value with its baseline ID below, and insert it as `ecocode_definition_id` from `v_definition.local_ecocode_definition_id`. Correct the header line that says the script has no hard-coded identities. By abbreviation: `6a` 159, `7a` 160, `4d` 161, `1b` 162, `5a` 163, `7b` 164, `9b` 165, `9c` 166, `1c` 167, `3c` 168, `8b` 169, `6` 170, `7e` 171, `6d` 172, `1e` 173, `2c` 174, `7d` 175, `4a` 176, `2b` 177, `2a` 178, `1d` 179, `7c` 180, `1a` 181, `1` 182, `3a` 183, `6c` 184, `8d` 185, `4b` 186, `5b` 187, `8c` 188, `9e` 189, `8a` 190, `6b` 191, `4c` 192, `1f` 193, `9d` 194, `3b` 195, `9a` 196, `1g` 197.
  * **Constraints:** `tbl_ecocodes` is not tracked and keeps its default; it must still receive the same definition ID per taxon list.
  * **Validation:** `V-1`, `V-5`, `V-8`.
* [ ] `T2.3` **Change:** fixed property type IDs.
  * **Target:** `sead_model/deploy/20260212_DDL_PROPERTY_VALUE_TABLES.sql`, two inserts.
  * **Implementation:** write `property_type_group_id` 1 and `property_type_id` 1.
  * **Validation:** `V-1`, `V-5`.
* [ ] `T2.4` **Change:** fixed submission task ID.
  * **Target:** `sead_model/deploy/20260830_DML_SUBMISSION_MODEL_MIGRATE.sql::fn_migrate_submission`, the `insert into tbl_submission_tasks`.
  * **Current → required:** `submission_task_id` from the default → copied from `source.dataset_submission_id`.
  * **Implementation:** uncomment `submission_task_id,` and `source.dataset_submission_id,`.
  * **Constraints:** do not change the guard in `fn_migrate_submissions()`. The copied ID comes from the sequence of `tbl_dataset_submissions`, which is not tracked. This is an exception to the proposal's rule; see Risks And Open Questions.
  * **Validation:** `V-1`, `V-3`.
* [ ] `T2.5` **Change:** fixed qualifier symbol IDs.
  * **Target:** `sead_model/deploy/20240924_DML_MEASURED_VALUES_LOOKUPS.sql`, the `tbl_value_qualifier_symbols` insert.
  * **Current → required:** `row_number() over (order by d."symbol")` → a literal `(qualifier_symbol_id, symbol)` list, `left join`ed on `symbol`; keep the join to `tbl_value_qualifiers` for `cardinal_qualifier_id`.
  * **Implementation:** 1 `<`, 2 `<=`, 3 `=`, 4 `>`, 5 `>=`, 6 `~`, 7 `~<=`, 8 `~>=`, 9 `±`, 10 `∼`, 11 `≃`, 12 `≈`, 13 `≈≤`, 14 `≐`, 15 `≠`, 16 `⪆`, 17 `at least`, 18 `at most`, 19 `≈ but ≠`, 20 `ca`, 21 `ca.`, 22 `close to`, 23 `efter`, 24 `equal to`, 25 `eventuellt`, 26 `före`, 27 `from`, 28 `from ca.`, 29 `högst`, 30 `less than`, 31 `lika med`, 32 `max`, 33 `mer än`, 34 `min`, 35 `mindre än`, 36 `minst`, 37 `more than`, 38 `nära`, 39 `not equal to`, 40 `plus/minus`, 41 `skiljt från`, 42 `to`, 43 `to ca.`.
  * **Constraints:** keep the file UTF-8; `~` (U+007E) and `∼` (U+223C) are different symbols.
  * **Validation:** `V-1`, `V-5`.

**Completion evidence:** the search script reports none of these five files.

### Area 3: Results Chronology

**Objective:** the chronology change writes fixed IDs without the function, and the function raises.

**Affected code:** `bugs/deploy/20220916_DDL_RESULTS_CHRONOLOGY.sql`, two `NEW` map files beside its CSV files, `utility/deploy/20241112_DDL_RESULTS_CHRONOLOGY_IMPORT_UDF.sql`.

**Dependencies:** the baseline database (rebuild it from `fbe28b5` if it has been dropped).

**Tasks:**

* [x] `T3.1` **Change:** write the two ID map files from the baseline database.
  * **Target:** `bugs/deploy/20220916_DDL_RESULTS_CHRONOLOGY/dataset_ids.csv` `NEW` and `entity_ids.csv` `NEW`.
  * **Implementation:** connect as the deploy user with `default_transaction_read_only = on`. Write the rows ordered by dataset ID and analysis entity ID. `dataset_ids.csv` (`count_sheet_code,dataset_id`, 1,387 rows): `tbl_datasets` where `dataset_name like 'simpledate\_%'`, code = name without the prefix. `entity_ids.csv` (`physical_sample_id,analysis_entity_id,analysis_entity_age_id`, 6,808 rows): `bugs_import.results_chronology_import` rows with `analysis_entity_id` set, joined to `tbl_analysis_entity_ages` on `analysis_entity_id`.
  * **Validation:** `V-2`.
* [ ] `T3.2` **Change:** move the import into the change with fixed IDs.
  * **Target:** `bugs/deploy/20220916_DDL_RESULTS_CHRONOLOGY.sql`, the `do $$` block that calls the function.
  * **Implementation:** before the block, load the two map files into temporary tables with `\copy`, with paths relative to `bugs/` like the existing loads. Replace the call with the function's steps for this change request, in the same order (lines 85 to 251 of the utility file before `T3.3`): split `identifier`; find sample group and physical sample; mark rejected rows, including `Invalid age range`; call `sead_utility.sync_sequences('public')`; then insert datasets, dataset submissions, dataset contacts, analysis entities and ages, with count sheets in `count_sheet_code` order. Take `dataset_id`, `analysis_entity_id` and `analysis_entity_age_id` from them with `left join`. Keep the `update` statements that record `analysis_entity_id` and `dataset_id` in the staging table. End with `sead_utility.sync_sequences('public')`, as the function does.
  * **Constraints:** same values as the function writes. Keep the source CSV loads and corrections above the block unchanged and before the `identifier` split. Create a dataset for every count sheet, including those with no accepted rows. Insert dataset submissions in count sheet order, type 8 before type 3 for each dataset, and contacts in count sheet order, so that their sequence IDs stay the same. Leave out the `exception when others` handler, so that a missing or duplicate ID stops the deploy. The branch that updates an analysis entity already in the dataset is not needed: the datasets are new, and each accepted row has its own physical sample.
  * **Validation:** `V-3`, `V-4`, `V-5`, `V-8`.
* [ ] `T3.3` **Change:** disable the function.
  * **Target:** `utility/deploy/20241112_DDL_RESULTS_CHRONOLOGY_IMPORT_UDF.sql`.
  * **Current → required:** the import body → `raise exception 'sead_utility.import_pending_results_chronologies is no longer valid and must be revised before it is used';`. Keep the signature, the staging table creation and the header, and add a header note with the date and #486.
  * **Validation:** `V-1`, `V-6`.

**Completion evidence:** the map files have 1,387 and 6,808 rows, and no deploy file in a plan calls the function.

### Area 4: Checks, Build And Record

**Objective:** show that the patched build matches the baseline with the defaults still in place.

**Affected code:** `scripts/find_unfixed_inserts.py` `NEW`, `data/PHASE_2_VALIDATION.md` `NEW`.

**Dependencies:** `T4.1` none, and it is done before Areas 1 to 3; `T4.3` needs Areas 1 to 3 committed.

**Tasks:**

* [x] `T4.1` **Change:** write the search script.
  * **Target:** `docs/proposals/FIXED_IDS_FOR_TRACKED_TABLES/scripts/find_unfixed_inserts.py` `NEW`.
  * **Implementation:** argument `--manifest FILE`; scan `*/deploy/**/*.{sql,sql.gz,sh,py,psql}` from the repository root, ignoring SQL comments. Report (a) `insert into` or `copy` on a manifest table whose column list lacks the primary key column; no column list means a full-row copy and passes; (b) `nextval`, `row_number(` or `max(<name>_id)` lines in any file that inserts into a manifest table. Exit 1 if anything is reported. Read files only. Run it on the unpatched files first: it must report the 16 inserts in 9 files and the `row_number()` in `20240924_DML_MEASURED_VALUES_LOOKUPS`. Save that output for the record.
  * **Validation:** `V-1`.
* [x] `T4.2` **Change:** get approval for the scratch database.
  * **Target:** approvals table in `data/PHASE_2_VALIDATION.md` `NEW`.
  * **Implementation:** ask for `sead_staging_fixed_ids_phase2` on port 9033, the same server as the baseline, with `SELECT`s and `\copy ... to` as the deploy user, in read-only transactions (`default_transaction_read_only = on`). Ask for the same reads on `sead_staging_fixed_ids_baseline`, for `T3.1` and `V-8`. Stop if not approved.
  * **Validation:** `V-7`.
* [ ] `T4.3` **Change:** build, export, compare and record.
  * **Target:** the approved database; `data/PHASE_2_VALIDATION.md` `NEW`.
  * **Implementation:** commit all edits first on a branch, so the build runs from a clean worktree. Push the branch with an upstream, because `bin/deploy-staging` runs `git pull`. Record `HEAD` before and after the build; if they differ, the build does not count. The user runs, from the repository root:

    ```bash
    ./bin/deploy-staging --create-database --source-type empty --target-db-name sead_staging_fixed_ids_phase2 \
      --deploy-to-tag @2026.10 --on-conflict drop --port 9033 --ignore-git-tags --verbose
    ```

    Then run `scripts/export_tracked_tables.sh sead_staging_fixed_ids_phase2 data/tracked_tables_manifest.tsv <new folder outside the repository>` with paths from the proposal folder, and `V-4` to `V-6` and `V-8`. Record commit, approvals, command, results and any deviation.
  * **Constraints:** no `--sync-sequences`. A difference in any compare stops the phase until it is explained and fixed. To see which rows differ, export the baseline database too and `diff` the two CSV files.
  * **Validation:** `V-3` to `V-8`.

**Completion evidence:** the committed record shows every check passing on one commit.

## Acceptance-Criteria Coverage

| Criterion | Task IDs | Validation IDs | Expected evidence |
| --- | --- | --- | --- |
| `PH2-AC-1` | `T1.1`–`T1.4`, `T2.1`–`T2.5`, `T3.2`, `T3.3`, `T4.2`, `T4.3` | `V-3` | Build log with no errors |
| `PH2-AC-2` | `T4.3` | `V-4` | Same `project`, `change`, `change_id` rows as the baseline |
| `PH2-AC-3` | `T1.1`–`T1.4`, `T2.1`–`T2.3`, `T2.5`, `T3.1`, `T3.2`, `T4.3` | `V-2`, `V-5`, `V-8` | `sha256.tsv` equal to `baseline_sha256.tsv`; no difference in the related tables |
| `PH2-AC-4` | `T1.1`–`T1.4`, `T2.1`–`T2.5`, `T3.2`, `T3.3`, `T4.1` | `V-1` | Search script finds the known inserts before the edits and exits 0 after them |
| `PH2-AC-5` | `T3.3`, `T4.3` | `V-6` | Recorded error text |

## Validation And Testing

| ID | Check and target | Command or method | Covers | Expected result | Baseline |
| --- | --- | --- | --- | --- | --- |
| `V-1` | Search of deploy files | `python3 scripts/find_unfixed_inserts.py --manifest data/tracked_tables_manifest.tsv` | `PH2-AC-4` | Exit 0, no findings | Fail, as expected: an equivalent search during planning found 16 statements without an ID in 9 files and one `row_number()` |
| `V-2` | Map files | Row counts; no duplicate `count_sheet_code`, `physical_sample_id` or ID | `PH2-AC-3` | 1,387 and 6,808 rows, no duplicates | Not run: files not created |
| `V-3` | Build from empty | `T4.3` command; search the log for `ERROR`, `FATAL`, `FAILED` | `PH2-AC-1` | Exit 0, no matches | Not run |
| `V-4` | Registry | `diff <(cut -f1-3 data/baseline_registry.tsv) <(cut -f1-3 <out>/registry.tsv)`; then list rows whose `script_hash` differs | `PH2-AC-2` | No difference in the first; exactly the 11 patched changes in the second: nine from Areas 1 and 2, the chronology change and the utility function | Not run |
| `V-5` | Tracked tables | `diff data/baseline_sha256.tsv <out>/sha256.tsv` | `PH2-AC-3` | No difference, 75 tables | Not run |
| `V-6` | Disabled function | `psql` on the scratch database, read-only transaction: `select sead_utility.import_pending_results_chronologies('test')` | `PH2-AC-5` | Error saying the function must be revised | Not run |
| `V-7` | Record review | Read `data/PHASE_2_VALIDATION.md` | `PH2-AC-1` | Approvals dated before the build; every check recorded | Not run |
| `V-8` | Rows written to tables outside the manifest | Commands below the table | `PH2-AC-3`, and rows outside the manifest that `T2.2` and `T3.2` write | No difference in any of the four tables | Export tested on the baseline database; compare not run |

Commands for `V-8`, run as the deploy user with `PGHOST`, `PGPORT` and `PGUSER` set, and `<out>` as an existing folder outside the repository:

```bash
export PGOPTIONS='-c default_transaction_read_only=on'
for db in sead_staging_fixed_ids_baseline sead_staging_fixed_ids_phase2; do
  mkdir -p "<out>/$db"
  psql -X -q -v ON_ERROR_STOP=1 -d "$db" \
    -c "\copy (select analysis_entity_id, physical_sample_id, dataset_id from tbl_analysis_entities order by 1) to '<out>/$db/analysis_entities.csv' csv header" \
    -c "\copy (select dataset_submission_id, dataset_id, submission_type_id, contact_id, case when submission_type_id not in (5, 8) then date_submitted end as date_submitted, notes from tbl_dataset_submissions order by 1) to '<out>/$db/dataset_submissions.csv' csv header" \
    -c "\copy (select dataset_contact_id, contact_id, contact_type_id, dataset_id, event_date from tbl_dataset_contacts order by 1) to '<out>/$db/dataset_contacts.csv' csv header" \
    -c "\copy (select ecocode_id, ecocode_definition_id, taxon_id from tbl_ecocodes order by 1) to '<out>/$db/ecocodes.csv' csv header"
done
diff -r "<out>/sead_staging_fixed_ids_baseline" "<out>/sead_staging_fixed_ids_phase2"
```

`date_updated` is left out, and so is `date_submitted` for submission types 5 and 8, because some of those dates are set when the build runs.

No check runs `fn_migrate_submission`, so `T2.4` is verified only by review, `V-1` and the function being created in `V-3`.

## Deliverables

| Deliverable | Target | Task IDs | Completion evidence |
| --- | --- | --- | --- |
| Patched Bugs lookup changes | four files in `bugs/deploy/` | `T1.1`–`T1.4` | `V-1`, `V-5` |
| Patched changes | `adna/deploy/20260201_DML_ADNA_ACCESSION_LINK.sql`, `archaeobotany/deploy/20200315_DML_ECOCODE_ADD_SYSTEM_4.sql`, three files in `sead_model/deploy/` | `T2.1`–`T2.5` | `V-1`, `V-5` |
| Chronology change and map files | `bugs/deploy/20220916_DDL_RESULTS_CHRONOLOGY.sql`; `dataset_ids.csv` `NEW`, `entity_ids.csv` `NEW` | `T3.1`, `T3.2` | `V-2`, `V-5`, `V-8` |
| Disabled function | `utility/deploy/20241112_DDL_RESULTS_CHRONOLOGY_IMPORT_UDF.sql` | `T3.3` | `V-6` |
| Search script | `docs/proposals/FIXED_IDS_FOR_TRACKED_TABLES/scripts/find_unfixed_inserts.py` `NEW` | `T4.1` | `V-1` |
| Phase 2 record | `docs/proposals/FIXED_IDS_FOR_TRACKED_TABLES/data/PHASE_2_VALIDATION.md` `NEW` | `T4.2`, `T4.3` | `V-7` |

## Progress Tracker

| Area | Status | Dependencies | Notes |
| --- | --- | --- | --- |
| Area 1: Bugs lookups | In progress | None | `T1.1` to `T1.4` edited 2026-12-17. `V-1` passes; `V-5` waits for the build (`T4.3`), so the tasks stay unticked. |
| Area 2: aDNA, archaeobotany, SEAD model | In progress | None | `T2.1` to `T2.5` edited 2026-12-17. `V-1` passes; `V-5` (and `V-8` for `T2.2`, `V-3` for `T2.4`) waits for the build. |
| Area 3: Results chronology | In progress | Baseline database | `D-1` decided 2026-12-14: option A. `T3.1` done (`V-2` passes). `T3.2` and `T3.3` edited 2026-12-17; their `V-3`, `V-4`, `V-5`, `V-6` and `V-8` wait for the build. |
| Area 4: Checks and build | In progress | Areas 1 to 3, `T4.2` | `T4.1` done (`V-1` fails before the edits as expected, exit 0 after). `T4.2` approvals recorded 2026-12-17. `T4.3` not started: needs a commit on a pushed branch and the user's build. Record: [PHASE_2_VALIDATION.md](./data/PHASE_2_VALIDATION.md). |

## Definition Of Done

* [x] `D-1` is decided, and the proposal, phase plan and `AGENTS.md` exception name the chronology change.
* [x] Issue #486 names the chronology change.
* [ ] `PH2-AC-1` to `PH2-AC-5` have the evidence in the coverage table.
* [ ] `V-1` to `V-8` pass and their results are in the record.
* [ ] No ID default, plan file, `bin/` script or baseline file changed.
* [ ] No CSV export is committed.
* [ ] The phase plan progress for Phase 2 is updated.
* [ ] Deviations are recorded. (None so far; see the record.)

## Risks And Open Questions

- **The sample name corrections in the chronology change have no effect today** (see Repository Findings). This looks unintended, but fixing it could add tracked rows and change the baseline, so it needs its own issue.
- **The submission migration does nothing in a build from empty.** `fn_migrate_submissions()` stops because the change has just inserted the data providers, so no submissions or tasks are created and `tbl_datasets.submission_id` stays empty. This looks unintended, but fixing it is not part of this proposal. It needs its own issue; a fix would add tracked rows to `tbl_submissions` and `tbl_submission_tasks` and change the baseline.
- **Submission task IDs are copied from a sequence ID (`T2.4`).** The task ID is the source row's `dataset_submission_id`, and some of those IDs, such as the ones from `T3.2`, come from a sequence. This is an exception to the proposal's rule. It has no effect while the migration does nothing in a build from empty. The issue for the migration must also decide how these task IDs are fixed.
- **IDs written literally do not advance sequences.** A later insert that uses the default can then fail with a duplicate key in `V-3`. It can also pass: after a sequence sync it may get the right ID. A passing build therefore does not prove that no insert was missed; `V-1` and the build without defaults in Phase 3 check that.
- **The plan changes before the build.** Any change or plan edit on `dev` outside this phase makes the baseline stale; rebuild it first (phase plan cross-phase rule).
- If repository state differs from these findings during execution, stop and report it instead of changing the design.
