# Tool For Getting SIMS Identities Into Change Requests: Task Plan

## Phase Summary

- **Type:** Direct single-phase task plan.
- **Goal:** the author of a change request, or a script, gets the IDs and UUIDs of all its tracked rows with one operation, in files that are committed with the change request.
- **Source:** [SIMS_MANUAL_ALLOCATION_TOOLS.md](SIMS_MANUAL_ALLOCATION_TOOLS.md), approved 2026-12-30. There is no phase plan.
- **Why one delivery is enough:** the package, its documentation and its caller are only useful together, and one rehearsal verifies all of them. Nothing is migrated, and the running service is not changed. The pull request in the Authority Service can be merged at any time, because a caller without a token hash is refused.
- **Readiness:** Validated. Area 4 also needs the user's approval of the scratch databases named there, before it starts.
- **Constraints:**
  - SIMS alone issues IDs. The tool only reads from SEAD. Deployments never call SIMS.
  - Never write to `sead_staging` or production. No allocation against the shared SIMS is part of this phase.
  - The repository is public. Do not commit tokens, token hashes, host addresses, ports or names of operators.
  - Use only the Python standard library and `psql`, as `bin/check_bugs_ledger.py` does.
- **If the repository does not match this plan, stop and report what differs.** Do not replace the design or add to the scope.

Acceptance criteria:

1. [x] `PH1-AC-1` (from `P-AC-1`) One call or one command gives the IDs and UUIDs of all requested rows, with the same result files from both.
2. [x] `PH1-AC-2` (from `P-AC-2`) Rows in the result files keep their values. A run without other rows needs no approval and contacts neither SIMS nor SEAD.
3. [x] `PH1-AC-3` (from `P-AC-3`) A row found in SEAD gets its values from there and the status `existing`, and is not sent to SIMS. With several matches or a failed lookup, nothing is sent.
4. [x] `PH1-AC-4` (from `P-AC-4`) Without approval, no ID is issued, the rows that need one are shown, and the run ends with an error.
5. [x] `PH1-AC-5` (from `P-AC-5`) Repeating an interrupted request gives the same IDs and UUIDs and completes the result files.
6. [x] `PH1-AC-6` (from `P-AC-6`) The run ends with an error that names the cause for an entity type outside the key list, an empty key value, a refused batch, and a row that only SIMS knows. Such a row is never written to a result file.
7. [x] `PH1-AC-7` (from `P-AC-7`) Change requests that use the results deploy while SIMS is stopped. Their verify scripts then confirm that every `insert` row is in the database with its ID and UUID, and the coverage check finds no differences.
8. [x] `PH1-AC-8` (from `P-AC-8`) A rehearsal cannot write to the repository, and the token appears in no argument, output or result file.

## Repository Findings

**Repository basis:** 2026-12-30. `sead_change_control` branch `dev` at `ec6b9ae9`, with uncommitted edits to the proposal and its index row, which this plan builds on. `sead_authority_service` branch `dev` at `133ee90`, clean. `sead_shape_shifter` branch `dev` at `3aa5cac0`, with uncommitted edits to unrelated proposals.

