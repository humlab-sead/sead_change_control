# Tool For Getting SIMS Identities Into Change Requests

## Status

- Approved 2026-12-30 as a follow-up to the SEAD identity cutover. Implemented and rehearsed 2026-12-30, see the [task plan](SIMS_MANUAL_ALLOCATION_TOOLS_TASK_PLAN.md). Changed 2026-12-30 after the review of [#536](https://github.com/humlab-sead/sead_change_control/pull/536): one batch for each entity type, and a check in the verify script. These changes are tested but not rehearsed yet (`T4.4` in the task plan).
- **Not available with the shared SIMS yet.** The tool's own caller, `sims-allocate-1`, must first be enabled in the running service. That needs [sead_authority_service#194](https://github.com/humlab-sead/sead_authority_service/pull/194), a deployment, and a token for each author.
- Tracked by [#509](https://github.com/humlab-sead/sead_change_control/issues/509). The issue also mentions administrative operations, which this proposal leaves out.
- Scope: a Python package with one command, for authors of change requests and their scripts.
- Goal: a change request gets its tracked IDs and UUIDs from the SEAD Identity Management System (SIMS) without hand-written API requests and without copying values by hand.

## Summary

Add a small Python package to `sead_change_control` with one operation, `allocate`, that can also be run from the command line. It takes a list of rows, finds those that already exist in SEAD, gets IDs and UUIDs from SIMS for the others, and writes all of them to files that are committed with the change request. Deploy scripts load these files, or a script uses the values to generate SQL.

The [SEAD identity cutover](https://github.com/humlab-sead/sead_shape_shifter/blob/dev/docs/proposals/done/CUTOVER_AND_DEPLOYMENT/SEAD_IDENTITY_CUTOVER_SUMMARY.md) left this tool to a follow-up (decision `D8`). It needs caller authentication in the Authority Service, which has been in production since 2026-12-29. The caller for this tool is not enabled there yet, see [Status](#status).

## Problem

After the cutover, tracked tables have no defaults for IDs and UUIDs. A change request that inserts into a tracked table needs both from SIMS. Today the author builds the API requests by hand and copies the returned values into SQL. That is error-prone, and it cannot be part of a script that generates a change request.

There is also a risk of duplicates. SIMS knows the IDs and UUIDs of the rows that existed before the cutover, but not their source keys. If an author asks for a row that already exists in SEAD, SIMS issues a second ID.

The volume is low. A text search for `insert into` finds about 13 change requests since 2023 that insert into tracked tables, so the tool should stay small.

## Scope

- The `allocate` operation, as a Python function and as a command.
- The files that hold the IDs and UUIDs of a change request.
- A list of the key columns of each supported entity type.
- The existing coverage check as a step in the release procedure.

## Non-Goals

- Administrative operations in SIMS, such as listing binding sets, showing their bindings, looking up identities or showing allocators. They belong in `sead_authority_service` and can be proposed when someone needs them.
- Commands to show, confirm or reject binding sets. The Authority Service's operator script, `scripts/sims_operator.py`, already shows binding sets and capabilities.
- Changes to the SIMS API or its identity policy.
- Large imports and project deliveries, which go through Shape Shifter.

## Current Behavior

Checked against the `sead_authority_service` code and `sead_staging` on 2026-12-30:

- `POST /identity/resolve` takes a batch of source keys and returns an ID, a UUID and an outcome for each, in request order. The outcome is `new` or, for a key that already has a confirmed identity, `matched`.
- A batch is identified by its scope and run ID. Sending the same batch again returns the stored response. Sending another batch with the same run ID is refused.
- The returned IDs belong to a binding set that is `proposed` until `POST /identity/binding-sets/{uuid}/confirm`. Until then, SIMS refuses other batches that contain the same keys. Confirming twice is harmless.
- SIMS compares keys as exact text within one scope and entity type. It does not look in SEAD.
- The identity policy allows new IDs for all 71 tracked entity types.
- Every tracked row in `sead_staging` has a UUID. `tbl_tracked_entity_types` gives the table and UUID column of each entity type.
- A deploy script can load a committed file from `deploy/<change>/` with `\copy`, as `sead_model:20261226_DML_SET_TRACKED_IDENTITIES` does.

## Proposed Design

### Using the tool

The names are proposals. With the shared SIMS, these calls work only after the caller of the tool is enabled, see [Status](#status).

```python
ids = allocate("general:<change>", approve=True,
               rows=[Row("sample_type", type_name="Dating sample")])
ids["sample_type", "Dating sample"].id
```

```bash
sims-allocate "general:<change>" rows.csv --yes
```

The command only reads arguments and calls the package, so both follow the same rules. Its exit code is 0 only if every requested row has an ID and a UUID.

### Steps

The caller gives the qualified Sqitch change name and all rows that the change request needs, new or existing. Each row has an entity type and the values of its key columns.

1. **Reuse.** Rows that are already in the result files of the change keep their values.
2. **Look in SEAD.** The tool looks up the key columns of the other rows in `sead_staging`, with read-only access. If one row matches, the tool takes its ID and UUID from SEAD. If several rows match, or the lookup cannot run, it stops.
3. **Ask for approval.** If rows remain, they need new IDs. Without `--yes` or `approve=True`, the tool prints what it found and which rows would get new IDs, and stops with an error. This is also the dry run.
4. **Get IDs.** The tool sends the remaining rows of one entity type to SIMS in one batch and confirms the binding set.
5. **Write.** The tool adds the rows of this entity type to its result file. Then it repeats steps 4 and 5 for the next entity type.

A run in which every row is found in step 1 contacts neither SIMS nor SEAD. Scripts can therefore be run again at any time, and adding rows gives new IDs only to those rows. If the key of a row contains the ID of a new parent row, the script calls `allocate` for the parent first.

### Result files

Each entity type has one CSV file in `deploy/<change>/`. It contains the key columns, the ID, the UUID, a status and the UUID of the binding set, which is empty for existing rows. The status tells the change request what to do:

| Status | Source of the values | Change request |
|---|---|---|
| `insert` | Issued by SIMS for this change | Inserts the row |
| `existing` | Found in SEAD | Refers to the row and must not insert it |

A deploy or verify script loads the file with `\copy` and joins it on the key columns. A generator script gets the values from the package. Nobody types or copies an ID or UUID. Deployments and builds from empty use only the committed files and never call SIMS.

The verify script of the change request loads the same files. It fails when a row with the status `insert` is not in the database with its ID and UUID.

### Keys

- **Key list.** A committed file lists the supported entity types and the key columns of each. The tool refuses other entity types, and rows with an empty key value.
- **Choosing a key.** The starting point is the first unique column set of the type in Shape Shifter's target models. Before a type is added, a review confirms that the key identifies the real entity and is unique in `sead_staging`. On 2026-12-30 this set was unique for 47 of the 71 types. For 21, such as `site`, `sample` and `method`, it had duplicates or completely empty keys, and 3 have no such set.
- **Format.** The package builds the source key from the columns and values, in Shape Shifter's format: `[1,[["type_name","string","Dating sample"]]]`. The value type follows the SEAD column, so a number from a CSV file and from Python gives the same key.
- **Scope.** The tool always uses `sead://admin`. The same key in two scopes would get two IDs.

### Errors and interrupted runs

- **SIMS refuses a batch.** The tool shows the reason and writes nothing for this entity type. The files of entity types that are already finished stay.
- **The run is interrupted.** The author runs the same request again. The run ID comes from the change name and the rows sent, so SIMS returns the same IDs and the tool completes the remaining steps. Each entity type has its own batch and its own file, and the file is replaced in one operation. An entity type is therefore either finished or sent again with the same rows. If the request was changed in the meantime, SIMS refuses it until the original request has been repeated.
- **SIMS knows a key, but the row is neither in the result files nor in SEAD.** Either another change that is not deployed yet has the row, or the result file is missing, or an interrupted request was changed before it was repeated. The tool still writes the new rows of the batch, names the known row with its ID and UUID, and stops with an error. The author adds a dependency on the other change, restores the file from Git, or repeats the original request.

### Access and rehearsals

The tool gets its own caller in the Authority Service with two grants: resolve identities and confirm binding sets. [Caller Access](https://github.com/humlab-sead/sead_authority_service/blob/dev/docs/OPERATIONS.md#caller-access) describes how its token is issued, stored and replaced, and the SSH tunnel that it must use. The tool reads the token from a protected file and never prints it.

IDs from a rehearsal copy of SIMS must not reach a release. Three things guard against this:

- Each SIMS instance has its own tokens. The token hashes of the shared SIMS are never put on a copy, so a copy refuses the normal token.
- `--rehearsal` uses a separate address and token, and writes the result files outside the repository.
- After a deployment to staging, the Authority Service's coverage check compares every tracked ID and UUID in SEAD with SIMS. This check becomes a step in the release procedure in `docs/OPERATIONS.md`.

The coverage check does not fail for a row that has an ID in SIMS but is missing in SEAD, because that is normal for changes that are not deployed yet. The verify scripts find these rows, and the release procedure runs them before the coverage check.

## Alternatives Considered

- **Keep calling the API by hand:** no new code, but values are copied by hand and nothing looks for existing rows.
- **Use Shape Shifter for these rows too:** suits imports, but is too much for a change that adds a few rows.
- **Only a command-line tool:** Python scripts would have to start it and parse files that they could get directly.
- **Send existing rows to SIMS as well:** `POST /resolve` accepts new and known keys in one batch, so no new endpoint would be needed. But SEAD already has the ID and UUID, and four entity types do not allow binding to an existing ID.
- **A review before the binding set is confirmed:** the IDs and UUIDs say nothing that a person could check. The request is what needs approval.
- **Commands to finish or reject an interrupted run:** repeating the request does the same.

## Risks And Tradeoffs

- A wrong key that is noticed after approval has already used up an ID, and the key stays bound to it. The ID is only a gap. The approval in step 3 is the last chance to prevent this.
- The lookup in SEAD finds only exactly equal key values. A row with a different spelling still gets a second ID.
- Rows in changes that are not deployed yet are found only if they were requested with this tool. For others, such as pending Shape Shifter deliveries, the author must check.
- A key that is too general treats two entities as one, for example two sites with the same name. The review of the key list is the protection against this.
- The rule about token hashes is not enforced technically. If it is broken, the coverage check finds the error on staging, before production.
- The grants apply to all scopes. Someone with the token could confirm binding sets of other callers.

## Testing And Validation

- Against a disposable identity database and SEAD database: new, existing and mixed rows; several matches; a second run without and with added rows; a missing approval; an interrupted run; a key that only SIMS knows; and a refused batch.
- Run the same request through Python and the command, and compare the result files.
- Stop a request with two entity types after each step, and repeat it.
- Deploy two change requests with SIMS unavailable: one loads the result files, and one uses generated SQL. Then run their verify scripts and the coverage check. A verify script must fail when one of its rows is missing.
- Check that a rehearsal instance refuses the normal token.

## Acceptance Criteria

- `P-AC-1` An author, a Python script or a Bash script can get the IDs and UUIDs of all rows of a change request with one operation, without writing an API request or copying a value by hand.
- `P-AC-2` A row in the result files keeps its ID and UUID in every later run. A run without other rows needs no approval and contacts neither SIMS nor SEAD.
- `P-AC-3` A row that exists in SEAD with the same key gets its ID and UUID from SEAD and the status `existing`, and is not sent to SIMS. If several rows match or the lookup cannot run, nothing is sent.
- `P-AC-4` Without approval, no new ID is issued. The tool shows which rows would get one and ends with an error.
- `P-AC-5` Repeating an interrupted request gives the same IDs and UUIDs and completes the result files.
- `P-AC-6` The tool ends with an error that names the cause when an entity type is not in the key list, a key value is empty, SIMS refuses the batch, or SIMS knows a row that is neither in the result files nor in SEAD. It never marks such a row `insert` or `existing`.
- `P-AC-7` A change request that uses the result files deploys while SIMS is unavailable. Its verify script then confirms that every row with the status `insert` is in the database with its ID and UUID, and the coverage check finds no differences.
- `P-AC-8` A rehearsal cannot write to the change request, and the token appears in no argument, output or result file.

## Planning Handoff

- **Confirmed:** one operation; the package holds all rules; SEAD is checked before SIMS; approval comes before the request and there is no review of the response; the result files are the only source of IDs in a change request.
- **Preserve:** SIMS alone issues IDs. The tool only reads from SEAD. Deployments never call SIMS. Rehearsal IDs are never committed.
- **Change in the Authority Service:** its security hardening documents plan to retire `scripts/sims_operator.py` when this tool exists. The script should stay, because this tool has no commands to read binding sets.
- **Expected size:** one phase. A task plan is probably enough.

## Open Questions

Neither question blocks planning.

- Which entity types are in the first key list, and what are the keys of those that cannot use the default? To be answered for each type before it is added.
- Who gets a caller token? To be answered before the tool is used with the shared SIMS.

## Final Recommendation

Build the package with its single operation, start with the entity types that the next change requests need, and add the coverage check to the release procedure. Add more commands or SIMS endpoints only when real use shows the need.