| Evidence | Finding | Planning implication |
| --- | --- | --- |
| Repository root, `bin/`, `src/`, `tests/` | There is no Python packaging. Tools are standalone scripts, and tests use `unittest`. | Put the package in `src/`, with a starter in `bin/`. Add no `pyproject.toml` or dependency. |
| `bin/check_bugs_ledger.py::read_ledger_rows` | Runs `psql -X -w --csv` with `default_transaction_read_only=on` in `PGOPTIONS`. | Use the same method for the lookup. |
| `sead_authority_service/scripts/sims_operator.py` | Uses `http.client` on `127.0.0.1` with a port, and `read_token` refuses a token file that others can read. | Copy the method, not the file. |
| `sead_authority_service/src/identity/service.py::resolve_batch` | A repeated run returns the first outcomes and the current state of the binding set. The run is compared by submission name and by the requests in order. `created_by` is not compared. | Sort the rows before sending. Use the change name as submission name; it may be used for several batches. |
| `sead_authority_service/src/identity/service.py::bind`, `::confirm_binding_set` | `matched` rows are part of the same binding set as `new` rows. Confirming twice is harmless. | One request and one confirmation cover a mixed batch. |
| `sead_authority_service/src/api/identity_router.py::resolve` | A refusal is HTTP 409 or 422 with the reason in `detail`. | Show `detail`. |
| `sead_authority_service/src/identity/models.py::ResolutionOutcome` | The ID is `aggregate_id` in the code, but `target_id` in the response. | Read `target_id`. |
| `sead_shape_shifter/src/business_keys.py` | Numbers become decimal text without an exponent. Text is kept as it is. The file needs pandas. | Write the format again in a few lines, with the strings under `V-1` as test values. |
| `sead_staging`, read-only | `tbl_units.unit_name` and `tbl_sample_types.type_name` have unique constraints. All 15 and 19 values are filled in. | These two types form the first key list. `unit` is needed by [#428](https://github.com/humlab-sead/sead_change_control/issues/428) and [#430](https://github.com/humlab-sead/sead_change_control/issues/430). |
| `sead_staging`, read-only | The lookup in `T1.2` was tried with `psql`: `metres` gives one row, and values with quotes, a backslash and `:name` cause no error. | Use this query form. |
| `sead_model/deploy/20261226_DML_SET_TRACKED_IDENTITIES.sql` | Loads its file with `\copy … from 'deploy/<change>/…'`, relative to the project folder. | Result files go in that folder. |
| `docs/OPERATIONS.md` | Two sections list release steps: "Standard Deployment Path" and "Monthly Release Flow". | Add the coverage check to both (`T2.2`). |
| `bin/mv-cr`, `bin/rm-cr`, `bin/rename-cr` | The first two move `deploy/<change>/`. `rename-cr` changes the path in the SQL but does not rename the folder. | Mention it in the documentation (`T2.1`). A missed rename is not silent: the deployment does not find the file. |

## Scope

**In scope:** the package, the command, the first key list, tests, documentation, the caller definition in the Authority Service, and a rehearsal.

**Out of scope:**

- Everything under Non-Goals in the proposal.
- Other entity types. Each one is added when a change request needs it, after the review described in the proposal.
- Changing the pending change requests for units, and correcting `bin/rename-cr`.
- Turning on the caller for the shared SIMS. See [After This Phase](#after-this-phase).

## Work Breakdown

### Area 1: Build the package and the command

**Objective:** `allocate` works against a test server and a replaced lookup.

**Affected code:** `src/sims_allocate/` `NEW`, `bin/sims-allocate` `NEW`, `tests/test_sims_allocate.py` `NEW`.

**Dependencies:** none.

**Tasks:**

* [x] `T1.1` **Change:** Add rows, the key list and source keys.
  * **Target:** `src/sims_allocate/keys.py` `NEW`, `src/sims_allocate/key_list.csv` `NEW`.
  * **Implementation:**
    - `Row(entity_type, **values)` holds the key values of one row.
    - The key list has one line per key column, in key order:

      ```text
      entity_type,column,value_type
      sample_type,type_name,string
      unit,unit_name,string
      ```

    - Load the file once into the dictionary `keys.KEY_LIST`, from entity type to its columns and value types in key order. `V-1` and `V-5` add a type to this dictionary.
    - `value_type` is `string` or `number`. It follows the type of the SEAD column, and is in the file so that a rerun does not need the database. Refuse any other value type.
    - The source key is `json.dumps([1, parts], separators=(",", ":"), ensure_ascii=False)`, where each part is `[column, value_type, text]`. Numbers become `format(Decimal(str(value)).normalize(), "f")`. Text is not changed.
    - Raise `AllocationError`, naming the entity type and column, for: a type outside the key list, a missing or blank key value, a column that is not a key column of the type, and text that is not a finite number in a `number` column.
  * **Validation:** `V-1`, group *keys*.
  * **Done 2026-12-30.** Two additions: a value that is not text is refused in a `string` column, and NaN counts as a missing value. Otherwise a missing value from pandas would become the key `nan`.
* [x] `T1.2` **Change:** Add the lookup in SEAD.
  * **Target:** `src/sims_allocate/sead.py` `NEW`.
  * **Implementation:**
    1. Take the connection from `PGHOST`, `PGPORT`, `PGUSER` and `PGDATABASE`, with the password from `~/.pgpass`. `PGDATABASE` defaults to `sead_staging`. Print the connection before the lookup.
    2. Read the table and UUID column of each type from `tbl_tracked_entity_types`, and the ID column from the primary key (`pg_index`, `pg_attribute`). Stop if a type is missing.
    3. For each type, send this query on standard input. Double every `'` in the JSON text and every `"` in a name. The type in the column list is `text` or `numeric`:

       ```sql
       select r.n, t."unit_id" as id, t."unit_uuid" as uuid
       from json_to_recordset('<rows as JSON>') as r(n int, "unit_name" text)
       join public."tbl_units" t on t."unit_name" = r."unit_name";
       ```

    4. Stop when a row has several matches, a match has no UUID, or `psql` fails. Name the row or show the error from `psql`.
  * **Constraints:** `psql -X -w -q --csv -v ON_ERROR_STOP=1 -f -` in a read-only session. Set `PGCLIENTENCODING=UTF8` and use UTF-8 for its input and output. With another encoding, a name such as `Jämtland` would not be found and would get a second ID. Outside a rehearsal, refuse a database that is not named `sead_staging`. Otherwise a connection left over from a rehearsal could supply rehearsal IDs as `existing`.
  * **Validation:** `V-1`, group *lookup*; `V-3`; `V-5`.
  * **Done 2026-12-30.** One addition: `PGSERVICE` and `PGHOSTADDR` are not passed to `psql`, because they can select another database than the one that is printed and checked.
* [x] `T1.3` **Change:** Add the SIMS requests.
  * **Target:** `src/sims_allocate/sims.py` `NEW`.
  * **Implementation:**
    1. Connect with `http.client` to `127.0.0.1`. The port comes from `SIMS_PORT` and the token from `~/.config/sead/sims-allocate-token`. A rehearsal uses `SIMS_REHEARSAL_PORT` and `~/.config/sead/sims-allocate-rehearsal-token`. Read these only when a request is needed.
    2. Sort the rows by entity type and source key. The run ID is `<project>:<change>:<hash>`, where the hash is the first 16 hexadecimal digits of the SHA-256 of the sorted list as JSON.
    3. Send `POST /identity/resolve` with `scope_name` `sead://admin`, the run ID, `submission_name` `<project>:<change>`, `created_by` (the login name) and one request per row: `{"entity_type": …, "primary_signal": {"identity_type": "business_key", "identity_value": <source key>}}`.
    4. Check that the outcomes have the same number and entity types as the request, and that each has a `target_id` and a `tracked_identity_uuid`. Then send `POST /identity/binding-sets/<uuid>/confirm`.
    5. Put the two requests in separate functions, `resolve` and `confirm`. `V-5` replaces `confirm` to stop a run between them.
    6. For any other status than 200, raise `AllocationError` with the status and `detail`. For a lost connection, also say that the same request can be repeated.
  * **Constraints:** Apply the same checks to the token file as `sims_operator.py::read_token`. Never include the token in a message. No proxies or redirects.
  * **Validation:** `V-1`, groups *requests* and *token*; `V-5`.
  * **Done 2026-12-30.** One addition: the message for HTTP 409 also says that an interrupted request must be repeated first.
* [x] `T1.4` **Change:** Add `allocate` and the result files.
  * **Target:** `src/sims_allocate/allocation.py` `NEW`, `src/sims_allocate/result_files.py` `NEW`, `src/sims_allocate/__init__.py` `NEW`, which exports `allocate`, `Row` and `AllocationError`.
  * **Implementation:**
    - Signature: `allocate(change, rows, *, approve=False, rehearsal=None)`. `change` is `<project>:<change>`. `rehearsal` is a folder that takes the place of the repository root. Resolve symbolic links, then refuse a folder inside the repository. Refuse a change without `<root>/<project>/deploy/<change>.sql`.
    - Follow the five steps in the proposal. Count a row that is requested twice as one.
    - The result gives `ids["unit", "pH"]`, with `id`, `uuid` and `status`. It treats key values as `T1.1` does, so `5` and `"5"` find the same row.
    - The file for a type is `<root>/<project>/deploy/<change>/sims_<entity_type>.csv`, in UTF-8 with `\n` line endings. Create the folder when the first file is written. Its columns are the key columns followed by `id`, `uuid`, `status` and `binding_set_uuid`. Add new rows at the end. Stop if the header of an existing file does not match the key list.
    - First write all changed files under temporary names in the same folder, then replace the old files with `os.replace`. A full disk or a missing permission then changes nothing.
    - For a row with outcome `matched`: write the `new` rows of the batch, then raise `AllocationError` with the row, its ID and its UUID. Name the three possible causes and remedies from the proposal. For an interrupted run, the remedy is to undo the uncommitted changes to the result files and repeat the original request.
  * **Validation:** `V-1`, groups *steps*, *interruption* and *rehearsal*; `V-5`.
  * **Done 2026-12-30.** One addition and one deviation:
    - The change folder is also resolved and refused when it is inside the repository. This covers a rehearsal folder whose project is a link into the repository.
    - The remedy for an interrupted run is in another order: first repeat the original request, and only if that fails, undo the uncommitted changes and repeat it. Undoing them first loses rows that the changed request has written. SIMS knows those rows, so a later request for them would also fail. `V-1` has a test for each case.
  * **Changed 2026-12-30 after the review of [#536](https://github.com/humlab-sead/sead_change_control/pull/536):** `allocate` now finishes one entity type before the next: one batch, its confirmation and one file. Before, one batch had the rows of all types. If a run stopped after the first of several files was replaced, repeating the request failed, and undoing the changes could lose earlier rows that were not committed. Now repeating the request is always enough, so the error message no longer says to undo changes. The review suggested refusing requests that need new IDs for several types. That would not meet `PH1-AC-1`.
* [x] `T1.5` **Change:** Add the command.
  * **Target:** `bin/sims-allocate` `NEW` (executable), `src/sims_allocate/cli.py` `NEW`.
  * **Implementation:**
    - `sims-allocate <project>:<change> <rows.csv> [--yes] [--rehearsal <folder>]`. The starter adds `src/` to the module path and calls `cli.main`.
    - `rows.csv` has a column `entity_type` and the key columns of all types in the file. A cell that does not belong to the type of the row is empty; `T1.1` refuses it otherwise.

      ```text
      entity_type,type_name,unit_name
      sample_type,Dating sample,
      unit,,pH
      ```

    - Print each row with its status, ID and UUID. Print errors on standard error. Exit with 0 when every row has its values, 1 for an `AllocationError`, and 2 for wrong arguments.
  * **Constraints:** No rule may exist only in the command.
  * **Validation:** `V-1`, group *command*; `V-3`.
  * **Done 2026-12-30.** A rows file that cannot be opened counts as a wrong argument (exit code 2).

**Completion evidence:** `V-1`, `V-2` and `V-3` pass.

### Area 2: Document the tool and the release check

**Objective:** an author can use the tool from the documentation, and a release includes the coverage check.

**Affected files:** listed in the tasks.

**Dependencies:** Area 1.

**Tasks:**

* [x] `T2.1` **Change:** Describe how a change request gets and uses its values.
  * **Target:** `docs/CHANGE-LIFECYCLE.md`, section "Tracked Tables".
  * **Current → required:** The section says that both values must be supplied, but not how to get them. Add the command, the Python call (`PYTHONPATH=src`), the meaning of `insert` and `existing`, and this way of loading a file:

    ```sql
    create temporary table sims_unit (unit_name text, id int, uuid uuid, status text, binding_set_uuid uuid) on commit drop;
    \copy sims_unit from 'deploy/<change>/sims_unit.csv' with (format csv, header match)
    ```

    Both lines go inside the transaction of the deploy script. Also say: commit the files with the change; never edit a file, or delete one after it is committed; rename the folder too when `bin/rename-cr` is used; check pending changes from other sources for the same row; and how to add an entity type to the key list.
  * **Validation:** `V-5` uses the documented SQL and call. `V-6`.
  * **Done 2026-12-30.** `V-5` used the documented SQL and Python call.
  * **Added 2026-12-30 after the review:** the verify script must check that every `insert` row is in the database with its ID and UUID, with an example. A note before the first command says that the shared SIMS does not accept the tool yet.
* [x] `T2.2` **Change:** Make the coverage check a step in the release procedure.
  * **Target:** `docs/OPERATIONS.md`: a step in "Standard Deployment Path", a step in "Monthly Release Flow", and a new section "Check the tracked identities" under "Common Operator Tasks".
  * **Current → required:** The check is not mentioned. Add a step after the deployment to staging in both lists, linked to the new section. The new section has the command, the exit codes (0 no differences, 1 differences, 2 could not run) and a link to "Backfill and Coverage Check" in the Authority Service's `docs/SIMS/OPERATIONS.md`. Say that `sims_only` lines are normal for IDs that are not deployed yet, and that a release does not continue after exit code 1 or 2.
  * **Constraints:** Use placeholders for all connection values.
  * **Validation:** `V-5` runs the documented command. `V-6`.
  * **Done 2026-12-30.** `V-5` ran the documented command. It exits with 2 when the identity database cannot be reached.
  * **Added 2026-12-30 after the review:** the release procedure runs the verify scripts of changes with result files before the coverage check. `bin/deploy-staging` deploys with `--no-verify`, and the coverage check does not fail for a row that was never inserted.
* [x] `T2.3` **Change:** Describe the settings and list the command.
  * **Target:** `docs/ACCESS.md` (token files, port variables, tunnel, link to Caller Access) and `bin/README.md` (a row under "Data import and checks").
  * **Validation:** `V-6`.

**Completion evidence:** `V-6` passes, and the documented commands were used in `V-5`.

### Area 3: Define the caller in the Authority Service

**Objective:** the service has a caller for the tool with exactly two grants. This is a separate pull request in `sead_authority_service`.

**Affected files:** listed in the tasks.

**Dependencies:** none.

**Tasks:**

* [x] `T3.1` **Change:** Add the caller `sims-allocate-1`, numbered like the operator callers so that a second person can get their own.
  * **Target:** `config/config.yml` (`api_access.callers`), `deployment/container/.env.example`, `docs/OPERATIONS.md` ("Approved paths" and "Caller Access"), and `tests/api/test_caller_auth.py`.
  * **Implementation:**
    - Grants: `sims.resolve` and `sims.binding_sets.confirm`.
    - Hash variables: `API_TOKEN_SHA256_SIMS_ALLOCATE_1` and `API_TOKEN_SHA256_SIMS_ALLOCATE_1_NEXT`, both empty in `.env.example`.
    - In `docs/OPERATIONS.md`, add a column to the table of grants, list the tool with its SSH tunnel under "Approved paths", and name its token file under "Issue a token".
    - Update the expected matrix in `test_grants_follow_the_approved_matrix` and the caller count in `test_example_variables_are_listed_and_leave_every_caller_disabled`. Add a test like `test_operator_can_use_its_three_reads_only` for the two routes.
  * **Validation:** `V-4`.
* [x] `T3.2` **Change:** Keep the operator script.
  * **Target:** the docstring of `scripts/sims_operator.py`; `docs/proposals/SECURITY_HARDENING/SECURITY_HARDENING.md` and `SECURITY_HARDENING_PHASE_PLAN.md`, where they say that the script is retired when the SIMS Client exists.
  * **Current → required:** Say that the script stays, because the new tool has no commands for reading binding sets. Do not change criteria or their IDs.
  * **Validation:** `V-4`; `grep -n "retire" scripts/sims_operator.py docs/proposals/SECURITY_HARDENING/SECURITY_HARDENING.md docs/proposals/SECURITY_HARDENING/SECURITY_HARDENING_PHASE_PLAN.md` shows no remaining plan to retire the script. Leave the finished phase task plans as they are.

**Completion evidence:** `V-4` passes.

### Area 4: Rehearse with a real SIMS and a real deployment

**Objective:** the criteria hold with the real service, database and Sqitch.

**Affected systems:** a container `sims-allocate-rehearsal` on `127.0.0.1:55458`, with the databases `sead_staging_sims_allocate` and `sead_identity_sims_allocate`. No file in either repository is changed, except this plan.

**Dependencies:** Areas 1 to 3, and the user's approval of the container, the two databases and the copy of the identity database.

**Tasks:**

* [x] `T4.1` **Change:** Prepare the copies.
  * **Implementation:**
    1. Clone `origin/dev` to a temporary folder, `$clone`. `bin/deploy-staging` runs `git pull`, so do not run it in the working copy.
    2. Follow steps 1 to 3 of `T3.3` in the [cutover phase 7 task plan](https://github.com/humlab-sead/sead_shape_shifter/blob/dev/docs/proposals/done/CUTOVER_AND_DEPLOYMENT/SEAD_IDENTITY_CUTOVER_PHASE_7_TASK_PLAN.md), with the container, port and database names above and tag `@2027.01`. Run `bin/deploy-staging` in `$clone`. Use the caller from `T3.1` with a new token, stored in `~/.config/sead/sims-allocate-rehearsal-token`.
    3. In `$clone`, add two changes, `20261230_DML_REHEARSAL_FILE` and `20261230_DML_REHEARSAL_GENERATED`:

       ```bash
       sqitch add <change> -C general --set today=2026-12-30 --template-directory ../.sqitch/templates \
         -n "rehearsal" -r sead_model:20261226_DML_SET_TRACKED_IDENTITIES
       ```

  * **Constraints:** Never commit or push from `$clone`. Check the two connections that the coverage check prints before continuing.
  * **Validation:** the coverage check exits with 0. A `sims_only` line for `sample_type` is expected, because `Dating sample` (ID 23) is not in `@2027.01`.
  * **Done 2026-12-30**, with the approval of Roger Mähler. The build from empty had no errors, and the coverage check exited with 0 and the expected `sims_only` line. Two notes for a next rehearsal:
    - The container also needs an empty database named `sead_staging`, as in step 1 of the phase 7 plan, because `security:20190622_DDL_FACET_USERS` grants access to it.
    - The service also reads the `.env` file in its folder. Set both connections and all `API_TOKEN_SHA256_*` variables in the file named by `ENV_FILE`, those of other callers to an empty value. A variable that is set there is not replaced.
* [x] `T4.2` **Change:** Run `V-5`, and record the date, the result of each step and every deviation under this task.
  * **Validation:** `V-5`.
  * **Result 2026-12-30:** Every step had its expected result. There were no deviations.

    | Step | Result |
    | --- | --- |
    | 1 | Exit code 1. Three rows were listed as needing an ID, and `metres` as found in SEAD. No ID was issued and no folder was created. |
    | 2 | The first run ended with a permission error after the confirmation, and left no file. The second gave the IDs and UUIDs that SIMS had issued in the first. `metres` is `existing`. |
    | 3 | Exit code 0 without any connection settings. Both files were unchanged. |
    | 4 | One new line. The other lines and the other file were unchanged. |
    | 5 | The Python run ended with an error, and the changed request with HTTP 409. Neither wrote a line. The interrupted request then gave the ID that SIMS had issued in the Python run, and the last request added one line. |
    | 6 | Exit code 1. The known unit was named with its ID and UUID, and only the new unit was written. |
    | 7 | The generated SQL has the ID and UUID from the file of step 6. |
    | 8 | An error that names three matches. The service received no request. |
    | 9 | HTTP 401 |
    | 10 | With the service stopped, both changes deployed, and `Dating sample` with them |
    | 11 | Exit code 0, no findings and no `sims_only` line |
    | 12 | No file listed. The token is not in the service log either. |

    Also checked: a unit with a non-ASCII name was found in SEAD after its deployment, and `bin/sims-allocate` refused this repository as rehearsal folder.
* [x] `T4.3` **Change:** Remove the copies.
  * **Implementation:** Stop the service and the container. Delete `$clone`, the copy of the identity database, the copied configuration and the rehearsal token.
  * **Constraints:** Do not touch other containers.
  * **Validation:** `podman ps -a` does not list the container, and `git status` in both repositories shows no rehearsal files.
  * **Done 2026-12-30.** The container, the clone, the copy of the identity database, the configuration and the token are deleted.

* [x] `T4.4` **Change:** Rehearse what the review of [#536](https://github.com/humlab-sead/sead_change_control/pull/536) changed. The run of `T4.2` used one batch for all entity types, and had no verify scripts.
  * **Implementation:** Prepare the copies as in `T4.1`, run the steps below, record the results here, and remove the copies as in `T4.3`. This needs a new approval of the container and the two databases.

    | Step | Action | Expected result |
    | --- | --- | --- |
    | 1 | In Python, let the first `sims.confirm` run and then raise. Request two new units and one new sample type for `FILE`. Repeat the request with the command and `--yes`. | First an error and no file. Then exit code 0, and the units have the IDs that SIMS issued in the Python run. |
    | 2 | In Python, raise after the first `os.replace`. Request another new unit and another new sample type, together with the rows of step 1, which are not committed. Repeat the request with the command and `--yes`. | First an error, and only `sims_unit.csv` has a new line. Then exit code 0. The lines of step 1 are unchanged, and SIMS has issued no other IDs. |
    | 3 | Add the documented verify script to `FILE`, deploy it, and run the documented `sqitch verify` command | Exit code 0 |
    | 4 | Delete one of the new units from the copy, and run `sqitch verify` and the coverage check | `sqitch verify` fails and names the unit. The coverage check shows `sims_only` and exits with 0. |

  * **Validation:** every step has its expected result.
  * **Result 2026-12-30**, with the approval of Roger Mähler: every step had its expected result. The SEAD database was built from empty to `@2027.01`, and the identity database was copied the same day.

    | Step | Result |
    | --- | --- |
    | 1 | The Python run ended with an error and left no file. SIMS had issued two units and no sample type. The command then ended with exit code 0, and the units had the same IDs and UUIDs. |
    | 2 | After the Python run, only `sims_unit.csv` had a new line. The command then ended with exit code 0 and added the sample type. The lines of step 1 were unchanged. The files had exactly the five rows that SIMS had issued in both steps. |
    | 3 | The change deployed with the service stopped. `sqitch verify` and the coverage check ended with exit code 0, and there was no `sims_only` line. |
    | 4 | `sqitch verify` ended with exit code 2 and named the unit with its ID. The coverage check showed `sims_only: unit` and ended with exit code 0. |

    Also checked: `sqitch verify` fails for a row with the right ID and another UUID. The token was in no output, log or file.
  * **Correction 2026-12-30:** `sqitch verify` ends with exit code 0 when the verify script is missing, and also when it is the empty one from `bin/add-change-request`, without a warning. The release procedure now first lists the result files that no verify script loads. This was tried with a complete script, one that loads only one of two files, an empty one and a missing one.
  * **Removed 2026-12-30:** the container, both clones, the copy of the identity database, the settings and the token.

**Completion evidence:** every step of `V-5` has its expected result, recorded under `T4.2`, and every step of `T4.4`.

## Acceptance-Criteria Coverage

| Criterion | Task IDs | Validation IDs | Expected evidence |
| --- | --- | --- | --- |
| `PH1-AC-1` | `T1.1`, `T1.4`, `T1.5`, `T2.1` | `V-1`, `V-5` | Same files from Python and the command |
| `PH1-AC-2` | `T1.4` | `V-1`, `V-5` | A rerun works with the service and database settings removed |
| `PH1-AC-3` | `T1.2`, `T1.4` | `V-1`, `V-3`, `V-5` | `existing` row with the values from SEAD; no request sent |
| `PH1-AC-4` | `T1.4`, `T1.5` | `V-1`, `V-5` | Exit code 1, rows listed, no request and no file |
| `PH1-AC-5` | `T1.3`, `T1.4`, `T4.4` | `V-1`, `V-5`, `T4.4` steps 1 and 2 | Same IDs after an interruption |
| `PH1-AC-6` | `T1.1`, `T1.3`, `T1.4` | `V-1`, `V-5` | The error names the cause; the row is in no file |
| `PH1-AC-7` | `T2.1`, `T2.2`, `T4.1`, `T4.2`, `T4.4` | `V-5`, `T4.4` steps 3 and 4 | Two deployments with the service stopped; verify script fails for a missing row; coverage check exits with 0 |
| `PH1-AC-8` | `T1.3`, `T1.4`, `T2.3`, `T3.1` | `V-1`, `V-4`, `V-5` | Files only in the rehearsal folder; no token in output or files |

## Validation And Testing

Commands run from the `sead_change_control` root unless another repository is named.

| ID | Check | Command or method | Covers | Expected result | Baseline 2026-12-30 |
| --- | --- | --- | --- | --- | --- |
| `V-1` | Tests of the tool | `python3 -m unittest tests.test_sims_allocate -v` | `PH1-AC-1` to `PH1-AC-6`, `PH1-AC-8` | Pass | Not run: the file is `NEW` |
| `V-2` | All tests | `python3 -m unittest discover -s tests` | Existing behavior | Pass | Pass, 35 tests |
| `V-3` | Read-only lookup in `sead_staging` | See [below](#v-3-read-only-lookup) | `PH1-AC-3` | `metres` is `existing` with ID 1 | Not run: needs `T1.5`. The query itself passed. |
| `V-4` | Caller tests, in `sead_authority_service` | `uv run pytest tests/api/test_caller_auth.py tests/test_sims_operator.py -q` | `PH1-AC-8` | Pass | Pass, 81 tests |
| `V-5` | Rehearsal | See [below](#v-5-rehearsal) | All criteria | Every step as described | Not run: needs approval. The `sqitch add` command in `T4.1` was tried in a temporary clone. |
| `V-6` | Documentation | `git diff --check`; open every new link; search the diff for addresses, ports and tokens | Documentation | No findings | Pass (`git diff --check`) |

**Results 2026-12-30**, on branch `feat/sims-manual-allocation-tools` and uncommitted changes on `dev` in `sead_authority_service`:

| ID | Result |
| --- | --- |
| `V-1` | Pass, 72 tests |
| `V-2` | Pass, 107 tests: the 35 of the baseline and the 72 new ones |
| `V-3` | Pass. Exit code 0; `metres` is `existing` with ID 1. SIMS settings were not set. `Dating sample` was also found, with ID 23, and `Jämtland` as a location was refused because of several matches. |
| `V-4` | Pass, 82 tests: the 81 of the baseline and one new one. The other tests of the service that need no database also pass. |
| `V-5` | Pass. The result of each step is under `T4.2`. |
| `V-6` | Pass. The link from the Authority Service to `docs/ACCESS.md` works when this branch is in `dev`. |

**After the changes from the review, 2026-12-30:** `V-1` passes with 74 tests and `V-2` with 109. The query in the documented verify script was run read-only in `sead_staging` with values in place of the file: it accepts a row that exists, and names a missing row and a row with another UUID. The changed parts were rehearsed again; the results are under `T4.4`.

### `V-1` Test cases

The tests are in `tests/test_sims_allocate.py`. They use a temporary folder as repository root, a small `http.server` on `127.0.0.1` in place of SIMS, and a replaced lookup function in place of SEAD. The test server stores each run and answers like SIMS: the same run again gives the same outcomes, and a confirmed key in another run is `matched`. A test entry with a `number` column is added to the key list.

| Group | Cases |
| --- | --- |
| *keys* | `Dating sample` gives `[1,[["type_name","string","Dating sample"]]]`. `Röd` is not escaped. `5`, `"5"` and `"5.0"` give `"5"`, and `100` gives `"100"`. Refused: unknown type, unknown column, missing, empty and blank value, `abc` as a number. |
| *lookup* | Query text with `'`, `"` and `ä` in values, and `PGCLIENTENCODING=UTF8` for `psql`. Refused: several matches, a match without a UUID, failed `psql`, a database not named `sead_staging` outside a rehearsal. In each case the server gets no request. |
| *requests* | One resolve request with only the remaining rows, then one confirmation. Another row order gives the same run ID. HTTP 401, 403, 409 and 422 show `detail` and write nothing. A response with a missing or wrong outcome is not confirmed or written. |
| *steps* | New, existing and mixed rows. The same row twice. A rerun with no port, token or database set. A rerun with one added row leaves the other lines unchanged. Existing rows only: no approval needed. No approval: rows listed, no request, no file. A `matched` row in a mixed batch: the new rows are written, the known row is named with ID and UUID, and the run fails. |
| *interruption* | A request with two types stops after each step: request, confirmation and file of the first type, then of the second. The files also have rows from earlier runs. The connection is lost before the confirmation, after it, and at the second type. Writing the second file fails. Each time, repeating the request gives the same IDs, issues no others and completes the files. |
| *rehearsal* | Files only in the given folder. A folder inside the repository is refused, also through a symbolic link. The rehearsal port and token are used, never the normal ones. |
| *token* | A token file that others can read is refused. The token is in no output, error or file. |
| *command* | The command and Python give identical files. Exit codes 0, 1 and 2. |

### `V-3` Read-only lookup

Set `PGHOST`, `PGPORT` and `PGUSER` (read-only role). `SIMS_PORT` and `SIMS_REHEARSAL_PORT` stay unset, which shows that SIMS is not needed.

```bash
d=$(mktemp -d); mkdir -p "$d/general/deploy"; touch "$d/general/deploy/20261230_DML_LOOKUP.sql"
printf 'entity_type,unit_name\nunit,metres\n' > "$d/rows.csv"
bin/sims-allocate general:20261230_DML_LOOKUP "$d/rows.csv" --rehearsal "$d"; echo "exit $?"
cat "$d/general/deploy/20261230_DML_LOOKUP/sims_unit.csv"
```

### `V-5` Rehearsal

Use `--rehearsal "$clone"`, with `PG*` set to `sead_staging_sims_allocate`. `FILE` and `GENERATED` are the two changes from `T4.1`.

| Step | Action | Expected result |
| --- | --- | --- |
| 1 | Request two new units, one new sample type and the existing unit `metres` for `FILE`, without `--yes` | Exit code 1; three rows need IDs; no files |
| 2 | Create `$clone/general/deploy/FILE/`, make it read-only and repeat with `--yes`. Then make it writable and repeat. | First an error after the confirmation. Then exit code 0, with the IDs that SIMS issued in the first run (`tracked_identities`). `metres` is `existing`. |
| 3 | Repeat with `SIMS_REHEARSAL_PORT` and `PG*` unset | Exit code 0, files unchanged |
| 4 | Add one new unit to the request and repeat with `--yes` | Only one new line |
| 5 | In Python, replace `sims.confirm` with a function that raises, and add one more new unit to the request for `FILE`. Then use the command with `--yes` three times: with that unit and yet another one, with the interrupted request, and with both units again. | The Python run ends with an error. The first command shows HTTP 409, because the binding set is not confirmed. Neither writes a line. The second command adds the unit with the ID that SIMS issued in the Python run. The third adds one line. |
| 6 | Request one of the units from `FILE` and one new unit for `GENERATED`, with `--yes` | Exit code 1; the known unit is named with ID and UUID; the new unit is written |
| 7 | Run a Python script that calls `allocate` for `GENERATED` with only the new unit, and writes the deploy SQL from the returned values | The values are the same as in the file from step 6 |
| 8 | In Python, add `location` with key column `location_name` to `keys.KEY_LIST`, and request `Jämtland` | An error about several matches; nothing sent |
| 9 | Send a resolve request with a token whose hash is not configured | HTTP 401 |
| 10 | Stop the service. Let `FILE` load its files with the SQL from `T2.1`, and deploy both changes: `sqitch deploy --target db:pg://…/sead_staging_sims_allocate --mode change --no-verify -C general --to <change>` | Both deploy |
| 11 | Run the coverage check from `T2.2` against the two copies | Exit code 0, and no `sims_only` line for `unit` or `sample_type`. `Dating sample` is there too, because its change comes before the two in the plan file and is deployed with them. |
| 12 | `grep -rlFf ~/.config/sead/sims-allocate-rehearsal-token "$clone" <saved output>` | No file listed |

## Deliverables

| Deliverable | Target | Task IDs | Completion evidence |
| --- | --- | --- | --- |
| Package | `src/sims_allocate/` `NEW`: `__init__.py`, `keys.py`, `key_list.csv`, `sead.py`, `sims.py`, `result_files.py`, `allocation.py`, `cli.py` | `T1.1`–`T1.5` | `V-1`, `V-3` |
| Command | `bin/sims-allocate` `NEW` | `T1.5` | `V-1`, `V-3` |
| Tests | `tests/test_sims_allocate.py` `NEW` | `T1.1`–`T1.5` | `V-1` |
| Documentation | `docs/CHANGE-LIFECYCLE.md`, `docs/OPERATIONS.md`, `docs/ACCESS.md`, `bin/README.md` | `T2.1`–`T2.3` | `V-6` |
| Caller, in `sead_authority_service` | `config/config.yml`, `deployment/container/.env.example`, `docs/OPERATIONS.md`, `tests/api/test_caller_auth.py` | `T3.1` | `V-4` |
| Operator script stays, in `sead_authority_service` | `scripts/sims_operator.py` (docstring), the two security hardening documents | `T3.2` | `V-4` |
| Rehearsal record | This plan, under `T4.2` | `T4.1`–`T4.3` | `V-5` |

## Progress Tracker

| Area | Status | Dependencies | Notes |
| --- | --- | --- | --- |
| Area 1: Package and command | Done | None | `V-1`, `V-2`, `V-3` and `V-5` pass |
| Area 2: Documentation | Done | Area 1 | `V-5` and `V-6` pass. The verify script and its release step are rehearsed in `T4.4`. |
| Area 3: Caller in the Authority Service | Done | None | `V-4` passes. [sead_authority_service#194](https://github.com/humlab-sead/sead_authority_service/pull/194) is open |
| Area 4: Rehearsal | Done | Areas 1–3, approval | `V-5` and `T4.4` pass, and the copies are deleted |

## Definition Of Done

* [x] Every criterion has the evidence in the coverage table.
* [x] All deliverables exist, and the tracker says Done for every area.
* [x] `V-1` to `V-6` pass, and `V-2` shows no change in existing tests.
* [x] The first key list is approved in the review of the pull request. Roger Mähler approved `unit` (`unit_name`) and `sample_type` (`type_name`) on 2026-12-30.
* [x] The rehearsal copies and tokens are deleted, and no rehearsal value is in the repository.
* [x] Deviations are recorded under their task.
* [x] The proposal and its row in `docs/proposals/README.md` say that the tool is implemented.

## After This Phase

The tool cannot reach the shared SIMS until the service operator has added the caller to the running service, as described under Caller Access. Before that, decide who gets a token. When the caller is enabled, remove the notes that say it is not: in `docs/CHANGE-LIFECYCLE.md`, `docs/ACCESS.md`, `docs/proposals/README.md` and the proposal.

## Risks And Open Questions

- **Row that is allocated but never inserted.** The verify script finds it only if the author wrote the check and the operator runs it. The release procedure lists the result files that no verify script loads, and says to stop for them. It does not check what the script does with the rows; that is part of the review of the change.
- **Same row under another key.** `Dating sample` was requested by hand with the key `type_name=Dating sample`. The tool would get a second ID for it if SEAD did not have the row. `sead_staging` has it (ID 23), so the lookup finds it. It is the only row requested by hand.
- **Lookup in an old copy.** A database named `sead_staging` that is not up to date would give too few matches. The tool prints the connection before the lookup, and the author checks it when approving.
